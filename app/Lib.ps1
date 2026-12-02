# ============================================================================
#  HYP Tweaks - core engine
#  Every change is applied through an "op" so the original state can be
#  captured and restored later. Nothing in here touches the UI.
# ============================================================================

$script:AppName    = 'HYP Tweaks'
$script:AppVersion = '1.0.4'
$script:DataDir    = Join-Path $env:LOCALAPPDATA 'HYP Tweaks'
$script:LogDir     = Join-Path $script:DataDir 'logs'
$script:StatePath  = Join-Path $script:DataDir 'state.json'
# Last good copy of the state file. The state holds the only record of every original value.
$script:StateBackupPath = Join-Path $script:DataDir 'state.json.bak'
$script:LogPath    = $null
$script:LogSink    = $null

function Initialize-AppEnvironment {
    foreach ($d in @($script:DataDir, $script:LogDir)) {
        if (-not (Test-Path -LiteralPath $d)) {
            New-Item -ItemType Directory -Path $d -Force | Out-Null
        }
    }
    if (-not $script:LogPath) {
        $script:LogPath = Join-Path $script:LogDir ('hyp-{0}.log' -f (Get-Date -Format 'yyyyMMdd-HHmmss'))
    }
}

# ------------------------------------------------------------------ edition ----
# The free build caps how many tweaks can be applied at once. The premium build is a
# separate copy of the app with AppEdition set to 'pro', and it only unlocks with a licence
# file signed by the vendor key: changing the flag on its own does not unlock anything.

$script:AppEdition = 'free'
$script:FreeApplyLimit = 20
$script:UsagePath = Join-Path $script:DataDir 'usage.json'
$script:AppDir = $PSScriptRoot
$script:UsedCache = $null
$script:ProCache = $null
$script:MachineId = $null

# Vendor RSA *public* key. Licences are signed with the matching private key, which is kept
# outside the app folder (%USERPROFILE%\hyp-tweaks-vendor by default) and never shipped.
$script:LicensePublicKey = '<RSAKeyValue><Modulus>nmr8dDlBkplmBRKDVP9DSkIObHwcHvGbTQw70764KVQqfDT9JMgxwsA7BVAh+dG49PXWy77wM951190YzqMgeLmMPO2ccS5k0VgTYz8pAzEhPhJl4oiCj1Xg+bJuxjCVJKnm/l6xyNzf3j11dbUCGqCl4xuJjZWlQd4w5gwp6pDCqTAIwu6qlzy+F2qHIYpzZzdGY5WswcsoeCa/G1i+E53WBEPoH1/3gtqkDF4lRYtiz0IkK9Erjq031ENy3tpbxP+crPLn7DY2R76Pakb0KJe9w6j0KsnTrmEOCnLT126QX2F9SorZnDPfCAbwXmmWOZoq6hxkqslp+oWlG+xwbQ==</Modulus><Exponent>AQAB</Exponent></RSAKeyValue>'

function Get-MachineId {
    if ($script:MachineId) { return $script:MachineId }
    $id = $null
    try {
        $key = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey('SOFTWARE\Microsoft\Cryptography')
        if ($key) {
            try { $id = [string]$key.GetValue('MachineGuid') } finally { $key.Close() }
        }
    }
    catch { }
    if (-not $id) { $id = [string]$env:COMPUTERNAME }
    $script:MachineId = $id.Trim()
    return $script:MachineId
}

function Test-RsaSignature {
    param([string]$Payload, [byte[]]$Signature)
    $rsa = New-Object System.Security.Cryptography.RSACryptoServiceProvider
    try {
        $rsa.PersistKeyInCsp = $false
        $rsa.FromXmlString($script:LicensePublicKey)
        return $rsa.VerifyData([System.Text.Encoding]::UTF8.GetBytes($Payload), 'SHA256', $Signature)
    }
    finally { $rsa.Clear() }
}

# A licence is a small JSON file, {"Payload":"...","Signature":"base64"}, where the payload
# is HYP-TWEAKS|pro|<machine id or any>|<yyyy-MM-dd or never>. It only counts when the
# signature verifies with the vendor key, so a licence cannot be edited or invented.
function Read-AppLicense {
    $denied = [pscustomobject]@{ Valid = $false; Reason = 'no licence file'; Expires = '' }
    $paths = @(Join-Path $script:DataDir 'license.key')
    if ($script:AppDir) { $paths += (Join-Path $script:AppDir 'license.key') }
    foreach ($path in $paths) {
        if (-not (Test-Path -LiteralPath $path)) { continue }
        try {
            $doc = (Get-Content -LiteralPath $path -Raw -Encoding UTF8) | ConvertFrom-Json -ErrorAction Stop
            $payload = [string]$doc.Payload
            $signature = [Convert]::FromBase64String([string]$doc.Signature)
            if (-not (Test-RsaSignature -Payload $payload -Signature $signature)) {
                $denied.Reason = 'licence signature is not valid'
                continue
            }
            $parts = $payload -split '\|'
            if ($parts.Count -ne 4 -or $parts[0] -ne 'HYP-TWEAKS' -or $parts[1] -ne 'pro') {
                $denied.Reason = 'licence is not a HYP Tweaks Pro licence'
                continue
            }
            if ($parts[2] -ne 'any' -and $parts[2] -ne (Get-MachineId)) {
                $denied.Reason = 'licence was issued for another machine'
                continue
            }
            $expires = $parts[3]
            if ($expires -ne 'never') {
                $when = [datetime]::MinValue
                if (-not [datetime]::TryParse($expires, [ref]$when)) {
                    $denied.Reason = 'licence has an unreadable expiry date'
                    continue
                }
                if ($when.Date -lt (Get-Date).Date) {
                    $denied.Reason = ('licence expired on {0}' -f $expires)
                    continue
                }
            }
            return [pscustomobject]@{ Valid = $true; Reason = 'licensed'; Expires = $expires }
        }
        catch { $denied.Reason = 'licence file is damaged' }
    }
    return $denied
}

# A copied or shared pro build stays locked until it carries a valid licence, so the premium
# edition cannot be unlocked by handing the folder around.
function Test-ProBuild {
    if ($script:AppEdition -ne 'pro') { return $false }
    if ($null -eq $script:ProCache) { $script:ProCache = [bool](Read-AppLicense).Valid }
    return $script:ProCache
}

# The usage file is read once per session and kept in $script:UsedCache; every quota check
# reads the cache instead of the disk. A batch worker runs in its own runspace, so the UI
# calls Reset-UsageCache after each batch to pick up what that worker recorded.
# Everything the state file still lists as applied is charged as well, so deleting usage.json
# (or state.json) cannot hand slots back: only a successful revert refunds one.
function Get-UsedTweaks {
    if (Test-ProBuild) { return @{} }
    if ($null -eq $script:UsedCache) {
        $used = @{}
        try {
            if (Test-Path -LiteralPath $script:UsagePath) {
                $raw = Get-Content -LiteralPath $script:UsagePath -Raw -Encoding UTF8
                if ($raw -and $raw.Trim().Length -gt 0) {
                    foreach ($id in @(($raw | ConvertFrom-Json).Used)) {
                        if ($id) { $used[[string]$id] = $true }
                    }
                }
            }
        }
        catch { }
        $added = $false
        $applied = Get-AppState
        foreach ($id in @($applied.Keys)) {
            $key = [string]$id
            if ($applied[$id].Applied -and -not $used.ContainsKey($key)) {
                $used[$key] = $true
                $added = $true
            }
        }
        $script:UsedCache = $used
        if ($added) { [void](Save-UsageFile) }
    }
    return $script:UsedCache
}

# Rename over the destination in one step (MoveFileEx with REPLACE_EXISTING), which
# NTFS does atomically: readers only ever see the old file or the complete new one.
function Move-FileAtomic([string]$Source, [string]$Destination) {
    if (-not ('Hyp.FileNative' -as [type])) {
        Add-Type -Namespace Hyp -Name FileNative -MemberDefinition @'
[System.Runtime.InteropServices.DllImport("kernel32.dll", CharSet = System.Runtime.InteropServices.CharSet.Unicode, SetLastError = true)]
public static extern bool MoveFileEx(string lpExistingFileName, string lpNewFileName, int dwFlags);
'@
    }
    # 0x1 = replace an existing file, 0x8 = do not return until the move is flushed
    if ([Hyp.FileNative]::MoveFileEx($Source, $Destination, 9)) { return }
    try { [System.IO.File]::Delete($Destination) } catch { }
    [System.IO.File]::Move($Source, $Destination)
}

function Reset-UsageCache {
    $script:UsedCache = $null
}

# Write to a temp file next to it and rename over the original, so an interrupted write
# can never leave a truncated usage.json that would hand the limit back.
function Save-UsageFile {
    $json = (@{ Used = @((Get-UsedTweaks).Keys | Sort-Object) } | ConvertTo-Json)
    $tmp = Join-Path $script:DataDir ('usage.{0}.tmp' -f [Guid]::NewGuid().ToString('N'))
    try {
        [void][System.IO.Directory]::CreateDirectory($script:DataDir)
        [System.IO.File]::WriteAllText($tmp, $json, (New-Object System.Text.UTF8Encoding($false)))
        Move-FileAtomic $tmp $script:UsagePath
        return $true
    }
    catch {
        try { if ([System.IO.File]::Exists($tmp)) { [System.IO.File]::Delete($tmp) } } catch { }
        Write-AppLog ('Could not save usage file: ' + $_.Exception.Message) 'Warn'
        return $false
    }
}

# -1 means unlimited (premium build).
function Get-ApplyAllowance {
    if (Test-ProBuild) { return -1 }
    return [Math]::Max(0, $script:FreeApplyLimit - (Get-UsedTweaks).Count)
}

# Reverting a tweak gives its slot back, so the counter follows what is actually applied.
function Unregister-TweakUse([string]$id) {
    if (Test-ProBuild) { return }
    $used = Get-UsedTweaks
    if (-not $used.ContainsKey($id)) { return }
    [void]$used.Remove($id)
    [void](Save-UsageFile)
}

function Write-AppLog {
    param(
        [string]$Message,
        [ValidateSet('Info', 'Ok', 'Warn', 'Error', 'Step')]
        [string]$Level = 'Info'
    )
    $line = '{0}  {1}' -f (Get-Date -Format 'HH:mm:ss'), $Message
    if ($script:LogSink) {
        try { & $script:LogSink $line $Level } catch { }
    }
    if ($script:LogPath) {
        try { Add-Content -LiteralPath $script:LogPath -Value ('[{0}] {1}' -f $Level, $line) -Encoding UTF8 } catch { }
    }
}

function Test-IsAdmin {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

# HKCU while elevated is the hive of the account that approved UAC. When that is a different
# account than the one signed in on the desktop, a HKCU tweak would quietly change the
# administrator's settings, so those ops are refused instead.
$script:UserHiveMatch = $null
function Test-SameUserHive {
    if ($null -ne $script:UserHiveMatch) { return $script:UserHiveMatch }
    $script:UserHiveMatch = $true
    if (-not (Test-IsAdmin)) { return $true }
    try {
        $me = [Security.Principal.WindowsIdentity]::GetCurrent().Name
        $shell = Get-CimInstance -ClassName Win32_Process -Filter "Name='explorer.exe'" -ErrorAction Stop |
            Select-Object -First 1
        if ($shell) {
            $owner = Invoke-CimMethod -InputObject $shell -MethodName GetOwner -ErrorAction Stop
            if ($owner.User) {
                $theirs = '{0}\{1}' -f $owner.Domain, $owner.User
                if ($theirs -ine $me) {
                    Write-AppLog ("HKCU is {0} but the desktop is signed in as {1}" -f $me, $theirs) 'Warn'
                    $script:UserHiveMatch = $false
                }
            }
        }
    }
    catch { }
    return $script:UserHiveMatch
}

# ---------------------------------------------------------------- interop ----

$script:InteropSource = @'
using System;
using System.Runtime.InteropServices;

namespace HYP
{
    public static class Native
    {
        [DllImport("ntdll.dll", SetLastError = true)]
        private static extern int NtSetTimerResolution(uint desired, bool set, out uint current);

        [DllImport("ntdll.dll", SetLastError = true)]
        private static extern int NtQueryTimerResolution(out uint min, out uint max, out uint current);

        [DllImport("user32.dll", SetLastError = true)]
        private static extern bool SystemParametersInfo(uint action, uint param, IntPtr vparam, uint winini);

        public static string SetTimer(ushort hundredNs)
        {
            uint cur;
            int status = NtSetTimerResolution(hundredNs, true, out cur);
            return string.Format("timer resolution now {0:0.###} ms (status {1})", cur / 10000.0, status);
        }

        public static string ResetTimer()
        {
            uint min, max, cur, ignored;
            NtQueryTimerResolution(out min, out max, out cur);
            NtSetTimerResolution(cur, false, out ignored);
            return "timer resolution released";
        }

        public static string SetMouseAcceleration(bool enabled)
        {
            int[] values = new int[] { enabled ? 6 : 0, enabled ? 10 : 0, enabled ? 1 : 0 };
            GCHandle handle = GCHandle.Alloc(values, GCHandleType.Pinned);
            try
            {
                bool ok = SystemParametersInfo(0x0004, 0, handle.AddrOfPinnedObject(), 0x0001 | 0x0002);
                return ok ? (enabled ? "mouse acceleration enabled" : "mouse acceleration disabled")
                          : ("SystemParametersInfo failed (" + Marshal.GetLastWin32Error() + ")");
            }
            finally { handle.Free(); }
        }

        public static string SetAnimations(bool enabled)
        {
            bool ok = SystemParametersInfo(0x800A, enabled ? 1u : 0u, IntPtr.Zero, 0x0001 | 0x0002);
            return ok ? "window animations updated" : "could not update animations";
        }
    }
}
'@

function Initialize-AppTypes {
    if (-not ('HYP.Native' -as [type])) {
        Add-Type -TypeDefinition $script:InteropSource -Language CSharp -ErrorAction Stop
    }
}

# --------------------------------------------------------------- registry ----

function Get-RegRootKey {
    param([string]$Hive)
    switch ($Hive.ToUpperInvariant()) {
        'HKLM' { return [Microsoft.Win32.Registry]::LocalMachine }
        'HKCU' { return [Microsoft.Win32.Registry]::CurrentUser }
        'HKCR' { return [Microsoft.Win32.Registry]::ClassesRoot }
        'HKU'  { return [Microsoft.Win32.Registry]::Users }
        default { throw "Unknown registry hive: $Hive" }
    }
}

function ConvertTo-RegKind {
    param([string]$RType)
    switch (([string]$RType).ToUpperInvariant()) {
        'DWORD'        { return [Microsoft.Win32.RegistryValueKind]::DWord }
        'QWORD'        { return [Microsoft.Win32.RegistryValueKind]::QWord }
        'STRING'       { return [Microsoft.Win32.RegistryValueKind]::String }
        'EXPANDSTRING' { return [Microsoft.Win32.RegistryValueKind]::ExpandString }
        'BINARY'       { return [Microsoft.Win32.RegistryValueKind]::Binary }
        'MULTISTRING'  { return [Microsoft.Win32.RegistryValueKind]::MultiString }
        default        { return [Microsoft.Win32.RegistryValueKind]::String }
    }
}

function ConvertTo-RegData {
    param($Kind, $Value)
    switch ($Kind) {
        'DWord' {
            $asLong = [int64]$Value
            $unsigned = [uint32]($asLong -band 0xFFFFFFFFL)
            return [BitConverter]::ToInt32([BitConverter]::GetBytes($unsigned), 0)
        }
        'QWord' {
            return [int64]$Value
        }
        'Binary' {
            if ($Value -is [byte[]]) { return $Value }
            if ($Value -is [array]) { return [byte[]]$Value }
            try { return [Convert]::FromBase64String([string]$Value) } catch { return [byte[]]@() }
        }
        'MultiString' {
            if ($Value -is [array]) { return [string[]]$Value }
            return [string[]](([string]$Value) -split ';')
        }
        default {
            return [string]$Value
        }
    }
}

function Read-RegEntry {
    param($Hive, $Path, $Name)
    $root = Get-RegRootKey $Hive
    $key = $root.OpenSubKey($Path, $false)
    if (-not $key) {
        return [pscustomobject]@{ Exists = $false; Value = $null; Type = $null }
    }
    try {
        $lookup = if ($Name -eq '(Default)') { '' } else { [string]$Name }
        $found = $false
        foreach ($n in @($key.GetValueNames())) {
            if ($n -ieq $lookup) { $lookup = $n; $found = $true; break }
        }
        if (-not $found) {
            return [pscustomobject]@{ Exists = $false; Value = $null; Type = $null }
        }
        return [pscustomobject]@{
            Exists = $true
            Value  = $key.GetValue($lookup)
            Type   = $key.GetValueKind($lookup)
        }
    }
    finally { $key.Close() }
}

function Write-RegEntry {
    param($Hive, $Path, $Name, $RType = 'DWord', $Value)
    $root = Get-RegRootKey $Hive
    $key = $root.CreateSubKey($Path)
    if (-not $key) { throw "cannot create registry key $Hive\$Path" }
    try {
        $kind = ConvertTo-RegKind $RType
        $data = ConvertTo-RegData $kind $Value
        $target = if ($Name -eq '(Default)') { '' } else { [string]$Name }
        $key.SetValue($target, $data, $kind)
    }
    finally { $key.Close() }
}

function Remove-RegEntry {
    param($Hive, $Path, $Name)
    $root = Get-RegRootKey $Hive
    $key = $root.OpenSubKey($Path, $true)
    if (-not $key) { return }
    try {
        $target = if ($Name -eq '(Default)') { '' } else { [string]$Name }
        $key.DeleteValue($target, $false)
    }
    finally { $key.Close() }
    # A revert must not leave an empty key behind when the app created that key for this
    # value (for example a QoS rule or an IFEO PerfOptions subkey). Climb while the key is
    # completely empty, stop at the first key that still holds anything, and never climb
    # above the two-segment roots.
    $current = $Path
    while ($current -and (($current -split '\\').Count -gt 2)) {
        $probe = $root.OpenSubKey($current, $true)
        if (-not $probe) { return }
        try { $empty = ($probe.SubKeyCount -eq 0 -and $probe.ValueCount -eq 0) }
        finally { $probe.Close() }
        if (-not $empty) { return }
        try { $root.DeleteSubKey($current, $false) } catch { return }
        $cut = $current.LastIndexOf('\')
        if ($cut -lt 0) { return }
        $current = $current.Substring(0, $cut)
    }
}

# ------------------------------------------------------------------ state ----

# Parse one state file into the id -> entry map used everywhere else.
function Read-StateFile([string]$Path) {
    $state = @{}
    $raw = Get-Content -LiteralPath $Path -Raw -Encoding UTF8
    if (-not $raw -or $raw.Trim().Length -eq 0) { return $state }
    # -ErrorAction Stop: a truncated file must raise, not quietly parse to nothing.
    $obj = $raw | ConvertFrom-Json -ErrorAction Stop
    if ($null -eq $obj) { throw 'state file is not valid JSON' }
    foreach ($p in $obj.PSObject.Properties) {
        $entry = $p.Value
        $state[$p.Name] = @{
            Applied = [bool]$entry.applied
            Backups = @($entry.backups)
            # Kept so conflict detection still works after a restart: two tweaks that write
            # the same setting (an on/off pair, say) must not both be applied.
            Targets = @($entry.targets)
            When    = [string]$entry.when
        }
    }
    return $state
}

function Get-AppState {
    if (Test-Path -LiteralPath $script:StatePath) {
        try { return (Read-StateFile $script:StatePath) }
        catch {
            Write-AppLog ("state file could not be read: {0}" -f $_.Exception.Message) 'Error'
            # state.json is the only record of the original values, so fall back to the copy
            # kept from the last good save instead of pretending nothing was applied.
            if (Test-Path -LiteralPath $script:StateBackupPath) {
                try {
                    $state = Read-StateFile $script:StateBackupPath
                    Write-AppLog ("recovered {0} applied tweak(s) from the state backup" -f $state.Count) 'Warn'
                    return $state
                }
                catch {
                    Write-AppLog ("state backup could not be read either: {0}" -f $_.Exception.Message) 'Error'
                }
            }
            else {
                Write-AppLog 'no state backup exists - applied tweaks can no longer be reverted automatically' 'Error'
            }
        }
    }
    return @{}
}

# Write next to it and rename over the original, keeping the previous file as .bak: a bad or
# interrupted write must never be able to destroy the only copy of the original values.
function Save-AppState {
    param($State)
    $tmp = Join-Path $script:DataDir ('state.{0}.tmp' -f [Guid]::NewGuid().ToString('N'))
    try {
        $out = [ordered]@{}
        foreach ($key in @($State.Keys)) { $out[[string]$key] = $State[$key] }
        $json = $out | ConvertTo-Json -Depth 12
        [void][System.IO.Directory]::CreateDirectory($script:DataDir)
        [System.IO.File]::WriteAllText($tmp, $json, (New-Object System.Text.UTF8Encoding($false)))
        if ([System.IO.File]::Exists($script:StatePath)) {
            # ReplaceFile swaps the new file in and keeps the old one as .bak in one atomic step.
            try {
                [System.IO.File]::Replace($tmp, $script:StatePath, $script:StateBackupPath, $true)
                return
            }
            catch {
                Write-AppLog ("the state backup could not be rotated: {0}" -f $_.Exception.Message) 'Warn'
            }
        }
        Move-FileAtomic $tmp $script:StatePath
    }
    catch {
        Write-AppLog ("state file could not be written: {0}" -f $_.Exception.Message) 'Error'
    }
    finally {
        try { if ([System.IO.File]::Exists($tmp)) { [System.IO.File]::Delete($tmp) } } catch { }
    }
}

function Find-Backup {
    param($Backups, [string]$Kind, $Match)
    if (-not $Backups) { return $null }
    $result = $null
    foreach ($b in @($Backups)) {
        if (-not $b) { continue }
        if ([string]$b.Kind -ne $Kind) { continue }
        $ok = $true
        foreach ($k in @($Match.Keys)) {
            if ([string]$b.$k -ne [string]$Match[$k]) { $ok = $false; break }
        }
        if ($ok) { $result = $b }
    }
    return $result
}

function Normalize-ServiceStart {
    param([string]$Start)
    switch (([string]$Start).ToLowerInvariant()) {
        'auto'          { return 'Automatic' }
        'automatic'     { return 'Automatic' }
        'delayed-auto'  { return 'AutomaticDelayed' }
        'automaticdelayed' { return 'AutomaticDelayed' }
        'demand'        { return 'Manual' }
        'manual'        { return 'Manual' }
        default         { return 'Disabled' }
    }
}

function Set-ServiceStartMode {
    param([string]$Name, [string]$Start)
    $map = @{
        'Disabled'         = 'disabled'
        'Manual'           = 'demand'
        'Automatic'        = 'auto'
        'AutomaticDelayed' = 'delayed-auto'
    }
    $target = Normalize-ServiceStart $Start
    $arg = $map[$target]
    $out = & sc.exe config $Name start= $arg 2>&1
    if ($LASTEXITCODE -ne 0) {
        throw ("sc config {0} failed: {1}" -f $Name, (($out | Out-String).Trim()))
    }
    return $target
}

function Get-NicAdapterKeys {
    $base = 'SYSTEM\CurrentControlSet\Control\Class\{4d36e972-e325-11ce-bfc1-08002be10318}'
    $root = Get-RegRootKey 'HKLM'
    $classKey = $root.OpenSubKey($base)
    if (-not $classKey) { return @() }
    $subs = @($classKey.GetSubKeyNames())
    $classKey.Close()
    $found = @()
    foreach ($sub in $subs) {
        if ($sub -notmatch '^\d{4}$') { continue }
        $path = "$base\$sub"
        $desc = Read-RegEntry -Hive 'HKLM' -Path $path -Name 'DriverDesc'
        if (-not $desc.Exists) { continue }
        if ([string]$desc.Value -match 'WAN Miniport|Loopback') { continue }
        $found += [pscustomobject]@{ Path = $path; Name = [string]$desc.Value }
    }
    return $found
}

# --------------------------------------------------------------- conflicts ----

# Two tweaks that write the same registry value, service or task cannot both stay applied:
# reverting one would silently undo the other's value. Every target gets a stable key.
function Get-OpTargetKey {
    param($Op)
    switch ([string]$Op.Kind) {
        'reg'     { return ('reg|{0}|{1}|{2}' -f $Op.Hive, $Op.Path, $Op.Name).ToLowerInvariant() }
        'service' { return ('svc|{0}' -f $Op.Name).ToLowerInvariant() }
        'task'    { return ('task|{0}{1}' -f $Op.TaskPath, $Op.TaskName).ToLowerInvariant() }
        'bcd'     { return ('bcd|{0}' -f $Op.Key).ToLowerInvariant() }
        'plan'    { return 'power-plan' }
        default   { return $null }
    }
}

function Get-TweakTargetKeys {
    param($Tweak)
    $keys = @()
    foreach ($op in @($Tweak.Ops)) {
        $key = Get-OpTargetKey $op
        if ($key) { $keys += $key }
    }
    return @($keys | Select-Object -Unique)
}

function Find-TweakConflict {
    param($State, [string]$Id, $Targets)
    if (-not $Targets -or $Targets.Count -eq 0) { return $null }
    foreach ($other in @($State.Keys)) {
        if ([string]$other -eq $Id) { continue }
        $theirs = @($State[$other].Targets)
        foreach ($key in $Targets) {
            if ($theirs -contains $key) {
                return ('it changes the same setting as {0}' -f $other)
            }
        }
    }
    return $null
}

# -------------------------------------------------------------------- ops ----

function Invoke-TweakOp {
    param($Op, [bool]$Revert, $Backups)

    switch ([string]$Op.Kind) {

        'reg' {
            if ($Op.Hive -ieq 'HKCU' -and -not (Test-SameUserHive)) {
                throw 'this HKCU value belongs to another account than the signed-in desktop user'
            }
            if ($Revert) {
                if ($Op.ContainsKey('RevValue') -and $null -ne $Op.RevValue) {
                    $rtype = if ($Op.ContainsKey('RevType') -and $Op.RevType) { $Op.RevType } else { $Op.RType }
                    Write-RegEntry -Hive $Op.Hive -Path $Op.Path -Name $Op.Name -RType $rtype -Value $Op.RevValue
                    Write-AppLog ("    reg {0}\{1} :: {2} = {3}" -f $Op.Hive, $Op.Path, $Op.Name, $Op.RevValue)
                }
                else {
                    $b = Find-Backup $Backups 'reg' @{ Hive = $Op.Hive; Path = $Op.Path; Name = $Op.Name }
                    if ($b -and $b.Existed) {
                        Write-RegEntry -Hive $Op.Hive -Path $Op.Path -Name $Op.Name -RType $b.RType -Value $b.Value
                        Write-AppLog ("    reg restored {0}\{1} :: {2}" -f $Op.Hive, $Op.Path, $Op.Name)
                    }
                    else {
                        Remove-RegEntry -Hive $Op.Hive -Path $Op.Path -Name $Op.Name
                        Write-AppLog ("    reg removed {0}\{1} :: {2}" -f $Op.Hive, $Op.Path, $Op.Name)
                    }
                }
            }
            else {
                $current = Read-RegEntry -Hive $Op.Hive -Path $Op.Path -Name $Op.Name
                if ($null -ne $Backups) {
                    [void]$Backups.Add([pscustomobject]@{
                        Kind    = 'reg'
                        Hive    = $Op.Hive
                        Path    = $Op.Path
                        Name    = $Op.Name
                        Existed = [bool]$current.Exists
                        RType   = [string]$current.Type
                        Value   = $current.Value
                    })
                }
                Write-RegEntry -Hive $Op.Hive -Path $Op.Path -Name $Op.Name -RType $Op.RType -Value $Op.Value
                Write-AppLog ("    reg {0}\{1} :: {2} = {3}" -f $Op.Hive, $Op.Path, $Op.Name, $Op.Value)
            }
        }

        'service' {
            $svc = Get-CimInstance -ClassName Win32_Service -Filter ("Name='{0}'" -f $Op.Name) -ErrorAction SilentlyContinue
            if (-not $svc) { throw "service '$($Op.Name)' not found on this system" }
            if ($Revert) {
                $b = Find-Backup $Backups 'service' @{ Name = $Op.Name }
                if ($Op.ContainsKey('RevertStart') -and $Op.RevertStart) { $target = $Op.RevertStart }
                elseif ($b) { $target = $b.Start }
                else { $target = 'Manual' }
            }
            else {
                if ($null -ne $Backups) {
                    [void]$Backups.Add([pscustomobject]@{ Kind = 'service'; Name = $Op.Name; Start = [string]$svc.StartMode })
                }
                $target = if ($Op.ContainsKey('Start') -and $Op.Start) { $Op.Start } else { 'Disabled' }
            }
            $applied = Set-ServiceStartMode -Name $Op.Name -Start $target
            Write-AppLog ("    service {0} -> {1}" -f $Op.Name, $applied)
        }

        'task' {
            $tp = [string]$Op.TaskPath
            $tn = [string]$Op.TaskName
            $task = Get-ScheduledTask -TaskPath $tp -TaskName $tn -ErrorAction SilentlyContinue
            if (-not $task) {
                Write-AppLog ("    task not found: {0}{1}" -f $tp, $tn) 'Warn'
                return
            }
            if ($Revert) {
                $b = Find-Backup $Backups 'task' @{ TaskPath = $tp; TaskName = $tn }
                if ($b) { $target = [string]$b.State } else { $target = 'Ready' }
            }
            else {
                if ($null -ne $Backups) {
                    [void]$Backups.Add([pscustomobject]@{ Kind = 'task'; TaskPath = $tp; TaskName = $tn; State = [string]$task.State })
                }
                $target = if ($Op.ContainsKey('State') -and $Op.State) { $Op.State } else { 'Disabled' }
            }
            if ($target -eq 'Disabled') {
                Disable-ScheduledTask -TaskPath $tp -TaskName $tn -ErrorAction Stop | Out-Null
            }
            else {
                Enable-ScheduledTask -TaskPath $tp -TaskName $tn -ErrorAction Stop | Out-Null
            }
            Write-AppLog ("    task {0}{1} -> {2}" -f $tp, $tn, $target)
        }

        'cmd' {
            $command = if ($Revert) {
                if ($Op.ContainsKey('RevertCmd') -and $Op.RevertCmd) { $Op.RevertCmd } else { $null }
            }
            else { [string]$Op.Cmd }
            if (-not $command) {
                if ($Revert) {
                    Write-AppLog '    no revert command for this op (nothing to undo)' 'Warn'
                    return 'no-undo'
                }
                return
            }
            $out = & cmd.exe /c $command 2>&1
            $text = (($out | Out-String).Trim())
            if ($LASTEXITCODE -ne 0) { throw ("command failed: {0} :: {1}" -f $command, $text) }
            if ($text) { Write-AppLog ("    {0}" -f $text) } else { Write-AppLog ("    {0}" -f $command) }
        }

        'ps' {
            $code = if ($Revert) {
                if ($Op.ContainsKey('RevertScript') -and $Op.RevertScript) { $Op.RevertScript } else { $null }
            }
            else { [string]$Op.Script }
            if (-not $code) {
                if ($Revert) { Write-AppLog '    no revert script for this op (nothing to undo)' 'Warn' }
                return
            }
            $output = & ([scriptblock]::Create($code)) 2>&1
            foreach ($line in @($output)) {
                if ($null -ne $line -and "$line".Trim()) { Write-AppLog ("    {0}" -f $line) }
            }
        }

        'appx' {
            if ($Revert) {
                # Nothing here can reinstall the app. If it is back (the user restored it from
                # the Store), the change is effectively undone; otherwise it stays applied.
                $present = @(Get-AppxPackage -AllUsers -Name $Op.Pattern -ErrorAction SilentlyContinue)
                if ($present.Count -gt 0) {
                    Write-AppLog ("    {0} is installed again - nothing left to undo" -f $Op.Pattern)
                    return
                }
                Write-AppLog ("    {0} was removed and cannot be restored here - reinstall it from the Microsoft Store" -f $Op.Pattern) 'Warn'
                return 'no-undo'
            }
            $packages = @(Get-AppxPackage -AllUsers -Name $Op.Pattern -ErrorAction SilentlyContinue)
            foreach ($pkg in $packages) {
                try {
                    Remove-AppxPackage -Package $pkg.PackageFullName -AllUsers -ErrorAction Stop
                    Write-AppLog ("    removed app: {0}" -f $pkg.Name) 'Ok'
                }
                catch {
                    Write-AppLog ("    could not remove {0}: {1}" -f $pkg.Name, $_.Exception.Message) 'Warn'
                }
            }
            $provisioned = @(Get-AppxProvisionedPackage -Online -ErrorAction SilentlyContinue |
                Where-Object { $_.DisplayName -like $Op.Pattern })
            foreach ($prov in $provisioned) {
                try { Remove-AppxProvisionedPackage -Online -PackageName $prov.PackageName -ErrorAction Stop | Out-Null } catch { }
            }
            if ($packages.Count -eq 0) { Write-AppLog ("    not installed: {0}" -f $Op.Pattern) }
        }

        'nic' {
            $adapters = @(Get-NicAdapterKeys)
            if ($adapters.Count -eq 0) { throw 'no matching network adapters found' }
            $touched = 0
            foreach ($adapter in $adapters) {
                $path = $adapter.Path
                foreach ($prop in @($Op.Props.Keys)) {
                    if ($Revert) {
                        $backup = Find-Backup $Backups 'nic' @{ Path = $path; Name = $prop }
                        if ($backup -and $backup.Existed) {
                            Write-RegEntry -Hive 'HKLM' -Path $path -Name $prop -RType $backup.RType -Value $backup.Value
                        }
                        else {
                            Remove-RegEntry -Hive 'HKLM' -Path $path -Name $prop
                        }
                    }
                    else {
                        $current = Read-RegEntry -Hive 'HKLM' -Path $path -Name $prop
                        if ($null -ne $Backups) {
                            [void]$Backups.Add([pscustomobject]@{
                                Kind = 'nic'; Path = $path; Name = $prop
                                Existed = [bool]$current.Exists
                                RType = [string]$current.Type
                                Value = $current.Value
                            })
                        }
                        Write-RegEntry -Hive 'HKLM' -Path $path -Name $prop -RType 'String' -Value ([string]$Op.Props[$prop])
                    }
                    $touched++
                }
            }
            Write-AppLog ("    adapter properties updated on {0} adapter(s) ({1} values)" -f $adapters.Count, $touched)
        }

        'iface' {
            $base = 'SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces'
            $root = Get-RegRootKey 'HKLM'
            $key = $root.OpenSubKey($base)
            if (-not $key) { throw 'TCP/IP interfaces key not found' }
            $subs = @($key.GetSubKeyNames())
            $key.Close()
            $touched = 0
            foreach ($sub in $subs) {
                $path = "$base\$sub"
                $hasIp = (Read-RegEntry -Hive 'HKLM' -Path $path -Name 'DhcpIPAddress').Exists -or
                         (Read-RegEntry -Hive 'HKLM' -Path $path -Name 'IPAddress').Exists
                if (-not $hasIp) { continue }
                foreach ($name in @($Op.Values.Keys)) {
                    if ($Revert) {
                        $backup = Find-Backup $Backups 'iface' @{ Path = $path; Name = $name }
                        if ($backup -and $backup.Existed) {
                            Write-RegEntry -Hive 'HKLM' -Path $path -Name $name -RType $backup.RType -Value $backup.Value
                        }
                        else {
                            Remove-RegEntry -Hive 'HKLM' -Path $path -Name $name
                        }
                    }
                    else {
                        $current = Read-RegEntry -Hive 'HKLM' -Path $path -Name $name
                        if ($null -ne $Backups) {
                            [void]$Backups.Add([pscustomobject]@{
                                Kind = 'iface'; Path = $path; Name = $name
                                Existed = [bool]$current.Exists
                                RType = [string]$current.Type
                                Value = $current.Value
                            })
                        }
                        Write-RegEntry -Hive 'HKLM' -Path $path -Name $name -RType 'DWord' -Value $Op.Values[$name]
                    }
                    $touched++
                }
            }
            Write-AppLog ("    TCP interfaces updated: {0} values" -f $touched)
            if ($touched -eq 0) { throw 'no active TCP interfaces found' }
        }

        'bcd' {
            if ($Revert) {
                $command = if ($Op.ContainsKey('RevertCmd') -and $Op.RevertCmd) { $Op.RevertCmd } else { "bcdedit /deletevalue $($Op.Key)" }
            }
            else {
                $command = "bcdedit /set $($Op.Key) $($Op.Value)"
            }
            $out = & cmd.exe /c $command 2>&1
            $text = (($out | Out-String).Trim())
            if ($LASTEXITCODE -ne 0) {
                if ($Revert -and $text -match 'not exist|not found|cannot find') {
                    Write-AppLog ("    {0} (already absent)" -f $Op.Key) 'Info'
                    return
                }
                throw ("{0} failed: {1}" -f $command, $text)
            }
            Write-AppLog ("    {0}" -f $command)
        }

        'timer' {
            Initialize-AppTypes
            if ($Revert) { $message = [HYP.Native]::ResetTimer() }
            else { $message = [HYP.Native]::SetTimer([uint16]$Op.HundredNanoseconds) }
            Write-AppLog ("    {0}" -f $message)
        }

        'plan' {
            if ($Revert) {
                $backup = Find-Backup $Backups 'plan' @{}
                $target = if ($backup) { [string]$backup.Guid } else { 'SCHEME_BALANCED' }
                & powercfg /setactive $target | Out-Null
                Write-AppLog ("    power plan restored: {0}" -f $target)
            }
            else {
                $active = ((& powercfg /getactivescheme) | Out-String)
                $previous = 'SCHEME_BALANCED'
                if ($active -match '([0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})') {
                    $previous = $Matches[1]
                }
                if ($null -ne $Backups) {
                    [void]$Backups.Add([pscustomobject]@{ Kind = 'plan'; Guid = $previous })
                }
                $existing = @(& powercfg /list)
                $targetGuid = [string]$Op.Guid
                if (-not ($existing -match [regex]::Escape($targetGuid))) {
                    if ($Op.ContainsKey('DuplicateIfMissing') -and $Op.DuplicateIfMissing) {
                        $dup = ((& powercfg -duplicatescheme $Op.Guid) | Out-String)
                        if ($dup -match '([0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})') {
                            $targetGuid = $Matches[1]
                        }
                    }
                    else {
                        throw 'power plan is not available on this system'
                    }
                }
                $out = & powercfg /setactive $targetGuid 2>&1
                if ($LASTEXITCODE -ne 0) { throw ("powercfg setactive failed: {0}" -f ($out | Out-String)) }
                Write-AppLog ("    power plan activated: {0}" -f $targetGuid)
            }
        }

        default {
            throw "unknown op kind '$($Op.Kind)'"
        }
    }
}

# ------------------------------------------------------------ apply/revert ----

function Invoke-TweakOpBatch {
    param($Tweak, [bool]$Revert, $Backups)
    $errors = 0
    $changed = 0
    foreach ($op in @($Tweak.Ops)) {
        try {
            $result = Invoke-TweakOp -Op $op -Revert $Revert -Backups $Backups
            # A step with no undo means the change is still in place, so the tweak is not
            # reverted: keep it applied instead of reporting a success that never happened.
            if ($Revert -and (@($result) -contains 'no-undo')) {
                $errors++
                Write-AppLog ("  ! {0}: this step has no undo, so the tweak stays applied" -f $Tweak.Name) 'Warn'
            }
            elseif (-not $Revert) { $changed++ }
        }
        catch {
            $errors++
            Write-AppLog ("  ! {0}: {1}" -f $Tweak.Name, $_.Exception.Message) 'Error'
        }
    }
    return [pscustomobject]@{ Errors = $errors; Changed = $changed }
}

function Invoke-TweakApply {
    param($Tweak, $State)
    Write-AppLog ("Applying: {0}" -f $Tweak.Name) 'Step'
    # The UI checks the limit too, but the engine refuses on its own so a stale queue or a
    # second instance cannot go past it.
    if (-not (Test-ProBuild) -and -not (Get-UsedTweaks).ContainsKey($Tweak.Id) -and (Get-ApplyAllowance) -le 0) {
        Write-AppLog ("  ! {0}: the {1}-tweak limit is reached - nothing was changed" -f $Tweak.Name, $script:FreeApplyLimit) 'Warn'
        return 1
    }
    $targets = @(Get-TweakTargetKeys $Tweak)
    $conflict = Find-TweakConflict $State $Tweak.Id $targets
    if ($conflict) {
        Write-AppLog ("  ! {0}: {1} - nothing was changed" -f $Tweak.Name, $conflict) 'Warn'
        return 1
    }
    $backups = New-Object System.Collections.ArrayList
    $batch = Invoke-TweakOpBatch -Tweak $Tweak -Revert $false -Backups $backups
    if ($batch.Changed -eq 0) {
        # Nothing took effect, so nothing is recorded and no apply slot is spent.
        Write-AppLog ("Failed: {0} - no change was made" -f $Tweak.Name) 'Error'
        return [Math]::Max(1, $batch.Errors)
    }
    $State[$Tweak.Id] = @{
        Applied = $true
        Backups = @($backups)
        Targets = @($targets)
        When    = (Get-Date).ToString('s')
    }
    Save-AppState $State
    if ($batch.Errors -eq 0) {
        Write-AppLog ("Done: {0}" -f $Tweak.Name) 'Ok'
    }
    else {
        Write-AppLog ("Partly applied: {0} - {1} step(s) failed. What did apply is recorded and uses an apply slot; revert the tweak to undo it." -f $Tweak.Name, $batch.Errors) 'Warn'
    }
    return $batch.Errors
}

function Invoke-TweakRevert {
    param($Tweak, $State)
    Write-AppLog ("Reverting: {0}" -f $Tweak.Name) 'Step'
    $backups = @()
    if ($State.ContainsKey($Tweak.Id)) { $backups = @($State[$Tweak.Id].Backups) }
    $batch = Invoke-TweakOpBatch -Tweak $Tweak -Revert $true -Backups $backups
    if ($batch.Errors -eq 0) {
        if ($State.ContainsKey($Tweak.Id)) {
            $State.Remove($Tweak.Id)
            Save-AppState $State
        }
        Unregister-TweakUse $Tweak.Id
        Write-AppLog ("Reverted: {0}" -f $Tweak.Name) 'Ok'
        return 0
    }
    # Keep the entry and its backups: they are the only copy of the original values, and the
    # change is still in place, so the tweak stays applied (and keeps its apply slot).
    Write-AppLog ("Revert incomplete: {0} - {1} step(s) could not be undone. The saved original values are kept; fix the cause and revert again." -f $Tweak.Name, $batch.Errors) 'Error'
    return $batch.Errors
}

function Invoke-TweakRun {
    param($Tweak)
    Write-AppLog ("Running: {0}" -f $Tweak.Name) 'Step'
    $batch = Invoke-TweakOpBatch -Tweak $Tweak -Revert $false -Backups $null
    if ($batch.Errors -eq 0) { Write-AppLog ("Finished: {0}" -f $Tweak.Name) 'Ok' }
    return $batch.Errors
}

# ------------------------------------------------------------------ status ----

# One WMI query and one task query for the whole catalog, instead of one each per card.
function Get-StatusContext {
    $services = @{}
    try {
        foreach ($svc in (Get-CimInstance -ClassName Win32_Service -ErrorAction SilentlyContinue)) {
            $services[[string]$svc.Name] = [string]$svc.StartMode
        }
    }
    catch { }

    $tasks = @{}
    try {
        foreach ($task in (Get-ScheduledTask -ErrorAction SilentlyContinue)) {
            $tasks[([string]$task.TaskPath + [string]$task.TaskName)] = [string]$task.State
        }
    }
    catch { }

    return [pscustomobject]@{ Services = $services; Tasks = $tasks }
}

function Test-RegOpApplied {
    param($Op)
    $current = Read-RegEntry -Hive $Op.Hive -Path $Op.Path -Name $Op.Name
    if (-not $current.Exists) { return $false }
    $kind = [string]$current.Type
    if ($kind -eq 'DWord' -or $kind -eq 'QWord') {
        try { return ([int64]$current.Value -eq [int64]$Op.Value) } catch { return $false }
    }
    return ([string]$current.Value -eq [string]$Op.Value)
}

function Test-OpApplied {
    param($Op, $Context)
    switch ([string]$Op.Kind) {
        'reg' { return (Test-RegOpApplied $Op) }
        'service' {
            if ($Context) {
                $mode = $Context.Services[[string]$Op.Name]
                if (-not $mode) { return $null }
                return ([string]$mode -eq [string]$Op.Start)
            }
            $svc = Get-CimInstance -ClassName Win32_Service -Filter ("Name='{0}'" -f $Op.Name) -ErrorAction SilentlyContinue
            if (-not $svc) { return $null }
            return ([string]$svc.StartMode -eq [string]$Op.Start)
        }
        'task' {
            if ($Context) {
                $taskState = $Context.Tasks[([string]$Op.TaskPath + [string]$Op.TaskName)]
                if (-not $taskState) { return $null }
                return ([string]$taskState -eq 'Disabled')
            }
            $task = Get-ScheduledTask -TaskPath $Op.TaskPath -TaskName $Op.TaskName -ErrorAction SilentlyContinue
            if (-not $task) { return $null }
            return ([string]$task.State -eq 'Disabled')
        }
        'nic' {
            $checked = 0
            $match = 0
            foreach ($adapter in @(Get-NicAdapterKeys)) {
                foreach ($prop in @($Op.Props.Keys)) {
                    $checked++
                    $cur = Read-RegEntry -Hive 'HKLM' -Path $adapter.Path -Name $prop
                    if ($cur.Exists -and [string]$cur.Value -eq [string]$Op.Props[$prop]) { $match++ }
                }
            }
            if ($checked -eq 0) { return $null }
            return ($match -eq $checked)
        }
        default { return $null }
    }
}

function Get-TweakStatus {
    param($Tweak, $State, $Context)
    $results = @()
    foreach ($op in @($Tweak.Ops)) {
        $r = Test-OpApplied $op $Context
        if ($null -ne $r) { $results += [bool]$r }
    }
    if ($results.Count -gt 0) {
        if (-not ($results -contains $false)) { return 'applied' }
        if ($results -contains $true) { return 'partial' }
        return 'off'
    }
    if ($State.ContainsKey($Tweak.Id) -and $State[$Tweak.Id].Applied) { return 'applied' }
    return 'off'
}

# -------------------------------------------------------------- utilities ----

function New-HypRestorePoint {
    Write-AppLog 'Creating a System Restore point...' 'Step'
    try {
        Enable-ComputerRestore -Drive "$env:SystemDrive\" -ErrorAction SilentlyContinue
    }
    catch { }
    try {
        Checkpoint-Computer -Description 'HYP Tweaks' -RestorePointType 'MODIFY_SETTINGS' -ErrorAction Stop
        Write-AppLog 'Restore point created.' 'Ok'
        return $true
    }
    catch {
        Write-AppLog ("Restore point failed: {0}" -f $_.Exception.Message) 'Warn'
        Write-AppLog 'Windows skips restore points created within 24 hours of the last one; System Protection may also be off.' 'Warn'
        return $false
    }
}

