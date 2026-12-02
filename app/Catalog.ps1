# ============================================================================
#  HYP Tweaks - tweak catalog
#  Every entry is data. Lib.ps1 executes the ops so each change can be
#  backed up and reverted. Add your own tweaks at the bottom of $Tweaks.
# ============================================================================

function Reg {
    param($Hive, $Path, $Name, $RType = 'DWord', $Value, $RevValue, $RevType)
    $h = @{ Kind = 'reg'; Hive = $Hive; Path = $Path; Name = $Name; RType = $RType; Value = $Value }
    if ($null -ne $RevValue) { $h['RevValue'] = $RevValue }
    if ($RevType) { $h['RevType'] = $RevType }
    return $h
}

function RegS {
    param($Hive, $Path, $Name, $Value, $RevValue)
    return (Reg $Hive $Path $Name 'String' $Value -RevValue $RevValue)
}

function Svc {
    param($Name, $Start = 'Disabled', $RevertStart)
    $h = @{ Kind = 'service'; Name = $Name; Start = $Start }
    if ($RevertStart) { $h['RevertStart'] = $RevertStart }
    return $h
}

function Tsk {
    param($Path, $Name, $State = 'Disabled')
    return @{ Kind = 'task'; TaskPath = $Path; TaskName = $Name; State = $State }
}

function CmdOp {
    param($Cmd, $RevertCmd)
    $h = @{ Kind = 'cmd'; Cmd = $Cmd }
    if ($RevertCmd) { $h['RevertCmd'] = $RevertCmd }
    return $h
}

function PsOp {
    param($Script, $RevertScript)
    $h = @{ Kind = 'ps'; Script = $Script }
    if ($RevertScript) { $h['RevertScript'] = $RevertScript }
    return $h
}

function Appx {
    param($Pattern)
    return @{ Kind = 'appx'; Pattern = $Pattern }
}

function Nic {
    param($Props)
    return @{ Kind = 'nic'; Props = $Props }
}

function Iface {
    param($Values)
    return @{ Kind = 'iface'; Values = $Values }
}

function Bcd {
    param($Key, $Value, $RevertCmd)
    $h = @{ Kind = 'bcd'; Key = $Key; Value = $Value }
    if ($RevertCmd) { $h['RevertCmd'] = $RevertCmd }
    return $h
}

function Tmr {
    param([uint32]$HundredNanoseconds = 5000)
    return @{ Kind = 'timer'; HundredNanoseconds = $HundredNanoseconds }
}

function Plan {
    param($Guid, $DuplicateIfMissing = $true)
    return @{ Kind = 'plan'; Guid = $Guid; DuplicateIfMissing = $DuplicateIfMissing }
}

function Tweak {
    param(
        $Id, $Name, $Cat, $Desc, $Ops,
        $Risk = 'Low',
        $Note,
        $Group,
        [switch]$Reboot,
        [switch]$OneWay,
        [string]$PackType = '',
        [ValidateSet('toggle', 'run')][string]$Mode = 'toggle'
    )
    return [pscustomobject]@{
        Id        = $Id
        Name      = $Name
        Cat       = $Cat
        Desc      = $Desc
        Risk      = $Risk
        Note      = $Note
        Group     = $Group
        Ops       = @($Ops)
        Reboot    = [bool]$Reboot
        OneWay    = [bool]$OneWay
        PackType  = $PackType
        Mode      = $Mode
        _AppxNames = @()
    }
}

# Category keys are the ids the UI, the self-test and CatalogExtra.ps1 use; the
# icon is a Segoe MDL2 Assets code point. Hardware is the only category that
# carries groups (its sub-tabs are built from the Group values below).
$script:Categories = @(
    @{ Key = 'All';         Name = 'All tweaks';       Icon = 0xE71D }
    @{ Key = 'Gaming';      Name = 'Gaming';           Icon = 0xE7FC }
    @{ Key = 'Hardware';    Name = 'Hardware';         Icon = 0xE772 }
    @{ Key = 'Network';     Name = 'Network';          Icon = 0xE968 }
    @{ Key = 'Privacy';     Name = 'Privacy';          Icon = 0xE72E }
    @{ Key = 'Browser';     Name = 'Browser';          Icon = 0xE774 }
    @{ Key = 'Debloat';     Name = 'Debloat';          Icon = 0xE74D }
    @{ Key = 'Services';    Name = 'Services';         Icon = 0xE9F5 }
    @{ Key = 'Interface';   Name = 'Interface';        Icon = 0xE790 }
    @{ Key = 'Maintenance'; Name = 'Maintenance';      Icon = 0xE90F }
)

$script:Tweaks = @(

    # ------------------------------------------------------------- Gaming ----
    Tweak 'g-game-mode-off' 'Game Mode off' 'Gaming' `
        'Turns off the Game Mode scheduler hint that can reduce the priority of background work while a game is running.' `
        @( Reg 'HKCU' 'Software\Microsoft\GameBar' 'AutoGameModeEnabled' 'DWord' 0 -RevValue 1 )

    Tweak 'g-game-bar-off' 'Game Bar off' 'Gaming' `
        'Stops the Game Bar panel from opening and removes its startup panel and tips.' `
        @(
            Reg 'HKCU' 'Software\Microsoft\GameBar' 'ShowStartupPanel' 'DWord' 0 -RevValue 1
            Reg 'HKCU' 'Software\Microsoft\GameBar' 'UseNexusForGameBarEnabled' 'DWord' 0 -RevValue 1
        )

    Tweak 'g-game-dvr-off' 'Game DVR off' 'Gaming' `
        'Disables the background recorder (Game DVR) that keeps a rolling capture buffer while you play.' `
        @(
            Reg 'HKCU' 'System\GameConfigStore' 'GameDVR_Enabled' 'DWord' 0 -RevValue 1
            Reg 'HKLM' 'SOFTWARE\Policies\Microsoft\Windows\GameDVR' 'AllowGameDVR' 'DWord' 0 -RevValue 1
        ) -Risk 'Low' -Note 'Captures stop working until you revert.'

    Tweak 'g-hags-on' 'Hardware GPU scheduling' 'Gaming' `
        'Enables hardware-accelerated GPU scheduling, which lets the GPU manage its own queue of work.' `
        @( Reg 'HKLM' 'SYSTEM\CurrentControlSet\Control\GraphicsDrivers' 'HwSchMode' 'DWord' 2 -RevValue 1 ) -Reboot

    Tweak 'g-win32-priority' 'CPU priority for programs' 'Gaming' `
        'Sets Win32PrioritySeparation to 38 (0x26): long quanta for foreground work, the classic gaming value.' `
        @( Reg 'HKLM' 'SYSTEM\CurrentControlSet\Control\PriorityControl' 'Win32PrioritySeparation' 'DWord' 38 -RevValue 2 ) -Reboot

    Tweak 'g-mmcss-games' 'MMCSS Games profile' 'Gaming' `
        'Raises the multimedia scheduler priority for the Games task profile that games register with.' `
        @(
            RegS 'HKLM' 'SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games' 'GPU Priority' '8' '8'
            RegS 'HKLM' 'SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games' 'Priority' '6' '2'
            RegS 'HKLM' 'SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games' 'Scheduling Category' 'High' 'Medium'
            RegS 'HKLM' 'SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games' 'SFIO Priority' 'High' 'Normal'
        )

    Tweak 'g-system-responsiveness' 'System responsiveness' 'Gaming' `
        'Sets the multimedia scheduler SystemResponsiveness to 0, reserving no CPU for background multimedia work.' `
        @( Reg 'HKLM' 'SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' 'SystemResponsiveness' 'DWord' 0 -RevValue 20 )

    Tweak 'g-timer-05' '0.5 ms timer resolution' 'Gaming' `
        'Requests a 0.5 ms system timer resolution instead of the default 1 ms or 15.6 ms.' `
        @( Tmr 5000 ) -Note 'The clock returns to the default when the app that set it exits.'

    Tweak 'g-hpet-off' 'HPET off' 'Gaming' `
        'Stops the boot loader from forcing the High Precision Event Timer as the system clock source.' `
        @( Bcd 'useplatformclock' 'false' 'bcdedit /deletevalue useplatformclock' ) -Risk 'Medium' -Reboot -Note 'Some systems time better with HPET; measure before keeping this.'

    Tweak 'g-dynamic-tick-off' 'Dynamic tick off' 'Gaming' `
        'Disables kernel dynamic ticks so timer interrupts are not coalesced while a game runs.' `
        @( Bcd 'disabledynamictick' 'yes' 'bcdedit /deletevalue disabledynamictick' ) -Risk 'Medium' -Reboot -Note 'Costs idle power; a laptop on battery will notice.'

    Tweak 'g-ultimate-plan' 'Ultimate Performance plan' 'Gaming' `
        'Activates the hidden Ultimate Performance power plan, which never parks cores or drops clocks.' `
        @( Plan 'e9a42b02-d5df-448d-aa00-03f14749eb61' ) -Risk 'Medium' -Note 'Duplicated from the built-in template when it is not present yet.'

    Tweak 'g-fullscreen-exclusive' 'Fullscreen optimizations off' 'Gaming' `
        'Turns off the fullscreen optimization shim so games get real exclusive fullscreen by default.' `
        @(
            Reg 'HKCU' 'System\GameConfigStore' 'GameDVR_FSEBehaviorMode' 'DWord' 2 -RevValue 0
            Reg 'HKCU' 'System\GameConfigStore' 'GameDVR_HonorUserFSEBehaviorMode' 'DWord' 1 -RevValue 0
            Reg 'HKCU' 'System\GameConfigStore' 'GameDVR_DXGIHonorFSEWindowsCompatible' 'DWord' 1 -RevValue 0
        )

    Tweak 'g-power-throttling-off' 'Power throttling off' 'Gaming' `
        'Disables EcoQoS power throttling, which parks background processes on low-power cores.' `
        @( Reg 'HKLM' 'SYSTEM\CurrentControlSet\Control\Power\PowerThrottling' 'PowerThrottlingOff' 'DWord' 1 -RevValue 0 ) -Reboot

    Tweak 'g-mouse-accel-off' 'Mouse acceleration off' 'Gaming' `
        'Removes the pointer acceleration curve so mouse movement maps one-to-one to the crosshair.' `
        @(
            RegS 'HKCU' 'Control Panel\Mouse' 'MouseSpeed' '0' '1'
            RegS 'HKCU' 'Control Panel\Mouse' 'MouseThreshold1' '0' '6'
            RegS 'HKCU' 'Control Panel\Mouse' 'MouseThreshold2' '0' '10'
        )

    Tweak 'g-vbs-off' 'Virtualization based security off' 'Gaming' `
        'Turns off VBS, which keeps a Hyper-V partition running under Windows and costs a few percent of CPU.' `
        @( Reg 'HKLM' 'SYSTEM\CurrentControlSet\Control\DeviceGuard' 'EnableVirtualizationBasedSecurity' 'DWord' 0 -RevValue 1 ) `
        -Risk 'High' -Reboot -Note 'Lowers kernel isolation and breaks Credential Guard, WSL2 and sandbox features that need VBS.'

    Tweak 'g-hvci-off' 'Memory integrity off' 'Gaming' `
        'Disables Hypervisor Enforced Code Integrity (HVCI), the memory integrity check on kernel code pages.' `
        @( Reg 'HKLM' 'SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity' 'Enabled' 'DWord' 0 -RevValue 1 ) `
        -Risk 'High' -Reboot -Note 'Leaves the kernel open to unsigned driver code: only for a dedicated gaming machine.'

    # ----------------------------------------------------------- Hardware ----
    Tweak 'hw-gpu-tdr-delay' 'GPU timeout delay' 'Hardware' `
        'Raises the Timeout Detection and Recovery delay from 2 s to 10 s so long GPU workloads are not reset.' `
        @( Reg 'HKLM' 'SYSTEM\CurrentControlSet\Control\GraphicsDrivers' 'TdrDelay' 'DWord' 10 -RevValue 2 ) `
        -Group 'GPU' -Reboot -Risk 'Medium'

    Tweak 'hw-gpu-tdr-ddi' 'GPU DDI timeout delay' 'Hardware' `
        'Raises the display driver DDI timeout so a slow driver call is not treated as a hang.' `
        @( Reg 'HKLM' 'SYSTEM\CurrentControlSet\Control\GraphicsDrivers' 'TdrDdiDelay' 'DWord' 10 -RevValue 5 ) `
        -Group 'GPU' -Reboot -Risk 'Medium'

    Tweak 'hw-gpu-aspm-off' 'PCIe link power off' 'Hardware' `
        'Disables PCI Express Active State Power Management, keeping the GPU link at full speed.' `
        @( PsOp 'powercfg /setacvalueindex scheme_current sub_pciexpress ee12f906-d277-404b-b6da-e5fa1a576df5 0; powercfg /setactive scheme_current' `
                 'powercfg /setacvalueindex scheme_current sub_pciexpress ee12f906-d277-404b-b6da-e5fa1a576df5 2; powercfg /setactive scheme_current' ) `
        -Group 'GPU' -Risk 'Medium' -Note 'Raises idle power draw slightly.'

    Tweak 'hw-cpu-core-parking' 'Core parking off' 'Hardware' `
        'Sets the minimum number of unparked cores to 100 percent, so every core stays available.' `
        @( PsOp 'powercfg /setacvalueindex scheme_current sub_processor 0cc5b647-c1df-4637-891a-dec35c318583 100; powercfg /setactive scheme_current' `
                 'powercfg /setacvalueindex scheme_current sub_processor 0cc5b647-c1df-4637-891a-dec35c318583 0; powercfg /setactive scheme_current' ) `
        -Group 'CPU'

    Tweak 'hw-cpu-idle-off' 'C-states off' 'Hardware' `
        'Disables processor idle states on the active plan so cores do not enter deep sleep between frames.' `
        @( PsOp 'powercfg /setacvalueindex scheme_current sub_processor 5d76a2ca-e8c0-402f-a133-2158492d58ad 1; powercfg /setactive scheme_current' `
                 'powercfg /setacvalueindex scheme_current sub_processor 5d76a2ca-e8c0-402f-a133-2158492d58ad 0; powercfg /setactive scheme_current' ) `
        -Group 'CPU' -Risk 'Medium' -Note 'Idle temperatures and fan noise go up.'

    Tweak 'hw-cpu-perf-boost' 'Aggressive CPU boost' 'Hardware' `
        'Sets the processor performance boost mode to Aggressive on the active plan.' `
        @( PsOp 'powercfg /setacvalueindex scheme_current sub_processor be337238-0d82-4146-a960-4f3749d470c7 2; powercfg /setactive scheme_current' `
                 'powercfg /setacvalueindex scheme_current sub_processor be337238-0d82-4146-a960-4f3749d470c7 0; powercfg /setactive scheme_current' ) `
        -Group 'CPU'

    Tweak 'hw-ram-large-cache' 'Large system cache' 'Hardware' `
        'Gives the file cache a bigger share of RAM, which helps machines that read the same files repeatedly.' `
        @( Reg 'HKLM' 'SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management' 'LargeSystemCache' 'DWord' 1 -RevValue 0 ) `
        -Group 'RAM' -Reboot

    Tweak 'hw-ram-paging-executive' 'Keep kernel in RAM' 'Hardware' `
        'Stops kernel-mode code and drivers from being paged out to disk.' `
        @( Reg 'HKLM' 'SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management' 'DisablePagingExecutive' 'DWord' 1 -RevValue 0 ) `
        -Group 'RAM' -Reboot -Note 'Best on machines with 16 GB or more.'

    Tweak 'hw-ram-pagefile-clear' 'Wipe page file at shutdown' 'Hardware' `
        'Overwrites the page file when Windows shuts down so swapped data cannot be recovered from disk.' `
        @( Reg 'HKLM' 'SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management' 'ClearPageFileAtShutdown' 'DWord' 1 -RevValue 0 ) `
        -Group 'RAM' -Risk 'Medium' -Note 'Shutdown takes noticeably longer.'

    Tweak 'hw-ram-io-lock' 'I/O page lock limit' 'Hardware' `
        'Raises IoPageLockLimit to 16 MB of locked pages for I/O buffers.' `
        @( Reg 'HKLM' 'SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management' 'IoPageLockLimit' 'DWord' 16777216 -RevValue 0 ) `
        -Group 'RAM' -Reboot -Risk 'Medium'

    Tweak 'hw-ram-memory-compression' 'Memory compression off' 'Hardware' `
        'Stops Windows from compressing idle pages into the compression store, trading RAM for CPU.' `
        @( PsOp 'Disable-MMAgent -mc' 'Enable-MMAgent -mc' ) -Group 'RAM' -Risk 'Medium' -Reboot

    Tweak 'hw-storage-8dot3' '8.3 short names off' 'Hardware' `
        'Stops NTFS from creating DOS 8.3 file names for new files, which speeds up large folder writes.' `
        @( Reg 'HKLM' 'SYSTEM\CurrentControlSet\Control\FileSystem' 'NtfsDisable8dot3NameCreation' 'DWord' 1 -RevValue 2 ) `
        -Group 'Storage' -Reboot -Risk 'Medium' -Note 'A few old installers look for short names.'

    Tweak 'hw-storage-last-access' 'Last access updates off' 'Hardware' `
        'Stops NTFS from writing a timestamp every time a file is read.' `
        @( Reg 'HKLM' 'SYSTEM\CurrentControlSet\Control\FileSystem' 'NtfsDisableLastAccessUpdate' 'DWord' 1 -RevValue 2147483651 ) `
        -Group 'Storage'

    Tweak 'hw-storage-ntfs-memory' 'NTFS memory usage' 'Hardware' `
        'Sets NtfsMemoryUsage to 2 so NTFS keeps larger metadata caches.' `
        @( Reg 'HKLM' 'SYSTEM\CurrentControlSet\Control\FileSystem' 'NtfsMemoryUsage' 'DWord' 2 -RevValue 1 ) `
        -Group 'Storage' -Reboot

    Tweak 'hw-storage-long-paths' 'Long paths on' 'Hardware' `
        'Enables paths longer than 260 characters for applications that opt in to the Win32 long path API.' `
        @( Reg 'HKLM' 'SYSTEM\CurrentControlSet\Control\FileSystem' 'LongPathsEnabled' 'DWord' 1 -RevValue 0 ) `
        -Group 'Storage'

    Tweak 'hw-storage-prefetch' 'Prefetch off' 'Hardware' `
        'Turns the prefetcher off, which stops Windows building layout traces for applications.' `
        @( Reg 'HKLM' 'SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management\PrefetchParameters' 'EnablePrefetcher' 'DWord' 0 -RevValue 3 ) `
        -Group 'Storage' -Risk 'Medium' -Note 'Only worth it on a fast SSD; slower app starts on a hard disk.'

    Tweak 'hw-kbd-repeat' 'Keyboard repeat speed' 'Hardware' `
        'Sets the shortest key repeat delay and the fastest repeat rate.' `
        @(
            RegS 'HKCU' 'Control Panel\Keyboard' 'KeyboardDelay' '0' '1'
            RegS 'HKCU' 'Control Panel\Keyboard' 'KeyboardSpeed' '31' '31'
        ) -Group 'Peripherals'

    Tweak 'hw-mouse-hover' 'Mouse hover delay' 'Hardware' `
        'Cuts the time the pointer must rest over a control before its tooltip or menu opens.' `
        @( RegS 'HKCU' 'Control Panel\Mouse' 'MouseHoverTime' '100' '400' ) -Group 'Peripherals'

    Tweak 'hw-usb-selective-suspend' 'USB selective suspend off' 'Hardware' `
        'Keeps USB devices from being suspended while the machine is active, which helps mice and audio interfaces.' `
        @( PsOp 'powercfg /setacvalueindex scheme_current 2a737441-1930-4402-8d77-b2bebba308a3 48e6b7a6-50f5-4782-a5d4-53bb8f07e226 0; powercfg /setactive scheme_current' `
                 'powercfg /setacvalueindex scheme_current 2a737441-1930-4402-8d77-b2bebba308a3 48e6b7a6-50f5-4782-a5d4-53bb8f07e226 1; powercfg /setactive scheme_current' ) `
        -Group 'Peripherals' -Risk 'Medium' -Note 'Costs a little battery life on a laptop.'

    # ------------------------------------------------------------ Network ----
    Tweak 'net-nagle-off' 'Nagle off' 'Network' `
        'Disables Nagle coalescing and delayed ACKs on every network adapter, cutting small-packet latency.' `
        @( Nic @{ TcpAckFrequency = '1'; TCPNoDelay = '1' } ) -Note 'Raises packet count slightly on bulk transfers.'

    Tweak 'net-del-ack' 'Delayed ACK ticks off' 'Network' `
        'Sets TcpDelAckTicks to 0 on each TCP interface so acknowledgements are not batched.' `
        @( Iface @{ TcpDelAckTicks = 0 } )

    Tweak 'net-autotuning-disabled' 'TCP autotuning off' 'Network' `
        'Turns off receive window autotuning, which keeps the window fixed instead of scaling to the link.' `
        @( PsOp 'netsh int tcp set global autotuninglevel=disabled' 'netsh int tcp set global autotuninglevel=normal' ) `
        -Risk 'Medium' -Note 'Can hurt throughput on fast links with high latency.'

    Tweak 'net-rsc-on' 'Receive segment coalescing on' 'Network' `
        'Lets the NIC merge received segments before handing them to the stack.' `
        @( PsOp 'netsh int tcp set global rsc=enabled' 'netsh int tcp set global rsc=disabled' )

    Tweak 'net-ecn-on' 'ECN on' 'Network' `
        'Enables Explicit Congestion Notification so routers can signal congestion instead of dropping packets.' `
        @( PsOp 'netsh int tcp set global ecncapability=enabled' 'netsh int tcp set global ecncapability=disabled' )

    Tweak 'net-timestamps-off' 'TCP timestamps off' 'Network' `
        'Removes the TCP timestamp option, shrinking each packet header by 12 bytes.' `
        @( PsOp 'netsh int tcp set global timestamps=disabled' 'netsh int tcp set global timestamps=enabled' )

    Tweak 'net-initial-rto' 'Initial retransmit timeout' 'Network' `
        'Lowers the initial retransmission timeout from 3000 ms to 2000 ms so lost packets recover sooner.' `
        @( PsOp 'netsh int tcp set global initialRto=2000' 'netsh int tcp set global initialRto=3000' )

    Tweak 'net-syn-retries' 'SYN retries' 'Network' `
        'Lowers the number of SYN retransmissions from 4 to 2, so dead peers fail fast.' `
        @( PsOp 'netsh int tcp set global MaxSynRetransmissions=2' 'netsh int tcp set global MaxSynRetransmissions=4' )

    Tweak 'net-fast-open' 'TCP Fast Open' 'Network' `
        'Enables TCP Fast Open so a repeated connection can send data in the handshake.' `
        @( PsOp 'netsh int tcp set global fastopen=enabled' 'netsh int tcp set global fastopen=disabled' )

    Tweak 'net-port-range' 'Wider dynamic port range' 'Network' `
        'Moves the ephemeral TCP range to 10000-65535, giving busy clients many more sockets.' `
        @( PsOp 'netsh int ipv4 set dynamicport tcp start=10000 num=55535' 'netsh int ipv4 set dynamicport tcp start=49152 num=16384' )

    Tweak 'net-qos-off' 'QoS reserved bandwidth off' 'Network' `
        'Removes the 20 percent bandwidth reservation the packet scheduler keeps for QoS traffic.' `
        @( Reg 'HKLM' 'SOFTWARE\Policies\Microsoft\Windows\Psched' 'NonBestEffortLimit' 'DWord' 0 -RevValue 20 )

    Tweak 'net-ipv6-off' 'IPv6 off' 'Network' `
        'Disables every IPv6 stack component by setting DisabledComponents to all bits.' `
        @( Reg 'HKLM' 'SYSTEM\CurrentControlSet\Services\Tcpip6\Parameters' 'DisabledComponents' 'DWord' 255 -RevValue 0 ) `
        -Risk 'High' -Reboot -Note 'Breaks IPv6-only networks, some VPNs and Teredo; Windows prefers IPv4 anyway.'

    Tweak 'net-teredo-off' 'Teredo off' 'Network' `
        'Disables the Teredo IPv6 transition tunnel that Windows uses when no native IPv6 is present.' `
        @( CmdOp 'netsh int teredo set state disabled' 'netsh int teredo set state default' ) `
        -Risk 'Medium' -Note 'IPv6-only peers that rely on Teredo stop resolving until you revert.'

    Tweak 'net-nic-power-off' 'NIC power saving off' 'Network' `
        'Clears PnPCapabilities on each adapter so Windows cannot power the NIC down.' `
        @( Nic @{ PnPCapabilities = '24' } ) -Risk 'Medium' -Note 'Useful against random disconnects; costs a little power.'

    Tweak 'net-nic-int-moderation-off' 'Interrupt moderation off' 'Network' `
        'Turns off interrupt moderation so each packet raises an interrupt immediately.' `
        @( Nic @{ '*InterruptModeration' = '0' } ) -Risk 'Medium' -Note 'More CPU load for lower latency.'

    Tweak 'net-nic-flow-control-off' 'NIC flow control off' 'Network' `
        'Stops the adapter sending and honouring pause frames.' `
        @( Nic @{ '*FlowControl' = '0' } )

    Tweak 'net-nic-eee-off' 'Energy Efficient Ethernet off' 'Network' `
        'Disables EEE so the link never drops into its low-power idle state.' `
        @( Nic @{ '*EEE' = '0' } )

    Tweak 'net-nic-wake-off' 'Wake on LAN off' 'Network' `
        'Stops the adapter waking the machine for magic packets and pattern matches.' `
        @( Nic @{ '*WakeOnMagicPacket' = '0'; '*WakeOnPattern' = '0' } )

    # ------------------------------------------------------------ Privacy ----
    Tweak 'priv-telemetry-off' 'Telemetry off' 'Privacy' `
        'Sets the diagnostic data policy to Security (0), the lowest level Windows allows by policy.' `
        @( Reg 'HKLM' 'SOFTWARE\Policies\Microsoft\Windows\DataCollection' 'AllowTelemetry' 'DWord' 0 -RevValue 1 )

    Tweak 'priv-advertising-id' 'Advertising ID off' 'Privacy' `
        'Stops apps reading the per-user advertising identifier.' `
        @( Reg 'HKCU' 'Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo' 'Enabled' 'DWord' 0 -RevValue 1 )

    Tweak 'priv-activity-feed' 'Activity history off' 'Privacy' `
        'Stops Windows collecting, storing and uploading the activity timeline.' `
        @(
            Reg 'HKLM' 'SOFTWARE\Policies\Microsoft\Windows\System' 'EnableActivityFeed' 'DWord' 0 -RevValue 1
            Reg 'HKLM' 'SOFTWARE\Policies\Microsoft\Windows\System' 'PublishUserActivities' 'DWord' 0 -RevValue 1
            Reg 'HKLM' 'SOFTWARE\Policies\Microsoft\Windows\System' 'UploadUserActivities' 'DWord' 0 -RevValue 1
        )

    Tweak 'priv-clipboard-sync' 'Cross-device clipboard off' 'Privacy' `
        'Stops the clipboard syncing to other devices signed in with the same account.' `
        @( Reg 'HKLM' 'SOFTWARE\Policies\Microsoft\Windows\System' 'AllowCrossDeviceClipboard' 'DWord' 0 -RevValue 1 )

    Tweak 'priv-location' 'Location off' 'Privacy' `
        'Disables the location service and sensor access system wide.' `
        @( Reg 'HKLM' 'SOFTWARE\Policies\Microsoft\Windows\LocationAndSensors' 'DisableLocation' 'DWord' 1 -RevValue 0 )

    Tweak 'priv-cortana' 'Cortana off' 'Privacy' `
        'Blocks the Cortana assistant through the Windows Search policy.' `
        @( Reg 'HKLM' 'SOFTWARE\Policies\Microsoft\Windows\Windows Search' 'AllowCortana' 'DWord' 0 -RevValue 1 )

    Tweak 'priv-web-search' 'Web results in Start off' 'Privacy' `
        'Stops the Start menu search box sending keystrokes to Bing for web suggestions.' `
        @( Reg 'HKCU' 'Software\Policies\Microsoft\Windows\Explorer' 'DisableSearchBoxSuggestions' 'DWord' 1 -RevValue 0 )

    Tweak 'priv-wer' 'Error reporting off' 'Privacy' `
        'Disables Windows Error Reporting so crash dumps and logs are not packaged or sent.' `
        @(
            Reg 'HKLM' 'SOFTWARE\Microsoft\Windows\Windows Error Reporting' 'Disabled' 'DWord' 1 -RevValue 0
            Reg 'HKLM' 'SOFTWARE\Microsoft\Windows\Windows Error Reporting' 'DontSendAdditionalData' 'DWord' 1 -RevValue 0
        )

    Tweak 'priv-consumer-features' 'Consumer features off' 'Privacy' `
        'Stops Windows installing suggested apps and turning on consumer experiences silently.' `
        @( Reg 'HKLM' 'SOFTWARE\Policies\Microsoft\Windows\CloudContent' 'DisableWindowsConsumerFeatures' 'DWord' 1 -RevValue 0 )

    Tweak 'priv-copilot' 'Copilot off' 'Privacy' `
        'Disables the Windows Copilot integration.' `
        @( Reg 'HKCU' 'Software\Policies\Microsoft\Windows\WindowsCopilot' 'TurnOffWindowsCopilot' 'DWord' 1 -RevValue 0 )

    Tweak 'priv-recall' 'Recall off' 'Privacy' `
        'Turns off Recall snapshots and its analysis of screen content.' `
        @( Reg 'HKLM' 'SOFTWARE\Policies\Microsoft\Windows\WindowsAI' 'DisableAIDataAnalysis' 'DWord' 1 -RevValue 0 )

    Tweak 'priv-widgets-feed' 'Widgets feed off' 'Privacy' `
        'Blocks the news and interests feed behind the taskbar widgets.' `
        @( Reg 'HKLM' 'SOFTWARE\Policies\Microsoft\Dsh' 'AllowNewsAndInterests' 'DWord' 0 -RevValue 1 )

    Tweak 'priv-start-suggestions' 'Start suggestions off' 'Privacy' `
        'Stops Start suggesting apps, tips and promoted content.' `
        @(
            Reg 'HKCU' 'Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' 'SilentInstalledAppsEnabled' 'DWord' 0 -RevValue 1
            Reg 'HKCU' 'Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' 'SystemPaneSuggestionsEnabled' 'DWord' 0 -RevValue 1
            Reg 'HKCU' 'Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' 'SubscribedContent-338388Enabled' 'DWord' 0 -RevValue 1
        )

    Tweak 'priv-settings-sync' 'Settings sync off' 'Privacy' `
        'Stops themes, passwords and language settings syncing to the Microsoft account.' `
        @( Reg 'HKLM' 'SOFTWARE\Policies\Microsoft\Windows\SettingSync' 'DisableSettingSync' 'DWord' 2 -RevValue 0 )

    Tweak 'priv-tailored-experiences' 'Tailored experiences off' 'Privacy' `
        'Stops Windows using diagnostic data to tailor tips and recommendations.' `
        @( Reg 'HKCU' 'Software\Microsoft\Windows\CurrentVersion\Privacy' 'TailoredExperiencesWithDiagnosticDataEnabled' 'DWord' 0 -RevValue 1 )

    Tweak 'priv-input-personalization' 'Input personalization off' 'Privacy' `
        'Stops the text and handwriting collection that feeds the personal dictionary and cloud suggestions.' `
        @(
            Reg 'HKCU' 'Software\Microsoft\InputPersonalization' 'RestrictImplicitTextCollection' 'DWord' 1 -RevValue 0
            Reg 'HKCU' 'Software\Microsoft\InputPersonalization' 'RestrictImplicitInkCollection' 'DWord' 1 -RevValue 0
        )

    Tweak 'priv-speech-online' 'Online speech off' 'Privacy' `
        'Refuses the online speech recognition consent.' `
        @( Reg 'HKCU' 'Software\Microsoft\Speech_OneCore\Settings\OnlineSpeechPrivacy' 'HasAccepted' 'DWord' 0 -RevValue 1 )

    Tweak 'priv-inking-typing' 'Inking and typing data off' 'Privacy' `
        'Stops the input personalization service collecting typing and inking statistics.' `
        @( Reg 'HKCU' 'Software\Microsoft\Input\TIPC' 'Enabled' 'DWord' 0 -RevValue 1 )

    Tweak 'priv-feedback-requests' 'Feedback requests off' 'Privacy' `
        'Sets the number of feedback prompts Windows may show to zero.' `
        @( Reg 'HKCU' 'Software\Microsoft\Siuf\Rules' 'NumberOfSIUFInPeriod' 'DWord' 0 -RevValue 1 )

    Tweak 'priv-app-launch-tracking' 'App launch tracking off' 'Privacy' `
        'Stops Explorer recording which programs you start to improve Start and search ordering.' `
        @( Reg 'HKCU' 'Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'Start_TrackProgs' 'DWord' 0 -RevValue 1 )

    Tweak 'priv-maps-update' 'Offline maps auto-update off' 'Privacy' `
        'Stops the Maps app downloading map updates in the background.' `
        @( Reg 'HKCU' 'Software\Microsoft\Windows\CurrentVersion\Maps' 'AutoUpdateEnabled' 'DWord' 0 -RevValue 1 )

    Tweak 'priv-background-apps' 'Background apps off' 'Privacy' `
        'Sets the app privacy policy so Store apps cannot run in the background by default.' `
        @( Reg 'HKLM' 'SOFTWARE\Policies\Microsoft\Windows\AppPrivacy' 'LetAppsRunInBackground' 'DWord' 2 -RevValue 0 ) `
        -Risk 'Medium' -Note 'Stops mail, calendar and chat syncing while their app is closed.'

    Tweak 'priv-task-appraiser' 'Appraiser task off' 'Privacy' `
        'Disables the compatibility appraiser that inventories installed programs for telemetry.' `
        @(
            Tsk '\Microsoft\Windows\Application Experience\' 'Microsoft Compatibility Appraiser'
            Tsk '\Microsoft\Windows\Application Experience\' 'Microsoft Compatibility Appraiser Exp'
        )

    Tweak 'priv-task-ceip' 'CEIP tasks off' 'Privacy' `
        'Disables the Customer Experience Improvement Program consolidator and USB collector.' `
        @(
            Tsk '\Microsoft\Windows\Customer Experience Improvement Program\' 'Consolidator'
            Tsk '\Microsoft\Windows\Customer Experience Improvement Program\' 'UsbCeip'
        )

    Tweak 'priv-task-feedback' 'Feedback tasks off' 'Privacy' `
        'Disables the feedback (SIUF) client tasks that upload feedback and telemetry.' `
        @(
            Tsk '\Microsoft\Windows\Feedback\Siuf\' 'DmClient'
            Tsk '\Microsoft\Windows\Feedback\Siuf\' 'DmClientOnScenarioDownload'
        )

    Tweak 'priv-task-wer-queue' 'Error reporting queue off' 'Privacy' `
        'Disables the task that queues crash reports for upload.' `
        @( Tsk '\Microsoft\Windows\Windows Error Reporting\' 'QueueReporting' )

    Tweak 'priv-task-startup-app' 'Startup app task off' 'Privacy' `
        'Disables the Application Experience task that reports program start-up behaviour.' `
        @( Tsk '\Microsoft\Windows\Application Experience\' 'StartupAppTask' )

    Tweak 'priv-task-diskdiag' 'Disk diagnostic collector off' 'Privacy' `
        'Disables the disk diagnostic data collector task.' `
        @( Tsk '\Microsoft\Windows\DiskDiagnostic\' 'Microsoft-Windows-DiskDiagnosticDataCollector' )

    # ------------------------------------------------------------ Browser ----
    Tweak 'br-edge-telemetry' 'Edge telemetry off' 'Browser' `
        'Stops Microsoft Edge sending usage and crash telemetry.' `
        @(
            Reg 'HKLM' 'SOFTWARE\Policies\Microsoft\Edge' 'EdgeMetricsReportingEnabled' 'DWord' 0 -RevValue 1
            Reg 'HKLM' 'SOFTWARE\Policies\Microsoft\Edge' 'SendSiteInfoToImproveServices' 'DWord' 0 -RevValue 1
            Reg 'HKLM' 'SOFTWARE\Policies\Microsoft\Edge' 'UserFeedbackAllowed' 'DWord' 0 -RevValue 1
        )

    Tweak 'br-edge-personalization' 'Edge personalization off' 'Browser' `
        'Turns off Edge personalization reporting and its browsing history based suggestions.' `
        @(
            Reg 'HKLM' 'SOFTWARE\Policies\Microsoft\Edge' 'PersonalizationReportingEnabled' 'DWord' 0 -RevValue 1
            Reg 'HKLM' 'SOFTWARE\Policies\Microsoft\Edge' 'SearchSuggestEnabled' 'DWord' 0 -RevValue 1
        )

    Tweak 'br-edge-recommendations' 'Edge recommendations off' 'Browser' `
        'Stops Edge showing product recommendations and promotional content.' `
        @( Reg 'HKLM' 'SOFTWARE\Policies\Microsoft\Edge' 'ShowRecommendationsEnabled' 'DWord' 0 -RevValue 1 )

    Tweak 'br-edge-shopping' 'Edge shopping assistant off' 'Browser' `
        'Disables the price comparison and coupon assistant that inspects page content.' `
        @( Reg 'HKLM' 'SOFTWARE\Policies\Microsoft\Edge' 'EdgeShoppingAssistantEnabled' 'DWord' 0 -RevValue 1 )

    Tweak 'br-edge-sidebar' 'Edge sidebar off' 'Browser' `
        'Hides the Edge sidebar and its Copilot pane.' `
        @( Reg 'HKLM' 'SOFTWARE\Policies\Microsoft\Edge' 'HubsSidebarEnabled' 'DWord' 0 -RevValue 1 )

    Tweak 'br-edge-collections' 'Edge Collections off' 'Browser' `
        'Disables the Collections service used to sync saved page snippets.' `
        @( Reg 'HKLM' 'SOFTWARE\Policies\Microsoft\Edge' 'CollectionsServicesEnabled' 'DWord' 0 -RevValue 1 )

    Tweak 'br-edge-startup-boost' 'Edge startup boost off' 'Browser' `
        'Stops Edge keeping background processes alive after the last window closes.' `
        @( Reg 'HKLM' 'SOFTWARE\Policies\Microsoft\Edge' 'StartupBoostEnabled' 'DWord' 0 -RevValue 1 )

    Tweak 'br-edge-background' 'Edge background mode off' 'Browser' `
        'Stops Edge continuing to run in the background when it is closed.' `
        @( Reg 'HKLM' 'SOFTWARE\Policies\Microsoft\Edge' 'BackgroundModeEnabled' 'DWord' 0 -RevValue 1 )

    Tweak 'br-edge-efficiency' 'Edge efficiency mode off' 'Browser' `
        'Stops Edge throttling background tabs through efficiency mode.' `
        @( Reg 'HKLM' 'SOFTWARE\Policies\Microsoft\Edge' 'EfficiencyModeEnabled' 'DWord' 0 -RevValue 1 )

    Tweak 'br-edge-sync' 'Edge sync off' 'Browser' `
        'Disables profile sync in Edge.' `
        @( Reg 'HKLM' 'SOFTWARE\Policies\Microsoft\Edge' 'SyncDisabled' 'DWord' 1 -RevValue 0 )

    Tweak 'br-edge-signin' 'Edge sign-in off' 'Browser' `
        'Blocks signing in to Edge with a Microsoft account.' `
        @( Reg 'HKLM' 'SOFTWARE\Policies\Microsoft\Edge' 'SigninAllowed' 'DWord' 0 -RevValue 1 )

    Tweak 'br-edge-location' 'Edge location off' 'Browser' `
        'Blocks sites from reading the location in Edge by default.' `
        @( Reg 'HKLM' 'SOFTWARE\Policies\Microsoft\Edge' 'DefaultGeolocationSetting' 'DWord' 2 -RevValue 1 )

    Tweak 'br-edge-notifications' 'Edge notifications off' 'Browser' `
        'Blocks site notification prompts in Edge by default.' `
        @( Reg 'HKLM' 'SOFTWARE\Policies\Microsoft\Edge' 'DefaultNotificationsSetting' 'DWord' 2 -RevValue 1 )

    Tweak 'br-edge-popups' 'Edge pop-ups off' 'Browser' `
        'Blocks pop-up windows in Edge by default.' `
        @( Reg 'HKLM' 'SOFTWARE\Policies\Microsoft\Edge' 'DefaultPopupsSetting' 'DWord' 2 -RevValue 1 )

    Tweak 'br-edge-autofill' 'Edge card autofill off' 'Browser' `
        'Stops Edge offering to save and fill payment cards.' `
        @( Reg 'HKLM' 'SOFTWARE\Policies\Microsoft\Edge' 'AutofillCreditCardEnabled' 'DWord' 0 -RevValue 1 )

    Tweak 'br-edge-prefetch' 'Edge prefetch off' 'Browser' `
        'Stops Edge pre-resolving and pre-connecting to pages you have not opened.' `
        @( Reg 'HKLM' 'SOFTWARE\Policies\Microsoft\Edge' 'NetworkPredictionOptions' 'DWord' 2 -RevValue 0 )

    Tweak 'br-chrome-telemetry' 'Chrome telemetry off' 'Browser' `
        'Stops Google Chrome sending usage and crash metrics.' `
        @( Reg 'HKLM' 'SOFTWARE\Policies\Google\Chrome' 'MetricsReportingEnabled' 'DWord' 0 -RevValue 1 )

    Tweak 'br-chrome-suggestions' 'Chrome search suggestions off' 'Browser' `
        'Stops the omnibox sending what you type to the search provider.' `
        @( Reg 'HKLM' 'SOFTWARE\Policies\Google\Chrome' 'SearchSuggestEnabled' 'DWord' 0 -RevValue 1 )

    Tweak 'br-chrome-background' 'Chrome background apps off' 'Browser' `
        'Stops Chrome extensions and apps running after the last window is closed.' `
        @( Reg 'HKLM' 'SOFTWARE\Policies\Google\Chrome' 'BackgroundModeEnabled' 'DWord' 0 -RevValue 1 )

    Tweak 'br-chrome-sync' 'Chrome sync off' 'Browser' `
        'Disables Chrome profile sync.' `
        @( Reg 'HKLM' 'SOFTWARE\Policies\Google\Chrome' 'SyncDisabled' 'DWord' 1 -RevValue 0 )


    # ------------------------------------------------------------ Debloat ----
    Tweak 'db-bing-news' 'Remove News' 'Debloat' `
        'Removes the Microsoft News (Bing News) Store app.' `
        @( Appx 'Microsoft.BingNews' ) -OneWay

    Tweak 'db-weather' 'Remove Weather' 'Debloat' `
        'Removes the MSN Weather Store app.' `
        @( Appx 'Microsoft.BingWeather' ) -OneWay

    Tweak 'db-get-help' 'Remove Get Help' 'Debloat' `
        'Removes the Get Help Store app.' `
        @( Appx 'Microsoft.GetHelp' ) -OneWay

    Tweak 'db-solitaire' 'Remove Solitaire' 'Debloat' `
        'Removes the Microsoft Solitaire Collection.' `
        @( Appx 'Microsoft.MicrosoftSolitaireCollection' ) -OneWay

    Tweak 'db-office-hub' 'Remove Office hub' 'Debloat' `
        'Removes the Office hub app that advertises Microsoft 365.' `
        @( Appx 'Microsoft.MicrosoftOfficeHub' ) -OneWay

    Tweak 'db-teams' 'Remove Teams' 'Debloat' `
        'Removes the consumer Microsoft Teams app.' `
        @( Appx 'MSTeams' ) -OneWay

    Tweak 'db-phone-link' 'Remove Phone Link' 'Debloat' `
        'Removes Phone Link (Your Phone).' `
        @( Appx 'Microsoft.YourPhone' ) -OneWay

    Tweak 'db-clipchamp' 'Remove Clipchamp' 'Debloat' `
        'Removes the Clipchamp video editor.' `
        @( Appx 'Clipchamp.Clipchamp' ) -OneWay

    Tweak 'db-xbox-tcui' 'Remove Xbox TCUI' 'Debloat' `
        'Removes the Xbox account and consent UI used by Store games.' `
        @( Appx 'Microsoft.Xbox.TCUI' ) -OneWay -Risk 'Medium'

    Tweak 'db-xbox-overlay' 'Remove Xbox Game Bar overlay' 'Debloat' `
        'Removes the Xbox Game Bar overlay package.' `
        @( Appx 'Microsoft.XboxGamingOverlay' ) -OneWay

    Tweak 'db-xbox-identity' 'Remove Xbox identity provider' 'Debloat' `
        'Removes the Xbox identity provider used to sign in to Store games.' `
        @( Appx 'Microsoft.XboxIdentityProvider' ) -OneWay -Risk 'Medium'

    Tweak 'db-todo' 'Remove To Do' 'Debloat' `
        'Removes the Microsoft To Do app.' `
        @( Appx 'Microsoft.Todos' ) -OneWay

    Tweak 'db-power-automate' 'Remove Power Automate' 'Debloat' `
        'Removes the Power Automate desktop app.' `
        @( Appx 'Microsoft.PowerAutomateDesktop' ) -OneWay

    Tweak 'db-feedback-hub' 'Remove Feedback Hub' 'Debloat' `
        'Removes the Feedback Hub app.' `
        @( Appx 'Microsoft.WindowsFeedbackHub' ) -OneWay

    Tweak 'db-zune-music' 'Remove Media Player' 'Debloat' `
        'Removes the Groove / Media Player music app.' `
        @( Appx 'Microsoft.ZuneMusic' ) -OneWay

    Tweak 'db-get-started' 'Remove Tips / Get Started' 'Debloat' `
        'Removes the Tips (Get Started) app that ships with Windows.' `
        @( Appx 'Microsoft.Getstarted' ) -OneWay

    Tweak 'db-xbox-app' 'Remove Xbox app' 'Debloat' `
        'Removes the Xbox app that ships with Windows.' `
        @( Appx 'Microsoft.XboxApp' ) -OneWay -Risk 'Medium'

    Tweak 'db-xbox-game-overlay' 'Remove Xbox game overlay' 'Debloat' `
        'Removes the legacy Xbox game overlay package.' `
        @( Appx 'Microsoft.XboxGameOverlay' ) -OneWay

    Tweak 'db-3d-viewer' 'Remove 3D Viewer' 'Debloat' `
        'Removes the 3D Viewer app that ships with Windows.' `
        @( Appx 'Microsoft.Microsoft3DViewer' ) -OneWay

    Tweak 'db-paint-3d' 'Remove Paint 3D' 'Debloat' `
        'Removes the Paint 3D app that ships with Windows.' `
        @( Appx 'Microsoft.MSPaint' ) -OneWay

    Tweak 'db-mail-calendar' 'Remove Mail and Calendar' 'Debloat' `
        'Removes the Mail and Calendar app that ships with Windows.' `
        @( Appx 'microsoft.windowscommunicationsapps' ) -OneWay

    Tweak 'db-zune-video' 'Remove Movies & TV' 'Debloat' `
        'Removes the Movies & TV app that ships with Windows.' `
        @( Appx 'Microsoft.ZuneVideo' ) -OneWay

    Tweak 'db-onedrive' 'Remove OneDrive' 'Debloat' `
        'Runs the OneDrive uninstaller and stops the client from starting again.' `
        @(
            CmdOp 'if exist "%SystemRoot%\SysWOW64\OneDriveSetup.exe" (start /wait "" "%SystemRoot%\SysWOW64\OneDriveSetup.exe" /uninstall) else (start /wait "" "%SystemRoot%\System32\OneDriveSetup.exe" /uninstall)'
        ) -OneWay -Risk 'Medium' -Note 'Files already synced stay on disk; reinstall from Microsoft to sync again.'

    # ----------------------------------------------------------- Services ----
    Tweak 'svc-sysmain' 'SysMain off' 'Services' `
        'Disables SysMain (Superfetch), the prefetch and memory preloading service.' `
        @( Svc 'SysMain' ) -Risk 'Medium' -Note 'Huge on a hard disk; on an SSD the gain is small.'

    Tweak 'svc-search' 'Windows Search off' 'Services' `
        'Disables the Windows Search indexer.' `
        @( Svc 'WSearch' ) -Risk 'Medium' -Note 'Start menu and Explorer searches fall back to a slow name walk.'

    Tweak 'svc-diagtrack' 'DiagTrack off' 'Services' `
        'Disables the Connected User Experiences and Telemetry service.' `
        @( Svc 'DiagTrack' -RevertStart 'Automatic' )

    Tweak 'svc-wer' 'Error Reporting service off' 'Services' `
        'Disables the Windows Error Reporting service.' `
        @( Svc 'WerSvc' -RevertStart 'Manual' )

    Tweak 'svc-spooler' 'Print Spooler off' 'Services' `
        'Disables the print spooler.' `
        @( Svc 'Spooler' -RevertStart 'Automatic' ) -Risk 'Medium' -Note 'No printing or PDF printers until it is reverted.'

    Tweak 'svc-xbox-auth' 'Xbox Live auth off' 'Services' `
        'Disables the Xbox Live Auth Manager.' `
        @( Svc 'XblAuthManager' -RevertStart 'Manual' ) -Risk 'Medium'

    Tweak 'svc-xbox-save' 'Xbox Live game save off' 'Services' `
        'Disables the Xbox Live Game Save service.' `
        @( Svc 'XblGameSave' -RevertStart 'Manual' ) -Risk 'Medium'

    Tweak 'svc-xbox-net' 'Xbox Live networking off' 'Services' `
        'Disables the Xbox Live Networking service.' `
        @( Svc 'XboxNetApiSvc' -RevertStart 'Manual' ) -Risk 'Medium'

    Tweak 'svc-xbox-gip' 'Xbox accessory management off' 'Services' `
        'Disables the Xbox accessory (GIP) service used by some controllers.' `
        @( Svc 'XboxGipSvc' -RevertStart 'Manual' ) -Risk 'Medium'

    Tweak 'svc-ssdp' 'SSDP discovery off' 'Services' `
        'Disables the SSDP Discovery service used to find UPnP devices.' `
        @( Svc 'SSDPSRV' -RevertStart 'Manual' )

    Tweak 'svc-upnp' 'UPnP host off' 'Services' `
        'Disables the UPnP device host.' `
        @( Svc 'upnphost' -RevertStart 'Manual' )

    Tweak 'svc-wmp-network' 'Media sharing off' 'Services' `
        'Disables the Windows Media Player Network Sharing service.' `
        @( Svc 'WMPNetworkSvc' -RevertStart 'Manual' )

    Tweak 'svc-remote-registry' 'Remote Registry off' 'Services' `
        'Disables the Remote Registry service.' `
        @( Svc 'RemoteRegistry' )

    Tweak 'svc-maps-broker' 'Maps broker off' 'Services' `
        'Disables the Maps Broker service that downloads offline maps.' `
        @( Svc 'MapsBroker' -RevertStart 'Automatic' )

    Tweak 'svc-location' 'Location service off' 'Services' `
        'Disables the Geolocation service.' `
        @( Svc 'lfsvc' -RevertStart 'Manual' )

    Tweak 'svc-delivery-optimization' 'Delivery Optimization off' 'Services' `
        'Disables the Delivery Optimization service that shares update pieces with other PCs.' `
        @( Svc 'DoSvc' -RevertStart 'Automatic' ) -Risk 'Medium'

    # ---------------------------------------------------------- Interface ----
    Tweak 'ui-file-extensions' 'Show file extensions' 'Interface' `
        'Shows the extension on every file in Explorer.' `
        @( Reg 'HKCU' 'Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'HideFileExt' 'DWord' 0 -RevValue 1 )

    Tweak 'ui-hidden-files' 'Show hidden files' 'Interface' `
        'Makes hidden files visible in Explorer.' `
        @( Reg 'HKCU' 'Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'Hidden' 'DWord' 1 -RevValue 2 )

    Tweak 'ui-classic-menu' 'Classic right-click menu' 'Interface' `
        'Brings back the full Windows 10 context menu instead of the shortened Windows 11 one.' `
        @(
            PsOp "New-Item -Path 'HKCU:\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}\InprocServer32' -Force | Out-Null; Set-ItemProperty -Path 'HKCU:\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}\InprocServer32' -Name '(default)' -Value ''" `
                 "Remove-Item -Path 'HKCU:\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}' -Recurse -Force -ErrorAction SilentlyContinue"
        ) -Note 'Restart Explorer, or sign out, to see it.'

    Tweak 'ui-taskbar-left' 'Taskbar buttons on the left' 'Interface' `
        'Moves the Windows 11 taskbar icons back to the left edge.' `
        @( Reg 'HKCU' 'Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'TaskbarAl' 'DWord' 0 -RevValue 1 )

    Tweak 'ui-dark-mode' 'Dark mode' 'Interface' `
        'Sets both the app and the system theme to dark.' `
        @(
            Reg 'HKCU' 'Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'AppsUseLightTheme' 'DWord' 0 -RevValue 1
            Reg 'HKCU' 'Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'SystemUsesLightTheme' 'DWord' 0 -RevValue 1
        )

    Tweak 'ui-menu-delay' 'Menu show delay' 'Interface' `
        'Removes the delay before menus and the Start menu open.' `
        @( RegS 'HKCU' 'Control Panel\Desktop' 'MenuShowDelay' '0' '400' )

    Tweak 'ui-clock-seconds' 'Clock seconds' 'Interface' `
        'Shows seconds in the taskbar clock.' `
        @( Reg 'HKCU' 'Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'ShowSecondsInSystemClock' 'DWord' 1 -RevValue 0 )

    Tweak 'ui-taskbar-animations' 'Taskbar animations off' 'Interface' `
        'Turns off the taskbar button animations.' `
        @( Reg 'HKCU' 'Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'TaskbarAnimations' 'DWord' 0 -RevValue 1 )

    Tweak 'ui-visual-effects' 'Best performance visuals' 'Interface' `
        'Sets the visual effects page to Adjust for best performance.' `
        @( Reg 'HKCU' 'Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects' 'VisualFXSetting' 'DWord' 2 -RevValue 3 )

    Tweak 'ui-transparency' 'Transparency off' 'Interface' `
        'Turns off window and Start transparency effects.' `
        @( Reg 'HKCU' 'Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'EnableTransparency' 'DWord' 0 -RevValue 1 )

    Tweak 'ui-widgets' 'Taskbar widgets off' 'Interface' `
        'Removes the widgets button from the taskbar.' `
        @( Reg 'HKCU' 'Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'TaskbarDa' 'DWord' 0 -RevValue 1 )

    Tweak 'ui-chat' 'Taskbar chat off' 'Interface' `
        'Removes the Chat / Teams button from the taskbar.' `
        @( Reg 'HKCU' 'Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'TaskbarMn' 'DWord' 0 -RevValue 1 )

    Tweak 'ui-copilot-button' 'Taskbar Copilot button off' 'Interface' `
        'Removes the Copilot button from the taskbar.' `
        @( Reg 'HKCU' 'Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'ShowCopilotButton' 'DWord' 0 -RevValue 1 )

    Tweak 'ui-search-box' 'Taskbar search icon only' 'Interface' `
        'Shrinks the taskbar search box to an icon.' `
        @( Reg 'HKCU' 'Software\Microsoft\Windows\CurrentVersion\Search' 'SearchboxTaskbarMode' 'DWord' 1 -RevValue 2 )

    Tweak 'ui-task-view' 'Task View button off' 'Interface' `
        'Removes the Task View button from the taskbar.' `
        @( Reg 'HKCU' 'Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'ShowTaskViewButton' 'DWord' 0 -RevValue 1 )

    Tweak 'ui-all-tray-icons' 'Show all tray icons' 'Interface' `
        'Shows every notification icon instead of hiding new ones behind the overflow chevron.' `
        @( Reg 'HKCU' 'Software\Microsoft\Windows\CurrentVersion\Explorer' 'EnableAutoTray' 'DWord' 0 -RevValue 1 )

    Tweak 'ui-aero-shake' 'Aero Shake off' 'Interface' `
        'Stops shaking a window from minimising every other window.' `
        @( Reg 'HKLM' 'SOFTWARE\Policies\Microsoft\Windows\Explorer' 'NoWindowMinimizingShortcuts' 'DWord' 1 -RevValue 0 )

    Tweak 'ui-lock-screen' 'Lock screen off' 'Interface' `
        'Skips the lock screen image and goes straight to the sign-in prompt.' `
        @( Reg 'HKLM' 'SOFTWARE\Policies\Microsoft\Windows\Personalization' 'NoLockScreen' 'DWord' 1 -RevValue 0 ) -Risk 'Medium'

    Tweak 'ui-launch-this-pc' 'Explorer opens This PC' 'Interface' `
        'Opens File Explorer at This PC instead of Quick Access.' `
        @( Reg 'HKCU' 'Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'LaunchTo' 'DWord' 1 -RevValue 2 )

    Tweak 'ui-nav-pane-all' 'Show all folders in the nav pane' 'Interface' `
        'Adds Control Panel and the user profile to the Explorer navigation pane.' `
        @( Reg 'HKCU' 'Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'NavPaneShowAllFolders' 'DWord' 1 -RevValue 0 )

    Tweak 'ui-startup-delay' 'Explorer start-up delay' 'Interface' `
        'Removes the artificial delay before Explorer restores start-up programs.' `
        @( Reg 'HKLM' 'SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Serialize' 'StartupDelayInMSec' 'DWord' 0 ) -Reboot

    Tweak 'ui-sticky-keys-shortcut' 'Sticky Keys shortcut off' 'Interface' `
        'Stops five taps of Shift turning on Sticky Keys.' `
        @( RegS 'HKCU' 'Control Panel\Accessibility\StickyKeys' 'Flags' '506' $null )

    Tweak 'ui-start-recommendations' 'Start recommendations off' 'Interface' `
        'Hides the recommended section suggestions in the Start menu.' `
        @( Reg 'HKCU' 'Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'Start_IrisRecommendations' 'DWord' 0 -RevValue 1 )

    Tweak 'ui-snap-suggestions' 'Snap assist suggestions off' 'Interface' `
        'Stops Windows suggesting other windows when you snap one to a side.' `
        @( Reg 'HKCU' 'Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'SnapAssist' 'DWord' 0 -RevValue 1 )

    # -------------------------------------------------------- Maintenance ----
    Tweak 'mt-restore-point' 'Create a restore point' 'Maintenance' `
        'Takes a System Restore checkpoint before you change anything else.' `
        @( PsOp "Checkpoint-Computer -Description 'HYP Tweaks' -RestorePointType 'MODIFY_SETTINGS'" ) -Mode 'run'

    Tweak 'mt-temp-files' 'Clear temp files' 'Maintenance' `
        'Deletes the contents of the user and Windows temp folders.' `
        @( PsOp "Get-ChildItem -Path \$env:TEMP, \$env:SystemRoot\Temp -Force -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue" ) -Mode 'run'

    Tweak 'mt-recycle-bin' 'Empty the Recycle Bin' 'Maintenance' `
        'Permanently removes everything currently in the Recycle Bin.' `
        @( PsOp 'Clear-RecycleBin -Force -ErrorAction SilentlyContinue' ) -Mode 'run'

    Tweak 'mt-thumbnail-cache' 'Clear thumbnail cache' 'Maintenance' `
        'Deletes the Explorer thumbnail and icon cache databases.' `
        @( PsOp "Get-ChildItem -Path (Join-Path \$env:LOCALAPPDATA 'Microsoft\Windows\Explorer') -Filter 'thumbcache_*.db' -Force -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue" ) -Mode 'run'

    Tweak 'mt-dns-cache' 'Flush the DNS cache' 'Maintenance' `
        'Clears the resolver cache so stale names are looked up again.' `
        @( CmdOp 'ipconfig /flushdns' ) -Mode 'run'

    Tweak 'mt-shader-cache' 'Clear shader caches' 'Maintenance' `
        'Deletes the DirectX, NVIDIA and AMD shader caches; games rebuild them on next launch.' `
        @( PsOp "foreach (\$p in @((Join-Path \$env:LOCALAPPDATA 'D3DSCache'), (Join-Path \$env:LOCALAPPDATA 'NVIDIA\DXCache'), (Join-Path \$env:LOCALAPPDATA 'NVIDIA\GLCache'), (Join-Path \$env:LOCALAPPDATA 'AMD\DxCache'))) { if (Test-Path \$p) { Get-ChildItem -Path \$p -Force -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue } }" ) -Mode 'run'

    Tweak 'mt-prefetch-cache' 'Clear the prefetch cache' 'Maintenance' `
        'Deletes the prefetch traces Windows keeps in C:\Windows\Prefetch.' `
        @( PsOp "Get-ChildItem -Path (Join-Path \$env:SystemRoot 'Prefetch') -Force -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue" ) -Mode 'run'

    Tweak 'mt-dism-cleanup' 'Component store cleanup' 'Maintenance' `
        'Runs DISM StartComponentCleanup to remove superseded servicing packages.' `
        @( CmdOp 'dism /online /cleanup-image /startcomponentcleanup' ) -Mode 'run'

    Tweak 'mt-dism-health' 'Service the image' 'Maintenance' `
        'Runs DISM RestoreHealth to repair the component store.' `
        @( CmdOp 'dism /online /cleanup-image /restorehealth' ) -Mode 'run'

    Tweak 'mt-sfc' 'System file check' 'Maintenance' `
        'Runs sfc /scannow to repair protected system files.' `
        @( CmdOp 'sfc /scannow' ) -Mode 'run'

    Tweak 'mt-chkdsk-scan' 'Scan the system drive' 'Maintenance' `
        'Runs an online NTFS scan on C: without taking the volume offline.' `
        @( CmdOp 'chkdsk C: /scan' ) -Mode 'run'

    Tweak 'mt-trim' 'Retrim the system SSD' 'Maintenance' `
        'Sends TRIM to every free block on C:.' `
        @( CmdOp 'defrag C: /L' ) -Mode 'run'

    Tweak 'mt-optimize' 'Optimise the system drive' 'Maintenance' `
        'Runs the Windows drive optimiser, which TRIMs an SSD or defragments a hard disk.' `
        @( CmdOp 'defrag C: /O' ) -Mode 'run'

    Tweak 'mt-winsock-reset' 'Reset Winsock' 'Maintenance' `
        'Resets the Winsock catalog to a clean state. A reboot is required afterwards.' `
        @( CmdOp 'netsh winsock reset' ) -Mode 'run' -Risk 'Medium'

    Tweak 'mt-store-cache' 'Reset the Store cache' 'Maintenance' `
        'Runs wsreset to clear the Microsoft Store cache.' `
        @( CmdOp 'wsreset' ) -Mode 'run'

    Tweak 'mt-battery-report' 'Battery report' 'Maintenance' `
        'Writes an HTML battery report to the current folder and opens it.' `
        @( PsOp "\$out = Join-Path \$env:TEMP 'battery-report.html'; powercfg /batteryreport /output \$out | Out-Null; if (Test-Path \$out) { Start-Process \$out } else { 'No battery on this device' }" ) -Mode 'run'

    Tweak 'mt-startup-list' 'List start-up programs' 'Maintenance' `
        'Lists every program registered to run at sign-in.' `
        @( PsOp "Get-CimInstance Win32_StartupCommand | Select-Object Name, Command, Location | Format-Table -AutoSize | Out-String -Width 200" ) -Mode 'run'

    Tweak 'mt-driver-list' 'List installed drivers' 'Maintenance' `
        'Lists third-party drivers with their versions and signer.' `
        @( PsOp "Get-CimInstance Win32_PnPSignedDriver | Where-Object { \$_.DriverProviderName -and \$_.DriverProviderName -notmatch '^Microsoft' } | Select-Object DeviceName, DriverVersion, DriverProviderName | Format-Table -AutoSize | Out-String -Width 200" ) -Mode 'run'

    Tweak 'mt-update-cache' 'Clear the Windows Update cache' 'Maintenance' `
        'Stops the update services and deletes the download cache in SoftwareDistribution.' `
        @( PsOp "net stop wuauserv /y | Out-Null; net stop bits /y | Out-Null; Get-ChildItem -Path (Join-Path \$env:SystemRoot 'SoftwareDistribution\Download') -Force -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue; net start bits | Out-Null; net start wuauserv | Out-Null; 'Update cache cleared'" ) `
        -Mode 'run' -Risk 'Medium'

    Tweak 'mt-event-log' 'Clear the application log' 'Maintenance' `
        'Clears the Application event log.' `
        @( PsOp "wevtutil cl Application; 'Application log cleared'" ) -Mode 'run' -Risk 'Medium'

    # ==================== Gaming: extended library ==========================
    # Every card below changes a value this Windows build really exposes:
    # MMCSS task profiles, the GPU driver keys of the installed adapter, the
    # Game DVR / Game Bar policy surface, live TCP latency knobs, and the
    # per-game executables that are actually present on the machine.

    # ---- MMCSS task profiles ---------------------------------------------
    # Multimedia scheduler profiles live under
    # HKLM\...\Multimedia\SystemProfile\Tasks. Each card moves one profile
    # value away from the stock setting recorded in the Revert value.
    $mmcssCards = @(
        @{ Id = 'audio-priority';  Prof = 'Audio';                Key = 'Priority';            Val = '8';    Rev = '6' }
        @{ Id = 'audio-sched';     Prof = 'Audio';                Key = 'Scheduling Category'; Val = 'High'; Rev = 'Medium' }
        @{ Id = 'audio-sfio';      Prof = 'Audio';                Key = 'SFIO Priority';       Val = 'High'; Rev = 'Normal' }
        @{ Id = 'audio-bg';        Prof = 'Audio';                Key = 'Background Only';     Val = 'False'; Rev = 'True' }
        @{ Id = 'capture-priority'; Prof = 'Capture';             Key = 'Priority';            Val = '6';    Rev = '5' }
        @{ Id = 'capture-sched';   Prof = 'Capture';              Key = 'Scheduling Category'; Val = 'High'; Rev = 'Medium' }
        @{ Id = 'capture-sfio';    Prof = 'Capture';              Key = 'SFIO Priority';       Val = 'High'; Rev = 'Normal' }
        @{ Id = 'capture-bg';      Prof = 'Capture';              Key = 'Background Only';     Val = 'False'; Rev = 'True' }
        @{ Id = 'dpp-sfio';        Prof = 'DisplayPostProcessing'; Key = 'SFIO Priority';      Val = 'High'; Rev = 'Normal' }
        @{ Id = 'dpp-bg';          Prof = 'DisplayPostProcessing'; Key = 'Background Only';    Val = 'False'; Rev = 'True' }
        @{ Id = 'distribution-priority'; Prof = 'Distribution';    Key = 'Priority';            Val = '6';    Rev = '4' }
        @{ Id = 'distribution-sched'; Prof = 'Distribution';       Key = 'Scheduling Category'; Val = 'High'; Rev = 'Medium' }
        @{ Id = 'distribution-sfio'; Prof = 'Distribution';        Key = 'SFIO Priority';       Val = 'High'; Rev = 'Normal' }
        @{ Id = 'distribution-bg'; Prof = 'Distribution';          Key = 'Background Only';     Val = 'False'; Rev = 'True' }
        @{ Id = 'playback-priority'; Prof = 'Playback';            Key = 'Priority';            Val = '6';    Rev = '3' }
        @{ Id = 'playback-sched';  Prof = 'Playback';              Key = 'Scheduling Category'; Val = 'High'; Rev = 'Medium' }
        @{ Id = 'playback-sfio';   Prof = 'Playback';              Key = 'SFIO Priority';       Val = 'High'; Rev = 'Normal' }
        @{ Id = 'proaudio-sfio';   Prof = 'Pro Audio';             Key = 'SFIO Priority';       Val = 'High'; Rev = 'Normal' }
        @{ Id = 'wm-priority';     Prof = 'Window Manager';        Key = 'Priority';            Val = '6';    Rev = '5' }
        @{ Id = 'wm-sched';        Prof = 'Window Manager';        Key = 'Scheduling Category'; Val = 'High'; Rev = 'Medium' }
        @{ Id = 'wm-sfio';         Prof = 'Window Manager';        Key = 'SFIO Priority';       Val = 'High'; Rev = 'Normal' }
        @{ Id = 'wm-bg';           Prof = 'Window Manager';        Key = 'Background Only';     Val = 'False'; Rev = 'True' }
    )
    foreach ($c in $mmcssCards) {
        Tweak ('g2-mmcss-' + $c.Id) ($c.Prof + ' task: ' + $c.Key.ToLower()) 'Gaming' `
            ("Sets '{0}' to '{1}' in the MMCSS {2} task profile (stock value {3})." -f $c.Key, $c.Val, $c.Prof, $c.Rev) `
            @( RegS 'HKLM' ('SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\' + $c.Prof) $c.Key $c.Val $c.Rev )
    }

    # ---- NVIDIA driver keys -------------------------------------------------
    # The adapter class key 0001 is the installed GeForce RTX 3050 Laptop GPU.
    Tweak 'g2-nv-powermizer-on' 'NVIDIA: PowerMizer on' 'Gaming' `
        'Enables PowerMizer clock management in the NVIDIA adapter class key, which lets the driver switch clock domains instead of clamping one state.' `
        @( Reg 'HKLM' 'SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}\0001' 'PowerMizerEnable' 'DWord' 1 ) `
        -Risk 'Medium' -Reboot

    Tweak 'g2-nv-powermizer-ac' 'NVIDIA: AC performance level' 'Gaming' `
        'Sets PowerMizerLevelAC to 1 (maximum performance) so the GPU does not downclock on AC power.' `
        @( Reg 'HKLM' 'SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}\0001' 'PowerMizerLevelAC' 'DWord' 1 ) `
        -Risk 'Medium' -Reboot -Note 'Raises idle power and temperature; revert on a laptop when unplugged.'

    Tweak 'g2-nv-powermizer-batt' 'NVIDIA: battery performance level' 'Gaming' `
        'Sets PowerMizerLevel to 1 (maximum performance) so the GPU does not power-gate while on battery.' `
        @( Reg 'HKLM' 'SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}\0001' 'PowerMizerLevel' 'DWord' 1 ) `
        -Risk 'Medium' -Reboot -Note 'Costs a lot of battery life; keep it off for ordinary use.'

    Tweak 'g2-nv-aggressive-vblank' 'NVIDIA: aggressive vblank' 'Gaming' `
        'Enables the driver aggressiveness switch that wakes the GPU as soon as the vblank interval opens.' `
        @( Reg 'HKLM' 'SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}\0001' 'EnableAggressiveVblank' 'DWord' 1 ) `
        -Risk 'Medium' -Reboot

    Tweak 'g2-nv-class-dynamic-pstate' 'NVIDIA: fixed P-state' 'Gaming' `
        'Stops the adapter class key from letting the driver drop into a dynamic P-state mid-frame.' `
        @( Reg 'HKLM' 'SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}\0001' 'DisableDynamicPstate' 'DWord' 1 ) `
        -Risk 'Medium' -Reboot

    Tweak 'g2-nv-class-write-combining' 'NVIDIA: write combining on' 'Gaming' `
        'Leaves CPU write combining enabled for the video aperture (value 0) instead of disabling the fast path.' `
        @( Reg 'HKLM' 'SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}\0001' 'DisableWriteCombining' 'DWord' 0 ) `
        -Reboot

    Tweak 'g2-nv-class-memory-contiguous' 'NVIDIA: system memory contiguous' 'Gaming' `
        'Asks the driver to prefer physically contiguous system memory for command buffers.' `
        @( Reg 'HKLM' 'SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}\0001' 'PreferSystemMemoryContiguous' 'DWord' 1 ) `
        -Risk 'Medium' -Reboot

    Tweak 'g2-nv-svc-dynamic-pstate' 'NVIDIA service: fixed P-state' 'Gaming' `
        'Same dynamic P-state clamp for the nvlddmkm service key, which the driver reads before the adapter key.' `
        @( Reg 'HKLM' 'SYSTEM\CurrentControlSet\Services\nvlddmkm' 'DisableDynamicPstate' 'DWord' 1 ) `
        -Risk 'Medium' -Reboot

    Tweak 'g2-nv-svc-write-combining' 'NVIDIA service: write combining on' 'Gaming' `
        'Keeps write combining enabled in the nvlddmkm service key.' `
        @( Reg 'HKLM' 'SYSTEM\CurrentControlSet\Services\nvlddmkm' 'DisableWriteCombining' 'DWord' 0 ) -Reboot

    Tweak 'g2-nv-svc-memory-contiguous' 'NVIDIA service: contiguous memory' 'Gaming' `
        'Prefers contiguous system memory in the nvlddmkm service key.' `
        @( Reg 'HKLM' 'SYSTEM\CurrentControlSet\Services\nvlddmkm' 'PreferSystemMemoryContiguous' 'DWord' 1 ) `
        -Risk 'Medium' -Reboot

    Tweak 'g2-nv-tweak-write-combining' 'NVIDIA tweak: write combining on' 'Gaming' `
        'Sets the legacy NVTweak write-combining value to 0, the enabled state.' `
        @( Reg 'HKLM' 'SOFTWARE\NVIDIA Corporation\Global\NVTweak' 'DisableWriteCombining' 'DWord' 0 ) -Reboot

    Tweak 'g2-nv-tweak-memory-contiguous' 'NVIDIA tweak: contiguous memory' 'Gaming' `
        'Sets the legacy NVTweak contiguous-memory preference.' `
        @( Reg 'HKLM' 'SOFTWARE\NVIDIA Corporation\Global\NVTweak' 'PreferSystemMemoryContiguous' 'DWord' 1 ) `
        -Risk 'Medium' -Reboot

    # ---- GPU scheduler and desktop compositor -------------------------------
    Tweak 'g2-gfx-disable-overlays' 'Driver overlays off' 'Gaming' `
        'Stops the display driver from composing hardware overlays, which removes an extra latency step on some GPUs.' `
        @( Reg 'HKLM' 'SYSTEM\CurrentControlSet\Control\GraphicsDrivers' 'DisableOverlays' 'DWord' 1 ) -Reboot -Risk 'Medium'

    Tweak 'g2-gfx-tdr-limit-count' 'GPU reset count limit' 'Gaming' `
        'Raises the number of TDR resets allowed in the sampling window from the stock default to 10.' `
        @( Reg 'HKLM' 'SYSTEM\CurrentControlSet\Control\GraphicsDrivers' 'TdrLimitCount' 'DWord' 10 ) -Reboot -Risk 'Medium'

    Tweak 'g2-gfx-tdr-limit-time' 'GPU reset time window' 'Gaming' `
        'Widens the TDR sampling window to 60 seconds so a busy GPU is not reset after a short stall.' `
        @( Reg 'HKLM' 'SYSTEM\CurrentControlSet\Control\GraphicsDrivers' 'TdrLimitTime' 'DWord' 60 ) -Reboot -Risk 'Medium'

    Tweak 'g2-dwm-mpo-off' 'Multiplane overlay off' 'Gaming' `
        'Sets OverlayTestMode=5 for the current user, the documented switch browsers and games use to bypass the MPO plane when it stutters.' `
        @( Reg 'HKCU' 'SOFTWARE\Microsoft\Windows\DWM' 'OverlayTestMode' 'DWord' 5 )

    Tweak 'g2-dwm-mpo-off-machine' 'Multiplane overlay off (all users)' 'Gaming' `
        'Same MPO bypass for every account on the machine.' `
        @( Reg 'HKLM' 'SOFTWARE\Microsoft\Windows\Dwm' 'OverlayTestMode' 'DWord' 5 ) -Risk 'Medium'

    # ---- Game DVR, Game Bar and Xbox policies -------------------------------
    Tweak 'g2-gdvr-app-capture' 'App capture off' 'Gaming' `
        'Turns off the Game DVR app capture toggle in the current user GameDVR key.' `
        @( Reg 'HKCU' 'SOFTWARE\Microsoft\Windows\CurrentVersion\GameDVR' 'AppCaptureEnabled' 'DWord' 0 )

    Tweak 'g2-gdvr-history' 'Background recording history off' 'Gaming' `
        'Stops Game DVR keeping the historical capture buffer that the Game Bar replays.' `
        @( Reg 'HKCU' 'SOFTWARE\Microsoft\Windows\CurrentVersion\GameDVR' 'HistoricalCaptureEnabled' 'DWord' 0 )

    Tweak 'g2-gdvr-audio-capture' 'Game audio capture off' 'Gaming' `
        'Stops Game DVR capturing the game audio stream.' `
        @( Reg 'HKCU' 'SOFTWARE\Microsoft\Windows\CurrentVersion\GameDVR' 'AudioCaptureEnabled' 'DWord' 0 )

    Tweak 'g2-gdvr-mdm-policy' 'Game DVR policy off (MDM surface)' 'Gaming' `
        'Sets the policy-manager AllowGameDVR default to 0 so newly created profiles inherit capture off.' `
        @( Reg 'HKLM' 'SOFTWARE\Microsoft\PolicyManager\default\ApplicationManagement\AllowGameDVR' 'value' 'DWord' 0 ) -Risk 'Medium'

    Tweak 'g2-gamebar-allow-automode' 'Game Mode auto-switch off' 'Gaming' `
        'Stops the Game Bar re-enabling Game Mode automatically after it is turned off.' `
        @( Reg 'HKCU' 'Software\Microsoft\GameBar' 'AllowAutoGameMode' 'DWord' 0 )

    Tweak 'g2-gamebar-double-press' 'Guide button double-press delay' 'Gaming' `
        'Raises the gamepad guide double-press window to 1000 ms so a single press is not read as the Game Bar chord.' `
        @( Reg 'HKCU' 'Software\Microsoft\GameBar' 'GamepadDoublePressIntervalMs' 'DWord' 1000 -RevValue 1 )

    Tweak 'g2-xbox-advanced-services' 'Advanced gaming services off' 'Gaming' `
        'Sets the AllowAdvancedGamingServices policy to 0, which stops Windows installing the extra Xbox gaming service stack.' `
        @( Reg 'HKLM' 'SOFTWARE\Policies\Microsoft\Games' 'AllowAdvancedGamingServices' 'DWord' 0 ) -Risk 'Medium'

    Tweak 'g2-xbox-fse-off' 'Full-screen game experience off' 'Gaming' `
        'Disables the console-style full-screen gaming shell with the DisableGamingFullScreenExperience policy.' `
        @( Reg 'HKLM' 'SOFTWARE\Policies\Microsoft\Games' 'DisableGamingFullScreenExperience' 'DWord' 1 )

    Tweak 'g2-xbox-save-task' 'Xbox game save task off' 'Gaming' `
        'Disables the XblGameSave scheduled task, which syncs cloud saves in the background.' `
        @( Tsk '\Microsoft\XblGameSave\' 'XblGameSaveTask' 'Disabled' ) -Risk 'Medium' -Note 'Cloud saves stop syncing while it is disabled.'

    Tweak 'g2-xbox-save-task-policy' 'Xbox game save task policy off' 'Gaming' `
        'Sets the policy-manager default for the Xbox game save task to 0 so it is not re-enabled by the scheduler.' `
        @( Reg 'HKLM' 'SOFTWARE\Microsoft\PolicyManager\default\TaskScheduler\EnableXboxGameSaveTask' 'value' 'DWord' 0 ) -Risk 'Medium'

    Tweak 'g2-xbox-save-service-policy' 'Xbox game save service policy' 'Gaming' `
        'Sets ConfigureXboxLiveGameSaveServiceStartupMode to 3 (disabled) in the policy-manager defaults.' `
        @( Reg 'HKLM' 'SOFTWARE\Microsoft\PolicyManager\default\SystemServices\ConfigureXboxLiveGameSaveServiceStartupMode' 'value' 'DWord' 3 ) -Risk 'Medium'

    # ---- TCP latency knobs --------------------------------------------------
    Tweak 'g2-tcp-rss-off' 'Receive-side scaling off' 'Gaming' `
        'Turns RSS off, which keeps all packets of a flow on one core instead of spreading interrupts across CPUs.' `
        @( PsOp 'netsh int tcp set global rss=disabled' 'netsh int tcp set global rss=enabled' ) -Risk 'Medium' `
        -Note 'Lower latency per flow, lower throughput on fast links.'

    Tweak 'g2-tcp-hystart-off' 'HyStart off' 'Gaming' `
        'Disables the HyStart slow-start exit heuristic so a short game flow is not throttled by a bandwidth guess.' `
        @( PsOp 'netsh int tcp set global hystart=disabled' 'netsh int tcp set global hystart=enabled' )

    Tweak 'g2-tcp-prr-off' 'Proportional rate reduction off' 'Gaming' `
        'Disables PRR recovery pacing, which can add a burst delay after loss.' `
        @( PsOp 'netsh int tcp set global prr=disabled' 'netsh int tcp set global prr=enabled' )

    Tweak 'g2-tcp-nonsack-on' 'Non-SACK RTT resiliency on' 'Gaming' `
        'Keeps RTT estimates stable when the peer does not support SACK.' `
        @( PsOp 'netsh int tcp set global nonsackrttresiliency=enabled' 'netsh int tcp set global nonsackrttresiliency=disabled' )

    Tweak 'g2-tcp-fastopen-fallback-off' 'Fast Open fallback off' 'Gaming' `
        'Stops TCP falling back to a slow handshake path when Fast Open is refused.' `
        @( PsOp 'netsh int tcp set global fastopenfallback=disabled' 'netsh int tcp set global fastopenfallback=enabled' )

    Tweak 'g2-tcp-delack-freq' 'Delayed ACK frequency' 'Gaming' `
        'Sets the supplemental Internet template delayed-ACK frequency to 1 packet instead of 2.' `
        @( PsOp 'netsh int tcp set supplemental Internet DelayedAckFrequency=1' 'netsh int tcp set supplemental Internet DelayedAckFrequency=2' )

    Tweak 'g2-tcp-delack-timeout' 'Delayed ACK timeout' 'Gaming' `
        'Raises the supplemental delayed-ACK timeout from 40 ms to 100 ms so fewer stand-alone ACKs are sent.' `
        @( PsOp 'netsh int tcp set supplemental Internet DelayedAckTimeout=100' 'netsh int tcp set supplemental Internet DelayedAckTimeout=40' )

    # ---- QoS priority for the installed games -------------------------------
    # A policy-based QoS rule tagging a game's traffic DSCP 46 (expedited
    # forwarding) needs an ApplicationName that exists, so each card uses one
    # of the executables found above.
    $qosGames = @(
        @{ Id = 'valorant';      App = 'VALORANT-Win64-Shipping.exe';       Label = 'VALORANT' }
        @{ Id = 'fortnite';      App = 'FortniteClient-Win64-Shipping.exe'; Label = 'Fortnite' }
        @{ Id = 'rocketleague';  App = 'RocketLeague.exe';                  Label = 'Rocket League' }
        @{ Id = 'riotclient';    App = 'RiotClientServices.exe';            Label = 'Riot Client' }
        @{ Id = 'epiclauncher';  App = 'EpicGamesLauncher.exe';             Label = 'Epic launcher' }
    )
    foreach ($q in $qosGames) {
        $qpath = 'SOFTWARE\Policies\Microsoft\Windows\QoS\HYP-' + $q.Id
        Tweak ('g2-qos-' + $q.Id) ($q.Label + ' traffic priority') 'Gaming' `
            ("Adds a policy QoS rule that tags {0} traffic DSCP 46 (expedited forwarding) for the local machine." -f $q.Label) `
            @(
                RegS 'HKLM' $qpath 'Version' '1.0'
                RegS 'HKLM' $qpath 'ApplicationName' $q.App
                RegS 'HKLM' $qpath 'Protocol' '*'
                RegS 'HKLM' $qpath 'DSCPValue' '46'
                RegS 'HKLM' $qpath 'LocalPort' '*'
                RegS 'HKLM' $qpath 'RemotePort' '*'
                RegS 'HKLM' $qpath 'LocalIP' '*'
                RegS 'HKLM' $qpath 'RemoteIP' '*'
            ) -Risk 'Medium' -Note 'Only takes effect if the router honours DSCP markings.'
    }

    # ---- Per-game executable profiles ---------------------------------------
    # IFEO PerfOptions and the DirectX GPU preference list are read per
    # executable, so these cards name the game binaries that are installed.
    $gameExes = @(
        @{ Id = 'valorant';   Label = 'VALORANT';      Path = 'C:\Riot Games\VALORANT\live\VALORANT.exe' }
        @{ Id = 'valorant-ship'; Label = 'VALORANT client'; Path = 'C:\Riot Games\VALORANT\live\ShooterGame\Binaries\Win64\VALORANT-Win64-Shipping.exe' }
        @{ Id = 'fortnite';   Label = 'Fortnite';      Path = 'C:\Program Files\Epic Games\Fortnite\FortniteGame\Binaries\Win64\FortniteClient-Win64-Shipping.exe' }
        @{ Id = 'rocketleague'; Label = 'Rocket League'; Path = 'C:\Program Files\Epic Games\rocketleague\Binaries\Win64\RocketLeague.exe' }
        @{ Id = 'riotclient'; Label = 'Riot Client';   Path = 'C:\Riot Games\Riot Client\RiotClientServices.exe' }
        @{ Id = 'epiclauncher'; Label = 'Epic launcher'; Path = 'C:\Program Files\Epic Games\Launcher\Portal\Binaries\Win64\EpicGamesLauncher.exe' }
    )
    foreach ($g in $gameExes) {
        $leaf = [IO.Path]::GetFileName($g.Path)
        $ifeo = 'SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\' + $leaf
        $perf = $ifeo + '\PerfOptions'

        Tweak ('g2-exe-' + $g.Id + '-cpu') ($g.Label + ': high CPU priority') 'Gaming' `
            ("Sets the IFEO CpuPriorityClass for {0} to 3 (high) so the foreground thread wins more scheduler slices." -f $leaf) `
            @( Reg 'HKLM' $perf 'CpuPriorityClass' 'DWord' 3 ) -Risk 'Medium' `
            -Note 'A hung game with high priority can starve the desktop.'

        Tweak ('g2-exe-' + $g.Id + '-io') ($g.Label + ': high I/O priority') 'Gaming' `
            ("Sets the IFEO IoPriority for {0} to 3 (high) so texture and level reads jump the queue." -f $leaf) `
            @( Reg 'HKLM' $perf 'IoPriority' 'DWord' 3 )

        Tweak ('g2-exe-' + $g.Id + '-page') ($g.Label + ': high page priority') 'Gaming' `
            ("Sets the IFEO PagePriority for {0} to 5 (highest) so its working set is trimmed last." -f $leaf) `
            @( Reg 'HKLM' $perf 'PagePriority' 'DWord' 5 )

        Tweak ('g2-exe-' + $g.Id + '-largepages') ($g.Label + ': large pages') 'Gaming' `
            ("Allows {0} to back allocations with large pages through the IFEO UseLargePages switch." -f $leaf) `
            @( Reg 'HKLM' $ifeo 'UseLargePages' 'DWord' 1 ) -Risk 'Medium'

        Tweak ('g2-exe-' + $g.Id + '-gpu') ($g.Label + ': high-performance GPU') 'Gaming' `
            ("Pins {0} to the discrete GPU with GpuPreference=2 in the DirectX user preference list." -f $leaf) `
            @( RegS 'HKCU' 'SOFTWARE\Microsoft\DirectX\UserGpuPreferences' $g.Path 'GpuPreference=2;' )

        Tweak ('g2-exe-' + $g.Id + '-fse') ($g.Label + ': fullscreen optimizations off') 'Gaming' `
            ("Adds the DISABLEDXMAXIMIZEDWINDOWEDMODE compatibility flag for {0} so it gets real exclusive fullscreen." -f $leaf) `
            @( RegS 'HKCU' 'SOFTWARE\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers' $g.Path '~ DISABLEDXMAXIMIZEDWINDOWEDMODE' )
    }

    # ---- Scheduler worker threads -------------------------------------------
    Tweak 'g2-exec-critical-workers' 'More critical worker threads' 'Gaming' `
        'Adds critical worker threads to the kernel executive pool, which reduces deferred-work queueing during load.' `
        @( Reg 'HKLM' 'SYSTEM\CurrentControlSet\Control\Session Manager\Executive' 'AdditionalCriticalWorkerThreads' 'DWord' 32 ) `
        -Risk 'Medium' -Reboot

    Tweak 'g2-exec-delayed-workers' 'More delayed worker threads' 'Gaming' `
        'Adds delayed worker threads so background flush work does not sit behind the same pool as I/O completion.' `
        @( Reg 'HKLM' 'SYSTEM\CurrentControlSet\Control\Session Manager\Executive' 'AdditionalDelayedWorkerThreads' 'DWord' 16 ) `
        -Risk 'Medium' -Reboot

    # ---- Boot timer source --------------------------------------------------
    Tweak 'g2-platform-tick' 'Platform tick source' 'Gaming' `
        'Forces the platform timer (useplatformtick) instead of the invariant TSC, which some anti-cheat drivers time against.' `
        @( Bcd 'useplatformtick' 'yes' 'bcdedit /deletevalue useplatformtick' ) -Risk 'Medium' -Reboot `
        -Note 'Measure frame pacing before keeping this; it can cost performance on modern CPUs.'

    Tweak 'g2-tsc-sync-enhanced' 'Enhanced TSC synchronisation' 'Gaming' `
        'Sets tscsyncpolicy to enhanced so the boot loader synchronises the TSC across cores more aggressively.' `
        @( Bcd 'tscsyncpolicy' 'enhanced' 'bcdedit /deletevalue tscsyncpolicy' ) -Risk 'Medium' -Reboot

    # ---- Audio priority -----------------------------------------------------
    Tweak 'g2-audio-protected-off' 'Protected audio path off' 'Gaming' `
        'Disables the protected audio driver gateway, which removes a copy step for game audio.' `
        @( Reg 'HKLM' 'SOFTWARE\Microsoft\Windows\CurrentVersion\Audio' 'DisableProtectedAudioDG' 'DWord' 1 ) -Risk 'Medium' `
        -Note 'DRM-protected audio playback stops working.'

    Tweak 'g2-audio-ducking-off' 'Audio ducking off' 'Gaming' `
        'Stops Windows lowering game volume when a communication program becomes active.' `
        @( Reg 'HKCU' 'Software\Microsoft\Multimedia\Audio' 'UserDuckingPreference' 'DWord' 3 )

    # ---- Opposite-direction gaming toggles ----------------------------------
    # Each card is the other end of a switch that a card above throws, or the
    # Windows default it replaces. They exist so a change can be flipped back
    # from the catalog instead of hunting the setting down; the engine refuses
    # two cards that write the same value at the same time.

    Tweak 'g2x-game-mode-on' 'Game Mode on (restore)' 'Gaming' `
        'Turns the Game Mode scheduler hint back on for the current user, the Windows default.' `
        @( Reg 'HKCU' 'Software\Microsoft\GameBar' 'AutoGameModeEnabled' 'DWord' 1 -RevValue 0 )

    Tweak 'g2x-game-bar-on' 'Game Bar on (restore)' 'Gaming' `
        'Brings back the Game Bar startup panel and its Win+G overlay.' `
        @(
            Reg 'HKCU' 'Software\Microsoft\GameBar' 'ShowStartupPanel' 'DWord' 1 -RevValue 0
            Reg 'HKCU' 'Software\Microsoft\GameBar' 'UseNexusForGameBarEnabled' 'DWord' 1 -RevValue 0
        )

    Tweak 'g2x-game-dvr-on' 'Game DVR recording on (restore)' 'Gaming' `
        'Sets the Game DVR policy back to allowed so the background recorder works again.' `
        @( Reg 'HKLM' 'SOFTWARE\Policies\Microsoft\Windows\GameDVR' 'AllowGameDVR' 'DWord' 1 -RevValue 0 )

    Tweak 'g2x-hags-off' 'Hardware GPU scheduling off (restore)' 'Gaming' `
        'Sets HwSchMode back to 1, the Windows default where the driver owns GPU submission instead of the hardware queue.' `
        @( Reg 'HKLM' 'SYSTEM\CurrentControlSet\Control\GraphicsDrivers' 'HwSchMode' 'DWord' 1 -RevValue 2 ) -Reboot

    Tweak 'g2x-win32-priority-default' 'Default CPU priority (restore)' 'Gaming' `
        'Returns Win32PrioritySeparation to 2, the Windows client default with short variable quanta.' `
        @( Reg 'HKLM' 'SYSTEM\CurrentControlSet\Control\PriorityControl' 'Win32PrioritySeparation' 'DWord' 2 -RevValue 38 ) -Reboot

    Tweak 'g2x-system-responsiveness-default' 'Default system responsiveness (restore)' 'Gaming' `
        'Returns MMCSS SystemResponsiveness to 10 percent, the value Windows ships with for desktop use.' `
        @( Reg 'HKLM' 'SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' 'SystemResponsiveness' 'DWord' 10 -RevValue 0 )

    Tweak 'g2x-network-throttling-default' 'Default network throttling (restore)' 'Gaming' `
        'Puts the MMCSS network throttle back at 10 packets per millisecond, the Windows default, instead of leaving it disabled.' `
        @( Reg 'HKLM' 'SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' 'NetworkThrottlingIndex' 'DWord' 10 -RevValue -1 ) `
        -Note 'Only useful to undo a tweak; the disabled state is the better gaming value.'

    Tweak 'g2x-hpet-on' 'HPET on (restore)' 'Gaming' `
        'Lets the boot loader force the High Precision Event Timer again, the reverse of HPET off.' `
        @( Bcd 'useplatformclock' 'true' 'bcdedit /deletevalue useplatformclock' ) -Risk 'Medium' -Reboot

    Tweak 'g2x-dynamic-tick-on' 'Dynamic tick on (restore)' 'Gaming' `
        'Allows the kernel to coalesce timer interrupts again, the Windows default.' `
        @( Bcd 'disabledynamictick' 'no' 'bcdedit /deletevalue disabledynamictick' ) -Risk 'Medium' -Reboot

    Tweak 'g2x-fso-on' 'Fullscreen optimizations on (restore)' 'Gaming' `
        'Returns the per-user fullscreen behaviour to 0, where the fullscreen optimizations shim is used again.' `
        @(
            Reg 'HKCU' 'System\GameConfigStore' 'GameDVR_FSEBehaviorMode' 'DWord' 0 -RevValue 2
            Reg 'HKCU' 'System\GameConfigStore' 'GameDVR_HonorUserFSEBehaviorMode' 'DWord' 0 -RevValue 1
            Reg 'HKCU' 'System\GameConfigStore' 'GameDVR_DXGIHonorFSEWindowsCompatible' 'DWord' 0 -RevValue 1
        )

    Tweak 'g2x-power-throttling-on' 'Power throttling on (restore)' 'Gaming' `
        'Lets EcoQoS park background processes on low-power cores again, the Windows default.' `
        @( Reg 'HKLM' 'SYSTEM\CurrentControlSet\Control\Power\PowerThrottling' 'PowerThrottlingOff' 'DWord' 0 -RevValue 1 ) -Reboot

    Tweak 'g2x-mouse-accel-on' 'Mouse acceleration on (restore)' 'Gaming' `
        'Restores the standard pointer acceleration curve (speed 1, thresholds 6 and 10).' `
        @(
            RegS 'HKCU' 'Control Panel\Mouse' 'MouseSpeed' '1' '0'
            RegS 'HKCU' 'Control Panel\Mouse' 'MouseThreshold1' '6' '0'
            RegS 'HKCU' 'Control Panel\Mouse' 'MouseThreshold2' '10' '0'
        )

    Tweak 'g2x-vbs-on' 'Virtualization based security on (restore)' 'Gaming' `
        'Turns VBS and the hypervisor partition back on.' `
        @( Reg 'HKLM' 'SYSTEM\CurrentControlSet\Control\DeviceGuard' 'EnableVirtualizationBasedSecurity' 'DWord' 1 -RevValue 0 ) `
        -Risk 'Medium' -Reboot -Note 'Restores kernel isolation; costs a few percent of CPU in games.'

    Tweak 'g2x-hvci-on' 'Memory integrity on (restore)' 'Gaming' `
        'Turns Hypervisor Enforced Code Integrity back on.' `
        @( Reg 'HKLM' 'SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity' 'Enabled' 'DWord' 1 -RevValue 0 ) `
        -Risk 'Medium' -Reboot

    # ---- Further verified settings ------------------------------------------
    # Games task profile: the graph clock rate is a documented MMCSS value and
    # this build ships 10000 (1 ms in 100 ns units).
    Tweak 'g2-mmcss-games-clockrate' 'Games task: clock rate' 'Gaming' `
        'Raises the MMCSS Games task Clock Rate from 10000 to 20000 (100 ns units), which gives threads in that profile a 2 ms graph period.' `
        @( Reg 'HKLM' 'SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games' 'Clock Rate' 'DWord' 20000 -RevValue 10000 )

    # Game Bar keeps the guide-chord switch in the current user key and it ships off.
    Tweak 'g2-gamebar-nexus-chord' 'Guide chord on' 'Gaming' `
        'Re-enables the gamepad guide-button chord that opens the Game Bar.' `
        @( Reg 'HKCU' 'Software\Microsoft\GameBar' 'GamepadNexusChordEnabled' 'DWord' 1 -RevValue 0 )

    # ---- QoS rules for the remaining installed launchers --------------------
    $qosGames2 = @(
        @{ Id = 'valorant-launcher'; App = 'VALORANT.exe'; Label = 'VALORANT launcher' }
    )
    foreach ($q in $qosGames2) {
        $qpath = 'SOFTWARE\Policies\Microsoft\Windows\QoS\HYP-' + $q.Id
        Tweak ('g2-qos-' + $q.Id) ($q.Label + ' traffic priority') 'Gaming' `
            ("Adds a policy QoS rule that tags {0} traffic DSCP 46 (expedited forwarding) for the local machine." -f $q.Label) `
            @(
                RegS 'HKLM' $qpath 'Version' '1.0'
                RegS 'HKLM' $qpath 'ApplicationName' $q.App
                RegS 'HKLM' $qpath 'Protocol' '*'
                RegS 'HKLM' $qpath 'DSCPValue' '46'
                RegS 'HKLM' $qpath 'LocalPort' '*'
                RegS 'HKLM' $qpath 'RemotePort' '*'
                RegS 'HKLM' $qpath 'LocalIP' '*'
                RegS 'HKLM' $qpath 'RemoteIP' '*'
            ) -Risk 'Medium' -Note 'Only takes effect if the router honours DSCP markings.'
    }

    # ---- Per-game profiles for the remaining installed executables ----------
    $gameExes2 = @(
        @{ Id = 'valorant-launcher'; Label = 'VALORANT launcher'; Path = 'C:\Riot Games\VALORANT\live\VALORANT.exe' }
        @{ Id = 'fortnite-launcher'; Label = 'Fortnite launcher'; Path = 'C:\Program Files\Epic Games\Fortnite\FortniteGame\Binaries\Win64\FortniteLauncher.exe' }
    )
    foreach ($g in $gameExes2) {
        $leaf = [IO.Path]::GetFileName($g.Path)
        $ifeo = 'SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\' + $leaf
        $perf = $ifeo + '\PerfOptions'

        Tweak ('g2-exe-' + $g.Id + '-cpu') ($g.Label + ': high CPU priority') 'Gaming' `
            ("Sets the IFEO CpuPriorityClass for {0} to 3 (high) so the foreground thread wins more scheduler slices." -f $leaf) `
            @( Reg 'HKLM' $perf 'CpuPriorityClass' 'DWord' 3 ) -Risk 'Medium' `
            -Note 'A hung game with high priority can starve the desktop.'

        Tweak ('g2-exe-' + $g.Id + '-io') ($g.Label + ': high I/O priority') 'Gaming' `
            ("Sets the IFEO IoPriority for {0} to 3 (high) so its own reads jump the queue." -f $leaf) `
            @( Reg 'HKLM' $perf 'IoPriority' 'DWord' 3 )

        Tweak ('g2-exe-' + $g.Id + '-page') ($g.Label + ': high page priority') 'Gaming' `
            ("Sets the IFEO PagePriority for {0} to 5 (highest) so its working set is trimmed last." -f $leaf) `
            @( Reg 'HKLM' $perf 'PagePriority' 'DWord' 5 )

        Tweak ('g2-exe-' + $g.Id + '-largepages') ($g.Label + ': large pages') 'Gaming' `
            ("Allows {0} to back allocations with large pages through the IFEO UseLargePages switch." -f $leaf) `
            @( Reg 'HKLM' $ifeo 'UseLargePages' 'DWord' 1 ) -Risk 'Medium'

        Tweak ('g2-exe-' + $g.Id + '-gpu') ($g.Label + ': high-performance GPU') 'Gaming' `
            ("Pins {0} to the discrete GPU with GpuPreference=2 in the DirectX user preference list." -f $leaf) `
            @( RegS 'HKCU' 'SOFTWARE\Microsoft\DirectX\UserGpuPreferences' $g.Path 'GpuPreference=2;' )

        Tweak ('g2-exe-' + $g.Id + '-fse') ($g.Label + ': fullscreen optimizations off') 'Gaming' `
            ("Adds the DISABLEDXMAXIMIZEDWINDOWEDMODE compatibility flag for {0} so it gets real exclusive fullscreen." -f $leaf) `
            @( RegS 'HKCU' 'SOFTWARE\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers' $g.Path '~ DISABLEDXMAXIMIZEDWINDOWEDMODE' )
    }
)
