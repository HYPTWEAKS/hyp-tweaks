# Discord Rich Presence
# --------------------
# Shows "HYP Tweaks — optimizing" as the user's Discord activity while the app is
# running. Connects to Discord's local IPC pipe (discord-ipc-0..9) from a
# background job so the UI thread never blocks; if Discord is not running the job
# exits silently. The client id is the same application used for the login gate.
# ---------------------------------------------------------------------------

if (-not $script:DiscordClientId) { $script:DiscordClientId = '1578387672085303448' }
# Asset key for the large image shown in Discord. Upload the red HYP Tweaks icon in the
# Discord Developer Portal (Rich Presence -> Art Assets) under this name.
if (-not $script:PresenceLargeImage) { $script:PresenceLargeImage = 'hyp_tweaks' }
$script:PresenceJob = $null
$script:PresenceEnabled = $true

function Start-DiscordPresence {
    if (-not $script:PresenceEnabled) { return }
    if ($script:PresenceJob -and $script:PresenceJob.State -eq 'Running') { return }
    if ($script:SelfTest) { return }
    $clientId = $script:DiscordClientId
    $script:PresenceJob = Start-Job -Name 'hyp-discord-presence' -ArgumentList @(
        $clientId,
        'Optimizing Windows',
        'HYP Tweaks',
        'https://discord.gg/uQJJkKcTMq',
        $script:PresenceLargeImage
    ) -ScriptBlock {
        param($clientId, $stateText, $detailsText, $discordUrl, $largeImage)
        try {
            $pipe = $null
            for ($i = 0; $i -lt 10; $i++) {
                try {
                    $p = New-Object System.IO.Pipes.NamedPipeClientStream('.', "discord-ipc-$i", [System.IO.Pipes.PipeDirection]::InOut)
                    $p.Connect(1500)
                    $pipe = $p
                    break
                } catch {
                    if ($p) { try { $p.Dispose() } catch {} }
                }
            }
            if (-not $pipe) { return }

            function Send-Frame($pipe, $opcode, $json) {
                $bytes = [System.Text.Encoding]::UTF8.GetBytes($json)
                $buf = New-Object byte[] 8
                [BitConverter]::GetBytes([int]$opcode).CopyTo($buf, 0)
                [BitConverter]::GetBytes([int]$bytes.Length).CopyTo($buf, 4)
                $pipe.Write($buf, 0, 8)
                $pipe.Write($bytes, 0, $bytes.Length)
                $pipe.Flush()
            }
            function Read-Frame($pipe) {
                $hdr = New-Object byte[] 8
                $read = 0
                while ($read -lt 8) {
                    $r = $pipe.Read($hdr, $read, 8 - $read)
                    if ($r -le 0) { return $null }
                    $read += $r
                }
                $len = [BitConverter]::ToInt32($hdr, 4)
                if ($len -le 0) { return @{ Opcode = [BitConverter]::ToInt32($hdr, 0); Json = '' } }
                $data = New-Object byte[] $len
                $read = 0
                while ($read -lt $len) {
                    $r = $pipe.Read($data, $read, $len - $read)
                    if ($r -le 0) { return $null }
                    $read += $r
                }
                return @{ Opcode = [BitConverter]::ToInt32($hdr, 0); Json = [System.Text.Encoding]::UTF8.GetString($data) }
            }

            Send-Frame $pipe 0 ("{`"v`":1,`"client_id`":`"$clientId`"}")
            $ready = Read-Frame $pipe
            if (-not $ready) { $pipe.Dispose(); return }
            $hb = 15000
            try {
                $rj = $ready.Json | ConvertFrom-Json
                if ($rj.data.heartbeat_interval) { $hb = [int]$rj.data.heartbeat_interval }
            } catch {}

            $startTs = [int][double]::Parse((Get-Date -UFormat %s))
            $nonce = [guid]::NewGuid().ToString()
            $activity = @{
                details    = $detailsText
                state      = $stateText
                timestamps = @{ start = $startTs }
            }
            if ($largeImage) {
                $activity.assets = @{ large_image = $largeImage; large_text = $detailsText }
            }
            if ($discordUrl) {
                $activity.buttons = @(@{ label = 'Join Discord'; url = $discordUrl })
            }
            $setPayload = (@{ cmd = 'SET_ACTIVITY'; args = @{ pid = $PID; activity = $activity }; nonce = $nonce } | ConvertTo-Json -Depth 6 -Compress)
            Send-Frame $pipe 1 $setPayload
            $null = Read-Frame $pipe

            $lastHb = [DateTime]::UtcNow
            while ($true) {
                if (([DateTime]::UtcNow - $lastHb).TotalMilliseconds -ge $hb) {
                    Send-Frame $pipe 3 '{}'
                    $lastHb = [DateTime]::UtcNow
                }
                Start-Sleep -Milliseconds 1000
            }
        } catch {
            # Discord not running or pipe broke: stay silent.
        } finally {
            if ($pipe) { try { $pipe.Dispose() } catch {} }
        }
    }
}

function Stop-DiscordPresence {
    if ($script:PresenceJob) {
        try { Stop-Job -Job $script:PresenceJob -Force -ErrorAction SilentlyContinue } catch {}
        try { Remove-Job -Job $script:PresenceJob -Force -ErrorAction SilentlyContinue } catch {}
        $script:PresenceJob = $null
    }
}