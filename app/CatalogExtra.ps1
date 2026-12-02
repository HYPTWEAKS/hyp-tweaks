# ============================================================================
#  HYP Tweaks - extended catalog
#  Genuine per-service and per-scheduled-task tweaks. Every candidate is checked
#  against the machine at load time, so the catalog only lists things that are
#  actually installed, and anything the curated catalog already covers is
#  skipped so the same setting never gets two cards.
# ============================================================================

# Optional services that are safe to switch off on a normal desktop. The value is
# the risk shown on the card; nothing in this list is required to boot or log in.
$script:ExtraServiceCandidates = @(
    @{ Name = 'DiagTrack';   Risk = 'Low' }     # telemetry
    @{ Name = 'dmwappushservice'; Risk = 'Low' } # telemetry
    @{ Name = 'WerSvc';      Risk = 'Low' }     # error reporting
    @{ Name = 'WdiServiceHost'; Risk = 'Low' }
    @{ Name = 'WdiSystemHost';  Risk = 'Low' }
    @{ Name = 'DiagnosticsHub.StandardCollector.Service'; Risk = 'Low' }
    @{ Name = 'DPS';         Risk = 'Low' }     # diagnostic policy
    @{ Name = 'WMPNetworkSvc'; Risk = 'Low' }   # media sharing
    @{ Name = 'WSearch';     Risk = 'Medium' }  # search index
    @{ Name = 'SysMain';     Risk = 'Medium' }  # prefetch / superfetch
    @{ Name = 'Spooler';     Risk = 'Medium' }  # printing
    @{ Name = 'Fax';         Risk = 'Low' }
    @{ Name = 'RemoteRegistry'; Risk = 'Low' }
    @{ Name = 'RemoteAccess';   Risk = 'Low' }
    @{ Name = 'SharedAccess';   Risk = 'Low' }  # internet connection sharing
    @{ Name = 'SSDPSRV';     Risk = 'Low' }
    @{ Name = 'upnphost';    Risk = 'Low' }
    @{ Name = 'fdPHost';     Risk = 'Low' }
    @{ Name = 'FDResPub';    Risk = 'Low' }
    @{ Name = 'HomeGroupListener'; Risk = 'Low' }
    @{ Name = 'HomeGroupProvider'; Risk = 'Low' }
    @{ Name = 'TrkWks';      Risk = 'Low' }     # distributed link tracking
    @{ Name = 'WPDBusEnum';  Risk = 'Low' }
    @{ Name = 'Browser';     Risk = 'Low' }     # legacy computer browser
    @{ Name = 'ALG';         Risk = 'Low' }
    @{ Name = 'AppMgmt';     Risk = 'Low' }
    @{ Name = 'wisvc';       Risk = 'Low' }     # Windows Insider
    @{ Name = 'WbioSrvc';    Risk = 'Medium' }  # biometrics
    @{ Name = 'WiaRpc';      Risk = 'Low' }     # scanner
    @{ Name = 'stisvc';      Risk = 'Low' }     # imaging
    @{ Name = 'PrintNotify'; Risk = 'Low' }
    @{ Name = 'PrintWorkflowUserSvc'; Risk = 'Low' }
    @{ Name = 'TabletInputService'; Risk = 'Medium' } # touch / pen
    @{ Name = 'TapiSrv';     Risk = 'Low' }
    @{ Name = 'SNMPTRAP';    Risk = 'Low' }
    @{ Name = 'XboxGipSvc';  Risk = 'Low' }
    @{ Name = 'XblAuthManager'; Risk = 'Low' }
    @{ Name = 'XblGameSave'; Risk = 'Low' }
    @{ Name = 'XboxNetApiSvc'; Risk = 'Low' }
    @{ Name = 'MapsBroker';  Risk = 'Low' }
    @{ Name = 'lfsvc';       Risk = 'Low' }     # location
    @{ Name = 'SensrSvc';    Risk = 'Low' }
    @{ Name = 'SensorService'; Risk = 'Low' }
    @{ Name = 'RetailDemo';  Risk = 'Low' }
    @{ Name = 'WpcMonSvc';   Risk = 'Low' }     # parental controls
    @{ Name = 'PhoneSvc';    Risk = 'Low' }
    @{ Name = 'MessagingService'; Risk = 'Low' }
    @{ Name = 'SEMgrSvc';    Risk = 'Low' }     # NFC / secure element
    @{ Name = 'WalletService'; Risk = 'Low' }
    @{ Name = 'OneSyncSvc';  Risk = 'Medium' }  # mail / calendar sync
    @{ Name = 'PimIndexMaintenanceSvc'; Risk = 'Low' }
    @{ Name = 'UnistoreSvc'; Risk = 'Low' }
    @{ Name = 'UserDataSvc'; Risk = 'Low' }
    @{ Name = 'ContactData'; Risk = 'Low' }
    @{ Name = 'TokenBroker'; Risk = 'Low' }
    @{ Name = 'CDPSvc';      Risk = 'Medium' }  # connected devices
    @{ Name = 'CDPUserSvc';  Risk = 'Low' }
    @{ Name = 'DoSvc';       Risk = 'Medium' }  # delivery optimization
    @{ Name = 'DusmSvc';     Risk = 'Low' }     # data usage
    @{ Name = 'WebClient';   Risk = 'Low' }
    @{ Name = 'lmhosts';     Risk = 'Low' }
    @{ Name = 'bthserv';     Risk = 'Medium' }  # Bluetooth
)

# Consumer, telemetry and legacy-maintenance tasks that can be switched off
# without breaking Windows Update or servicing.
$script:ExtraTaskCandidates = @(
    @{ Cat = 'Privacy';     Path = '\Microsoft\Windows\Application Experience\'; Name = 'ProgramDataUpdater' }
    @{ Cat = 'Privacy';     Path = '\Microsoft\Windows\Application Experience\'; Name = 'StartupAppTask' }
    @{ Cat = 'Privacy';     Path = '\Microsoft\Windows\Application Experience\'; Name = 'PcaPatchDbTask' }
    @{ Cat = 'Privacy';     Path = '\Microsoft\Windows\Application Experience\'; Name = 'MareBackup' }
    @{ Cat = 'Privacy';     Path = '\Microsoft\Windows\Autochk\'; Name = 'Proxy' }
    @{ Cat = 'Privacy';     Path = '\Microsoft\Windows\Customer Experience Improvement Program\'; Name = 'Consolidator' }
    @{ Cat = 'Privacy';     Path = '\Microsoft\Windows\Customer Experience Improvement Program\'; Name = 'UsbCeip' }
    @{ Cat = 'Privacy';     Path = '\Microsoft\Windows\Feedback\Siuf\'; Name = 'DmClient' }
    @{ Cat = 'Privacy';     Path = '\Microsoft\Windows\Feedback\Siuf\'; Name = 'DmClientOnScenarioDownload' }
    @{ Cat = 'Privacy';     Path = '\Microsoft\Windows\Windows Error Reporting\'; Name = 'QueueReporting' }
    @{ Cat = 'Privacy';     Path = '\Microsoft\Windows\PI\'; Name = 'Sqm-Tasks' }
    @{ Cat = 'Privacy';     Path = '\Microsoft\Windows\DiskDiagnostic\'; Name = 'Microsoft-Windows-DiskDiagnosticDataCollector' }
    @{ Cat = 'Privacy';     Path = '\Microsoft\Windows\Maps\'; Name = 'MapsToastTask' }
    @{ Cat = 'Privacy';     Path = '\Microsoft\Windows\Maps\'; Name = 'MapsUpdateTask' }
    @{ Cat = 'Privacy';     Path = '\Microsoft\Windows\Location\'; Name = 'Notifications' }
    @{ Cat = 'Privacy';     Path = '\Microsoft\Windows\CloudExperienceHost\'; Name = 'CreateObjectTask' }
    @{ Cat = 'Privacy';     Path = '\Microsoft\Windows\Speech\'; Name = 'SpeechModelDownloadTask' }
    @{ Cat = 'Privacy';     Path = '\Microsoft\Windows\SettingSync\'; Name = 'BackgroundUploadTask' }
    @{ Cat = 'Gaming';      Path = '\Microsoft\Windows\XblGameSave\'; Name = 'XblGameSaveTask' }
    @{ Cat = 'Maintenance'; Path = '\Microsoft\Windows\Maintenance\'; Name = 'WinSAT' }
    @{ Cat = 'Maintenance'; Path = '\Microsoft\Windows\ApplicationData\'; Name = 'DsSvcCleanup' }
    @{ Cat = 'Maintenance'; Path = '\Microsoft\Windows\Sysmain\'; Name = 'HybridDriveCachePrepopulate' }
    @{ Cat = 'Maintenance'; Path = '\Microsoft\Windows\Chkdsk\'; Name = 'ProactiveScan' }
)

$script:ExtraTweaks = New-Object System.Collections.Generic.List[object]

# One snapshot each, then a lookup, so 60 candidates do not cost 60 queries.
$serviceInfo = @{}
foreach ($svc in (Get-Service -ErrorAction SilentlyContinue)) {
    $serviceInfo[[string]$svc.Name] = $svc
}
$taskInfo = @{}
foreach ($task in (Get-ScheduledTask -ErrorAction SilentlyContinue)) {
    $taskInfo[([string]$task.TaskPath + [string]$task.TaskName)] = $task
}

# Skip settings the curated catalog already exposes.
$coveredServices = @{}
$coveredTasks = @{}
foreach ($tweak in $script:Tweaks) {
    foreach ($op in @($tweak.Ops)) {
        if ($op.Kind -eq 'service') { $coveredServices[[string]$op.Name] = $true }
        if ($op.Kind -eq 'task') { $coveredTasks[([string]$op.TaskPath + [string]$op.TaskName)] = $true }
    }
}

foreach ($def in $script:ExtraServiceCandidates) {
    if ($coveredServices.ContainsKey($def.Name)) { continue }
    $svc = $serviceInfo[$def.Name]
    if (-not $svc) { continue }
    $coveredServices[[string]$def.Name] = $true
    $display = [string]$svc.DisplayName
    if (-not $display) { $display = $def.Name }
    $id = 'svc-' + ($def.Name -replace '[^A-Za-z0-9_.-]', '-')
    $script:ExtraTweaks.Add((Tweak $id ("Disable {0}" -f $display) 'Services' `
        ("Stops the {0} service and sets its startup to Disabled. Reverting restores the start mode it had before." -f $display) `
        -Ops @( Svc $def.Name ) -Risk $def.Risk))
}

foreach ($def in $script:ExtraTaskCandidates) {
    $key = [string]$def.Path + [string]$def.Name
    if ($coveredTasks.ContainsKey($key)) { continue }
    if (-not $taskInfo.ContainsKey($key)) { continue }
    $coveredTasks[$key] = $true
    $id = 'tsk-' + ($key -replace '[^A-Za-z0-9_.-]', '-')
    $script:ExtraTweaks.Add((Tweak $id ("Disable {0}" -f $def.Name) $def.Cat `
        ("Disables the scheduled task {0} in {1}. Reverting re-enables it." -f $def.Name, $def.Path) `
        -Ops @( Tsk $def.Path $def.Name ) -Risk 'Low'))
}

# ---------------------------------------------------------------------------
#  Everything else that is installed
#  The curated lists above pick the safe, interesting entries; below, every
#  remaining service and Microsoft scheduled task gets a card of its own. They
#  are all reversible (the original start mode / task state is backed up), but
#  they are marked Medium so the "hide risky" filter can put them away.
# ---------------------------------------------------------------------------

# Services Windows itself needs to boot, log in, run audio or stay protected.
$script:KeepServices = @(
    'RpcSs', 'DcomLaunch', 'RpcEptMapper', 'LSM', 'SamSs', 'Power', 'PlugPlay', 'ProfSvc',
    'Schedule', 'SENS', 'gpsvc', 'Winmgmt', 'EventLog', 'EventSystem', 'BrokerInfrastructure',
    'SystemEventsBroker', 'CoreMessaging', 'StateRepository', 'UserManager', 'Themes',
    'Audiosrv', 'AudioEndpointBuilder', 'BFE', 'mpssvc', 'Dhcp', 'Dnscache', 'nsi', 'NlaSvc',
    'netprofm', 'LanmanWorkstation', 'LanmanServer', 'CryptSvc', 'TrustedInstaller', 'W32Time',
    'Wcmsvc', 'Winlogon', 'Appinfo', 'AppXSvc', 'ClipSVC', 'camsvc', 'DsmSvc', 'DeviceInstall',
    'DeviceAssociationService', 'DispBrokerDesktopSvc', 'ShellHWDetection', 'Spooler',
    'TextInputManagementService', 'CDPSvc', 'StorSvc', 'WpnService', 'WpnUserService',
    'SecurityHealthService', 'WinDefend', 'Sense', 'TermService', 'UmRdpService', 'SessionEnv',
    'iphlpsvc', 'vmcompute', 'HvHost', 'smphost', 'FontCache', 'StorSvc', 'seclogon',
    'SecurityHealthService', 'NcbService', 'NcaSvc', 'WlanSvc', 'WwanSvc', 'WerSvc'
)
$keepLookup = @{}
foreach ($name in $script:KeepServices) { $keepLookup[[string]$name] = $true }

foreach ($svc in @($serviceInfo.Values)) {
    $name = [string]$svc.Name
    if (-not $name) { continue }
    if ($coveredServices.ContainsKey($name) -or $keepLookup.ContainsKey($name)) { continue }
    # Per-user service instances (name_5f5c3) cannot be disabled per instance.
    if ($name -match '_[0-9a-f]{5}$') { continue }
    if (@('Automatic', 'Manual', 'AutomaticDelayedStart') -notcontains [string]$svc.StartType) { continue }
    $display = [string]$svc.DisplayName
    if (-not $display) { $display = $name }
    $coveredServices[$name] = $true
    $id = 'svc-' + ($name -replace '[^A-Za-z0-9_.-]', '-')
    $script:ExtraTweaks.Add((Tweak $id ("Disable {0}" -f $display) 'Services' `
        ("Stops the {0} service ({1}) and sets it to Disabled. Reverting restores the start mode it had before." -f $display, $name) `
        -Ops @( Svc $name ) -Risk 'Medium' `
        -Note 'Advanced: only switch this off if you know what depends on it.'))
}

# Scheduled tasks that Windows servicing and update delivery rely on.
$script:KeepTaskPaths = @(
    '\Microsoft\Windows\UpdateOrchestrator\',
    '\Microsoft\Windows\WindowsUpdate\',
    '\Microsoft\Windows\Servicing\',
    '\Microsoft\Windows\InstallService\',
    '\Microsoft\Windows\TaskScheduler\',
    '\Microsoft\Windows\DiskFootprint\',
    '\Microsoft\Windows\Defrag\',
    '\Microsoft\Windows\Chkdsk\',
    '\Microsoft\Windows\WDI\',
    '\Microsoft\Windows\Maintenance\'
)

foreach ($task in @($taskInfo.Values)) {
    $path = [string]$task.TaskPath
    $name = [string]$task.TaskName
    if (-not $path -or -not $name) { continue }
    if (-not $path.StartsWith('\Microsoft\Windows\', 'OrdinalIgnoreCase')) { continue }
    $skip = $false
    foreach ($keep in $script:KeepTaskPaths) {
        if ($path.StartsWith($keep, 'OrdinalIgnoreCase')) { $skip = $true; break }
    }
    if ($skip) { continue }
    $key = $path + $name
    if ($coveredTasks.ContainsKey($key)) { continue }
    $coveredTasks[$key] = $true
    $id = 'tsk-' + ($key -replace '[^A-Za-z0-9_.-]', '-')
    $script:ExtraTweaks.Add((Tweak $id ("Disable task {0}" -f $name) 'Maintenance' `
        ("Disables the scheduled task {0} in {1}. Reverting re-enables it." -f $name, $path) `
        -Ops @( Tsk $path $name ) -Risk 'Low'))
}

$script:Tweaks = @($script:Tweaks) + @($script:ExtraTweaks.ToArray())
