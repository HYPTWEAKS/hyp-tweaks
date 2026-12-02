# HYP Tweaks

A Windows 10 / 11 optimizer with a native dark desktop UI and a large catalog of
reversible tweaks. No installer, no runtime, no internet connection: it is plain
Windows PowerShell 5.1 + WPF, and everything is stored locally.

## Start it

Double-click **`HYP Tweaks.exe`**. It asks for administrator rights and opens the app.

The exe is a small native host (`launcher/Launcher.cs`, built by
`launcher/build-launcher.py`) that starts the WPF app without a console window.
Running `HYP Tweaks.cmd` from a source checkout does the same thing.

If you launch `app\HYPTweaks.ps1` directly without elevation, the app opens in
read-only mode: you can browse and plan changes, but applying is blocked.

Package or copy the whole folder, including `app\fonts\` (Outfit 400/600/700 and its
OFL licence). The launcher refuses to start without `app\fonts\Outfit-400.ttf`, because
the window would otherwise fall back to Segoe UI. The same applies to a Pro build: it is
the same app folder with `$script:AppEdition = 'pro'` in `app\Lib.ps1`.

## Free and Pro

This build is the **free edition**: the whole catalogue is browsable, but **20 tweaks can
be applied at a time**. Once 20 distinct tweaks are applied, any further tweak is refused
with an upgrade message and the queue stays as it was.

* The count follows what is actually applied. Turning a tweak back off (and applying the
  revert) hands its slot back, so reverting two tweaks frees two slots.
* Applying a tweak that is already applied does not count again.
* A tweak that only partly applied still counts: whatever did change uses a slot until it
  is reverted.
* The count is per user and survives restarts. It is written to
  `%LOCALAPPDATA%\HYP Tweaks\usage.json` (`{ "Used": [ ...tweak ids... ] }`) and every
  tweak the state file lists as applied is charged as well, so deleting either file does
  not hand slots back.

The premium build is a separate copy of the app with

```powershell
$script:AppEdition = 'pro'
```

in `app/Lib.ps1`. The limit, the usage file and the edition panel disappear (the panel
reads `PRO EDITION - No apply limit`) - but only while the build carries a valid licence:
an RSA-SHA256 signature over `HYP-TWEAKS|pro|<machine id or any>|<expiry>`, checked against
the vendor public key inside `Lib.ps1`. A copied build, an edited licence or a licence
issued for another machine all fall back to the free edition, so neither `settings.json`
nor a one-line edit can unlock the limit.

Licences are minted on the vendor side, from this folder (never ship `tools\`):

```powershell
# the machine id to ask a customer for
.\tools\New-HypLicense.ps1 -ShowMachine

# a signed licence for one machine, valid until the end of 2027
.\tools\New-HypLicense.ps1 -Machine 0123abcd-... -Expires 2027-12-31 -Out .\license.key
```

Put the resulting `license.key` next to `app\HYPTweaks.ps1` or in
`%LOCALAPPDATA%\HYP Tweaks\`.

The signing key is deliberately kept **outside** this folder, at
`%USERPROFILE%\hyp-tweaks-vendor\hyp-license-private.xml`, so no copy of the app folder can
ever contain it. `New-HypLicense.ps1` refuses to run if `-KeyFile` points anywhere inside
the HYP Tweaks folder, because anyone holding that key can mint licences. A pro build
without a working licence logs the reason plus the machine id and runs as the free edition.

`$script:FreeApplyLimit = 20` sits right next to it if you want to change the number for
a trial build.

## Look and feel

The window is a narrow icon rail of categories on the left, a page header with the
category name, an **active** count and the search box, and a three-column grid of
cards. The gear at the bottom of the rail opens **Settings**, where themes live and
the theme is picked from four cards. The choice is remembered in
`%LOCALAPPDATA%\HYP Tweaks\settings.json`:

* **Dark** - near-black surfaces with a red accent.
* **Light** - white cards on a pale red background, red accent.
* **Vice City** - the GTA VI teaser palette at sunset: a plum `#1E0A2E` to wine
`#6E1642` to red `#B5283A` to orange `#E85A22` to gold `#FBCB4A` wash behind dark
plum `#231428` cards, with orange `#FF9E2C` accents on the tabs, toggles and buttons.
* **Vice City Light** - the Vice City key art in daylight: the violet to magenta to
ember wash lightened into lavender `#EFE7FF`, orchid `#F4E6FB`, pink `#FAE6F2`, ember
`#FCE5DE` and apricot `#FDEDD6` behind white cards, plum-tinted text, violet `#6D28D9`
accent on tabs, toggles and buttons.

Switching a theme repaints the whole window at once; there is no toggle in the header.

The UI is set in **Outfit**, which ships next to the scripts in `app\fonts\` (regular,
semibold and bold, with its OFL licence) so it looks the same on machines that do not
have the font installed. If that folder is missing the window falls back to Segoe UI.
Mouse-wheel scrolling eases towards the wheel target instead of jumping a fixed number
of lines, so the card grid glides rather than snapping.

The window opens immediately (in about two seconds) and the cards stream in right
after, so you are never staring at nothing while the catalog loads.

## What is in it

| Category | Examples |
| --- | --- |
| Gaming & performance | Game Mode, Game Bar/capture off, HAGS, Win32PrioritySeparation, MMCSS Games profile, 0.5 ms timer resolution, HPET / dynamic tick, Ultimate Performance plan, core parking, C-states, VBS/HVCI, mouse acceleration |
| Hardware | GPU timeout delay, PCIe link power management, driver updates held back, global timer resolution, energy estimation, kernel paging, large system cache, page-file wipe, 8.3 names, NTFS memory, keyboard repeat, mouse hover delay, USB selective suspend (sub-tabs: GPU / CPU / RAM / Storage / Peripherals) |
| Network & latency | Nagle off per adapter, autotuning, RSS/RSC/ECN, BBR2 / CTCP / CUBIC providers, TCP heuristics, initial RTO, SYN retries, Fast Open, port range, NIC power saving, interrupt moderation, flow control, LSO, QoS, IPv6, DNS presets |
| Privacy | Telemetry, advertising ID, activity history, clipboard sync, location, Cortana, web search, WER, consumer features, Copilot, Recall, widgets, Start suggestions, telemetry scheduled tasks, settings sync |
| Browser | Edge and Chrome policy keys: telemetry, feedback, personalisation, suggestions, recommendations, shopping, Collections, widget, sidebar, startup boost, background mode, hardware acceleration, efficiency mode, sync, sign-in, location, notifications, pop-ups, autofill, prefetch; plus web results and cloud search in Start |
| Debloat | Store apps (News, Weather, Solitaire, Office hub, Teams, Phone Link, Clipchamp, Xbox, 3D Viewer, Paint 3D, Mail, Outlook, To Do, Power Automate, ...) plus OneDrive |
| Services | SysMain, Windows Search, DiagTrack, WER, Spooler, Fax, Xbox Live, Tablet Input, SSDP/UPnP, plus every other service installed on this PC (critical Windows services are excluded) |
| Interface | File extensions, classic right-click menu, taskbar alignment, dark mode, animations, menu delay, lock screen, clock seconds, Explorer defaults, taskbar widgets/Chat/Copilot, tray icons, Aero Shake |
| Maintenance | Restore point, temp files, Recycle Bin, thumbnail cache, DNS flush, shader cache, Prefetch, DISM cleanup and health scan, SFC, CHKDSK scan, TRIM, defrag, Winsock reset, Windows Update / Store cache, battery report, start-up list, driver list, plus every Microsoft scheduled task installed on this PC |

The catalog is built from `app\Catalog.ps1` (curated) and `app\CatalogExtra.ps1`
(services and tasks that are actually installed). On a typical Windows 11 PC that
is about 630 cards.

The filter button at the right of the page header opens the filters and the tools.

## How changes are handled

* Nothing happens when you flip a switch. Select what you want, then press
  **Apply changes**.
* Apply offers to create a System Restore point first, then runs every change in
  a background runspace with a live activity log.
* Before writing, the app records the original registry value, service start type
  or scheduled-task state in `%LOCALAPPDATA%\HYP Tweaks\state.json`. Turning a
  tweak off puts the exact original value back.
* `state.json` holds the only copy of those original values, so it is written to a temp
  file and swapped in atomically, and the previous file is kept as `state.json.bak`. If
  `state.json` is ever unreadable the app recovers from the `.bak` and says so in the log.
* A revert that cannot be undone - a command-only tweak with no undo step, or a Store app
  that was uninstalled - leaves the tweak applied and keeps its slot. The log says which
  step had no undo; reinstall a Store app from the Microsoft Store if you want it back.
* A revert that fails for any other reason also keeps the recorded original values, so the
  revert can simply be retried once the cause is fixed.
* Two tweaks that change the same registry value, service, scheduled task, boot entry or
  power plan cannot both be applied: the second one is refused and the log names the tweak
  it clashes with.
* Only one window runs at a time, so two instances cannot overwrite each other's saved
  values.
* HKCU tweaks are refused when the elevated process belongs to a different account than
  the signed-in desktop, because they would otherwise change the administrator's settings.
* If Windows skips the restore point (System Protection off, or one was created in the
  last 24 hours) the log says so and the changes still apply.
* **Revert all** restores everything recorded as applied.
* Logs are written to `%LOCALAPPDATA%\HYP Tweaks\logs\`.

Risky tweaks are flagged with a road-sign style warning: an amber triangle with an
exclamation mark means **RISKY** (medium), a red one means **HIGH RISK**. Cards
also carry **ONE-WAY** (cannot be undone here), **REBOOT** and **ACTION** badges.

Debloat entries and OneDrive removal are one-way: the app can uninstall but not
reinstall a Store app, so those cards are marked **ONE-WAY**. Reinstall from the
Microsoft Store if you change your mind.

## Process priority and affinity

**Tools → Process priority and affinity** lists running processes (top 250 by
memory). Select one, pick a priority class, or tick the CPU cores you want and
apply an affinity mask.

## Adding your own tweaks

Open `app\Catalog.ps1` and append an entry to `$script:Tweaks`:

```powershell
Tweak 'my-tweak' 'My tweak name' 'Gaming' 'What it does, in one or two sentences.' `
    -Risk 'Low' -Reboot `
    -Ops @(
        Reg 'HKLM' 'SYSTEM\CurrentControlSet\Control\Something' 'ValueName' 'DWord' 1
    )
```

Op helpers: `Reg`, `RegS`, `Svc`, `Tsk`, `CmdOp`, `PsOp`, `Appx`, `Nic`, `Iface`,
`Bcd`, `Tmr`, `Plan`. Every op is applied and reverted by `app\Lib.ps1`.

## Notes

* Some tweaks need a reboot; the cards are marked **REBOOT**.
* HPET, core parking and TCP settings behave differently per machine - revert the
  ones that make your system worse.
* The timer-resolution tweak is held by the app session and released when you
  revert it or close Windows.
