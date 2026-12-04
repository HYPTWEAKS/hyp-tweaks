# ============================================================================
#  HYP Tweaks - Discord login gate
#  The app will not run unless the user is logged into Discord AND is a member
#  of the HYP TWEAKS server. Configure $script:DiscordClientId below (or set
#  the HYP_DISCORD_CLIENT_ID environment variable) after creating a Discord
#  application with the redirect URI http://127.0.0.1:17843/callback and the
#  "identify" + "guilds" scopes.
# ============================================================================

$script:DiscordClientId   = if ($env:HYP_DISCORD_CLIENT_ID) { $env:HYP_DISCORD_CLIENT_ID } else { '1578387672085303448' }
$script:DiscordGuildId    = '1572739542853750855'
$script:DiscordInvite     = 'https://discord.gg/uQJJkKcTMq'
$script:DiscordPort       = 17843
$script:DiscordRedirect   = "http://127.0.0.1:$($script:DiscordPort)/callback"
$script:DiscordSessionPath = Join-Path $script:DataDir 'discord.json'

function New-CodeVerifier {
    $chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~'
    $rng = New-Object System.Security.Cryptography.RNGCryptoServiceProvider
    $sb = New-Object System.Text.StringBuilder
    for ($i = 0; $i -lt 64; $i++) {
        $b = New-Object byte[] 1
        $rng.GetBytes($b)
        [void]$sb.Append($chars[$b[0] % $chars.Length])
    }
    return $sb.ToString()
}

function Get-CodeChallenge([string]$verifier) {
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        $bytes = [System.Text.Encoding]::ASCII.GetBytes($verifier)
        $hash = $sha.ComputeHash($bytes)
        return [Convert]::ToBase64String($hash).TrimEnd('=').Replace('+', '-').Replace('/', '_')
    }
    finally { $sha.Dispose() }
}

function Disconnect-Discord {
    try {
        if (Test-Path -LiteralPath $script:DiscordSessionPath) {
            Remove-Item -LiteralPath $script:DiscordSessionPath -Force -ErrorAction SilentlyContinue
        }
    }
    catch { }
}

function Get-DiscordSession {
    if (-not (Test-Path -LiteralPath $script:DiscordSessionPath)) { return $null }
    try {
        $raw = Get-Content -LiteralPath $script:DiscordSessionPath -Raw -Encoding UTF8
        if (-not $raw -or $raw.Trim().Length -eq 0) { return $null }
        return ($raw | ConvertFrom-Json)
    }
    catch { return $null }
}

function Save-DiscordSession($s) {
    try {
        ($s | ConvertTo-Json) | Set-Content -LiteralPath $script:DiscordSessionPath -Encoding UTF8
    }
    catch { }
}

function Refresh-DiscordToken($session) {
    if (-not $session -or -not $session.refresh_token) { return $false }
    if ($script:DiscordClientId -eq 'YOUR_DISCORD_CLIENT_ID') { return $false }
    try {
        $body = @{
            client_id     = $script:DiscordClientId
            grant_type    = 'refresh_token'
            refresh_token = [string]$session.refresh_token
        }
        $tokenResp = Invoke-RestMethod -Uri 'https://discord.com/api/oauth2/token' -Method Post -Body $body -ContentType 'application/x-www-form-urlencoded' -ErrorAction Stop
        $session.access_token = [string]$tokenResp.access_token
        if ($tokenResp.refresh_token) { $session.refresh_token = [string]$tokenResp.refresh_token }
        $session.expires_at = (Get-Date).AddSeconds([int]$tokenResp.expires_in - 60).ToString('s')
        Save-DiscordSession $session
        return $true
    }
    catch {
        Write-AppLog ("Discord token refresh failed: " + $_.Exception.Message) 'Warn'
        return $false
    }
}

function Test-DiscordMembership {
    $session = Get-DiscordSession
    if (-not $session -or -not $session.access_token) { return $false }
    if ($script:DiscordClientId -eq 'YOUR_DISCORD_CLIENT_ID') { return $false }
    try {
        $exp = [datetime]::MinValue
        $parsed = [datetime]::TryParse([string]$session.expires_at, [ref]$exp)
        if (-not $parsed -or $exp -le (Get-Date).AddMinutes(2)) {
            if (-not (Refresh-DiscordToken $session)) { return $false }
            $session = Get-DiscordSession
            if (-not $session) { return $false }
        }
        $headers = @{ Authorization = "Bearer $($session.access_token)" }
        $guilds = Invoke-RestMethod -Uri 'https://discord.com/api/users/@me/guilds' -Headers $headers -ErrorAction Stop
        $isMember = @($guilds | Where-Object { [string]$_.id -eq $script:DiscordGuildId }).Count -gt 0
        if ($isMember) {
            $session.verified_at = (Get-Date).ToString('s')
            Save-DiscordSession $session
        }
        return $isMember
    }
    catch {
        Write-AppLog ("Discord guild check failed: " + $_.Exception.Message) 'Warn'
        return $false
    }
}

function Invoke-DiscordAuth {
    if ($script:DiscordClientId -eq 'YOUR_DISCORD_CLIENT_ID') {
        [System.Windows.MessageBox]::Show('Discord Client ID is not configured. Set $script:DiscordClientId in app\DiscordAuth.ps1 (or the HYP_DISCORD_CLIENT_ID env var).', 'HYP Tweaks', 'OK', 'Error') | Out-Null
        return $false
    }
    $verifier = New-CodeVerifier
    $challenge = Get-CodeChallenge $verifier
    $state = [Guid]::NewGuid().ToString('N')
    $authUrl = "https://discord.com/oauth2/authorize?client_id=$($script:DiscordClientId)&response_type=code&redirect_uri=$([Uri]::EscapeDataString($script:DiscordRedirect))&scope=$([Uri]::EscapeDataString('identify guilds'))&code_challenge=$challenge&code_challenge_method=S256&state=$state"

    $listener = New-Object System.Net.HttpListener
    $listener.Prefixes.Add("http://127.0.0.1:$($script:DiscordPort)/")
    try { $listener.Start() }
    catch {
        Write-AppLog ("Could not start local listener on port $($script:DiscordPort): " + $_.Exception.Message) 'Error'
        [System.Windows.MessageBox]::Show("Could not start the local login listener on port $($script:DiscordPort). Another program may be using it.", 'HYP Tweaks', 'OK', 'Error') | Out-Null
        return $false
    }
    try {
        Start-Process $authUrl
        $async = $listener.BeginGetContext($null, $null)
        $completed = $async.AsyncWaitHandle.WaitOne(300000)
        if (-not $completed) {
            Write-AppLog 'Discord login timed out.' 'Warn'
            return $false
        }
        $ctx = $listener.EndGetContext($async)
        $req = $ctx.Request
        $code = $req.QueryString['code']
        $returnedState = $req.QueryString['state']

        $respText = '<html><body style="font-family:sans-serif;text-align:center;padding:40px"><h2>Login complete</h2><p>You can close this window and return to HYP Tweaks.</p></body></html>'
        $bytes = [System.Text.Encoding]::UTF8.GetBytes($respText)
        $ctx.Response.ContentType = 'text/html'
        $ctx.Response.OutputStream.Write($bytes, 0, $bytes.Length)
        $ctx.Response.Close()

        if (-not $code -or $returnedState -ne $state) {
            Write-AppLog 'Discord callback missing code or state mismatch.' 'Warn'
            return $false
        }

        $body = @{
            client_id     = $script:DiscordClientId
            grant_type    = 'authorization_code'
            code          = [string]$code
            redirect_uri  = $script:DiscordRedirect
            code_verifier = $verifier
        }
        $tokenResp = Invoke-RestMethod -Uri 'https://discord.com/api/oauth2/token' -Method Post -Body $body -ContentType 'application/x-www-form-urlencoded' -ErrorAction Stop
        $accessToken = [string]$tokenResp.access_token
        $refreshToken = [string]$tokenResp.refresh_token
        $expiresIn = [int]$tokenResp.expires_in
        $expiresAt = (Get-Date).AddSeconds($expiresIn - 60)

        $headers = @{ Authorization = "Bearer $accessToken" }
        $user = Invoke-RestMethod -Uri 'https://discord.com/api/users/@me' -Headers $headers -ErrorAction Stop
        $guilds = Invoke-RestMethod -Uri 'https://discord.com/api/users/@me/guilds' -Headers $headers -ErrorAction Stop
        $isMember = @($guilds | Where-Object { [string]$_.id -eq $script:DiscordGuildId }).Count -gt 0

        $session = [pscustomobject]@{
            access_token  = $accessToken
            refresh_token = $refreshToken
            expires_at    = $expiresAt.ToString('s')
            user_id       = [string]$user.id
            username      = [string]$user.username
            verified_at   = if ($isMember) { (Get-Date).ToString('s') } else { $null }
        }
        Save-DiscordSession $session

        if (-not $isMember) {
            [System.Windows.MessageBox]::Show(("You are logged in as $($user.username), but you are not a member of the HYP TWEAKS Discord server.`n`nPlease join the server and try again.`n`n" + $script:DiscordInvite), 'HYP Tweaks', 'OK', 'Warning') | Out-Null
            return $false
        }
        return $true
    }
    finally {
        try { $listener.Stop() } catch { }
        try { $listener.Close() } catch { }
    }
}

function Show-DiscordGate {
    [xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Discord login required" Height="360" Width="520"
        WindowStartupLocation="CenterScreen" ResizeMode="NoResize"
        Background="#0B0808">
  <Grid Margin="24">
    <StackPanel>
      <TextBlock Text="HYP Tweaks requires Discord" FontSize="20" FontWeight="Bold" Foreground="#F6EEEE" Margin="0,0,0,8"/>
      <TextBlock Text="To use this app you must be logged into Discord and be a member of the HYP TWEAKS server." TextWrapping="Wrap" Foreground="#B39A9C" Margin="0,0,0,16"/>
      <TextBlock x:Name="StatusText" Text="Not verified." Foreground="#FF4D5E" Margin="0,0,0,16" TextWrapping="Wrap"/>
      <Button x:Name="JoinBtn" Content="Join Discord Server" Margin="0,0,0,8" Padding="12,8"/>
      <Button x:Name="LoginBtn" Content="Login with Discord" Margin="0,0,0,8" Padding="12,8"/>
      <Button x:Name="ContinueBtn" Content="Continue" IsEnabled="False" Margin="0,0,0,8" Padding="12,8"/>
      <Button x:Name="ExitBtn" Content="Exit" Padding="12,8"/>
    </StackPanel>
  </Grid>
</Window>
'@
    $reader = New-Object System.Xml.XmlNodeReader $xaml
    $window = [System.Windows.Markup.XamlReader]::Load($reader)
    $status = $window.FindName('StatusText')
    $joinBtn = $window.FindName('JoinBtn')
    $loginBtn = $window.FindName('LoginBtn')
    $continueBtn = $window.FindName('ContinueBtn')
    $exitBtn = $window.FindName('ExitBtn')

    $joinBtn.Add_Click({ Start-Process $script:DiscordInvite })
    $exitBtn.Add_Click({ $window.Close() })
    $loginBtn.Add_Click({
        $status.Text = 'Opening browser - complete the login there.'
        try { $ok = Invoke-DiscordAuth } catch { $ok = $false; Write-AppLog ("Discord auth error: " + $_.Exception.Message) 'Error' }
        if ($ok) {
            $status.Text = 'Verified! You can continue.'
            $status.Foreground = (New-Object System.Windows.Media.BrushConverter).ConvertFromString('#3ED598')
            $continueBtn.IsEnabled = $true
        }
        else {
            $status.Text = 'Not verified. Join the server and try again.'
            $status.Foreground = (New-Object System.Windows.Media.BrushConverter).ConvertFromString('#FF4D5E')
        }
    })
    $continueBtn.Add_Click({ $window.DialogResult = $true; $window.Close() })

    if (Test-DiscordMembership) {
        $status.Text = 'Already verified.'
        $status.Foreground = (New-Object System.Windows.Media.BrushConverter).ConvertFromString('#3ED598')
        $continueBtn.IsEnabled = $true
    }

    $window.FontFamily = $script:AppFont
    $window.FontSize = 13

    foreach ($btn in @($joinBtn, $loginBtn, $continueBtn, $exitBtn)) {
        $btn.FontFamily = $script:AppFont
        $btn.FontSize = 13
        $btn.Cursor = [System.Windows.Input.Cursors]::Hand
    }
    $joinBtn.Background = (New-Object System.Windows.Media.BrushConverter).ConvertFromString('#FF4D5E')
    $joinBtn.Foreground = [System.Windows.Media.Brushes]::White
    $joinBtn.FontWeight = 'SemiBold'
    $loginBtn.Background = (New-Object System.Windows.Media.BrushConverter).ConvertFromString('#FF4D5E')
    $loginBtn.Foreground = [System.Windows.Media.Brushes]::White
    $loginBtn.FontWeight = 'SemiBold'

    $result = $window.ShowDialog()
    return ($result -eq $true -and (Test-DiscordMembership))
}
