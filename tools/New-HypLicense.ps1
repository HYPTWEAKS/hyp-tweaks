# ============================================================================
#  HYP Tweaks - Pro licence minting tool (vendor side only)
#
#  This folder is NOT part of what you hand to customers: the app only carries
#  the matching public key.
#
#  The signing key lives OUTSIDE the HYP Tweaks folder, by default at
#  %USERPROFILE%\hyp-tweaks-vendor\hyp-license-private.xml, so a copy of the
#  app folder can never contain it. This tool refuses to use a key that sits
#  inside the app folder.
#
#  Examples
#    .\New-HypLicense.ps1 -Machine 8d1c... -Expires 2027-12-31 -Out C:\out\license.key
#    .\New-HypLicense.ps1 -Machine any            # one licence for every machine
#    .\New-HypLicense.ps1 -ShowMachine            # machine id to ask a customer for
# ============================================================================
param(
    [string]$Machine = 'any',
    [string]$Expires = 'never',
    [string]$KeyFile,
    [string]$Out,
    [switch]$ShowMachine
)

$ErrorActionPreference = 'Stop'

# The folder that gets handed out: the parent of this tools\ folder.
$script:AppRoot = [System.IO.Path]::GetFullPath((Split-Path -Parent $PSScriptRoot))
$script:VendorDir = Join-Path $env:USERPROFILE 'hyp-tweaks-vendor'

if (-not $KeyFile) { $KeyFile = Join-Path $script:VendorDir 'hyp-license-private.xml' }
if (-not $Out) { $Out = Join-Path $script:VendorDir 'license.key' }

function Get-FullPath([string]$Path) {
    $full = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Path)
    return [System.IO.Path]::GetFullPath($full)
}

function Test-InsideAppFolder([string]$Path) {
    $full = Get-FullPath $Path
    $root = $script:AppRoot.TrimEnd('\')
    return ($full.Equals($root, [StringComparison]::OrdinalIgnoreCase) -or
            $full.StartsWith($root + '\', [StringComparison]::OrdinalIgnoreCase))
}

function Get-ThisMachineId {
    try {
        $key = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey('SOFTWARE\Microsoft\Cryptography')
        if ($key) { try { return ([string]$key.GetValue('MachineGuid')).Trim() } finally { $key.Close() } }
    }
    catch { }
    return [string]$env:COMPUTERNAME
}

if ($ShowMachine) {
    Write-Host (Get-ThisMachineId)
    return
}

# Refuse before anything is created or signed: a key inside the app folder ends
# up in every copy that is handed out.
if (Test-InsideAppFolder $KeyFile) {
    $resolved = Get-FullPath $KeyFile
    throw ("Refusing to use a signing key inside the app folder.`n" +
           "  key  : $resolved`n" +
           "  app  : $script:AppRoot`n" +
           "That folder is what customers receive, so the key would ship with it.`n" +
           "Move it out of the app folder, or pass -KeyFile with a path elsewhere.`n" +
           "Default location: (Join-Path `$env:USERPROFILE 'hyp-tweaks-vendor\hyp-license-private.xml')")
}

if (-not (Test-Path -LiteralPath $KeyFile)) {
    [void][System.IO.Directory]::CreateDirectory((Split-Path -Parent (Get-FullPath $KeyFile)))
    $new = New-Object System.Security.Cryptography.RSACryptoServiceProvider 2048
    $new.PersistKeyInCsp = $false
    try {
        [System.IO.File]::WriteAllText($KeyFile, $new.ToXmlString($true), (New-Object System.Text.UTF8Encoding($false)))
    }
    finally { $new.Clear() }
    Write-Host "Created a new signing key: $KeyFile"
    Write-Host 'Keep it private, and paste its public half into $script:LicensePublicKey in app\Lib.ps1.'
}

if ($Expires -ne 'never') {
    $parsed = [datetime]::MinValue
    if (-not [datetime]::TryParse($Expires, [ref]$parsed)) {
        throw "expiry must look like 2027-12-31, or be 'never'"
    }
    $Expires = $parsed.ToString('yyyy-MM-dd')
}

$payload = 'HYP-TWEAKS|pro|{0}|{1}' -f $Machine, $Expires
$data = [System.Text.Encoding]::UTF8.GetBytes($payload)

$rsa = New-Object System.Security.Cryptography.RSACryptoServiceProvider
try {
    $rsa.PersistKeyInCsp = $false
    $rsa.FromXmlString([System.IO.File]::ReadAllText($KeyFile))
    if ($rsa.PublicOnly) { throw 'the key file holds only a public key - a licence cannot be signed with it' }
    $signature = $rsa.SignData($data, 'SHA256')
    # Prove the file verifies with the public half before handing it out.
    $public = $rsa.ToXmlString($false)
    $check = New-Object System.Security.Cryptography.RSACryptoServiceProvider
    try {
        $check.PersistKeyInCsp = $false
        $check.FromXmlString($public)
        if (-not $check.VerifyData($data, 'SHA256', $signature)) { throw 'the new licence does not verify' }
    }
    finally { $check.Clear() }

    $json = [ordered]@{ Payload = $payload; Signature = [Convert]::ToBase64String($signature) } | ConvertTo-Json -Compress
    [void][System.IO.Directory]::CreateDirectory((Split-Path -Parent (Get-FullPath $Out)))
    [System.IO.File]::WriteAllText($Out, $json, (New-Object System.Text.UTF8Encoding($false)))
    Write-Host "Licence written: $Out"
    Write-Host "Payload: $payload"
}
finally { $rsa.Clear() }
