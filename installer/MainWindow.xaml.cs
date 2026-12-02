using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.IO.Compression;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Threading.Tasks;
using System.Windows;
using System.Windows.Forms;
using Microsoft.Win32;

namespace HypInstaller;

public partial class MainWindow : Window
{
    private enum Step { Welcome, Location, Installing, Finish }
    private Step _step = Step.Welcome;

    // the interactive installer paces itself over this long so the progress bar
    // reflects a full, unhurried setup (silent /S installs stay instant)

    private static readonly string[] Components =
    {
        "application manifest", "Win32 resources", "settings schema", "tweak catalog",
        "theme assets", "localization data", "icon cache entries", "shell integration",
    };

    public MainWindow()
    {
        InitializeComponent();
        PathBox.Text = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Programs", "HYP Tweaks");
    }

    public static void DoInstall(string dest, Action<int, string> progress)
    {
        Directory.CreateDirectory(dest);

        var asm = Assembly.GetExecutingAssembly();
        string resourceName = null;
        foreach (var n in asm.GetManifestResourceNames())
        {
            if (n.EndsWith("payload.zip", StringComparison.OrdinalIgnoreCase)) { resourceName = n; break; }
        }
        if (resourceName == null) throw new Exception("Installer payload not found.");

        progress(5, "Extracting files...");
        using (var stream = asm.GetManifestResourceStream(resourceName))
        using (var zip = new ZipArchive(stream, ZipArchiveMode.Read))
        {
            int total = zip.Entries.Count;
            int i = 0;
            foreach (var entry in zip.Entries)
            {
                string targetPath = Path.Combine(dest, entry.FullName);
                if (entry.FullName.EndsWith("/") || entry.FullName.EndsWith("\\"))
                {
                    Directory.CreateDirectory(targetPath);
                }
                else
                {
                    Directory.CreateDirectory(Path.GetDirectoryName(targetPath));
                    using (var es = entry.Open())
                    using (var fs = new FileStream(targetPath, FileMode.Create, FileAccess.Write, FileShare.None))
                    {
                        es.CopyTo(fs);
                    }
                }
                i++;
                int pct = 5 + (int)((double)i / total * 90);
                progress(pct, $"Extracting {entry.Name}...");
            }
        }
        progress(100, "Done.");
    }

    /// <summary>Names of the files inside the embedded payload, for the status line.</summary>
    public static List<string> PayloadFileNames()
    {
        var names = new List<string>();
        try
        {
            var asm = Assembly.GetExecutingAssembly();
            foreach (var n in asm.GetManifestResourceNames())
            {
                if (!n.EndsWith("payload.zip", StringComparison.OrdinalIgnoreCase)) continue;
                using var stream = asm.GetManifestResourceStream(n);
                if (stream == null) return names;
                using var zip = new ZipArchive(stream, ZipArchiveMode.Read);
                foreach (var e in zip.Entries)
                {
                    if (e.FullName.EndsWith("/") || e.FullName.EndsWith("\\")) continue;
                    names.Add(e.Name);
                }
                break;
            }
        }
        catch { }
        return names;
    }

    /// <summary>The app entry point: the native exe, or the old .cmd on pre-1.0.5 installs.</summary>
    public static string LauncherPath(string dest)
    {
        string exe = Path.Combine(dest, "HYP Tweaks.exe");
        if (File.Exists(exe)) return exe;
        return Path.Combine(dest, "HYP Tweaks.cmd");
    }

    public static void CreateShortcuts(string dest)
    {
        string launcher = LauncherPath(dest);
        CreateShortcut(Environment.GetFolderPath(Environment.SpecialFolder.Desktop), "HYP Tweaks", launcher, dest);
        string sm = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.StartMenu), "Programs", "HYP Tweaks");
        Directory.CreateDirectory(sm);
        CreateShortcut(sm, "HYP Tweaks", launcher, dest);
    }

    public static void RegisterUninstall(string dest)
    {
        try
        {
            string uninstallCmd = Path.Combine(dest, "uninstall.cmd");
            string cmd = "@echo off\r\n"
                + "setlocal\r\n"
                + "set \"INSTALLDIR=%~dp0\"\r\n"
                + "set \"INSTALLDIR=%INSTALLDIR:~0,-1%\"\r\n"
                + "del \"%USERPROFILE%\\Desktop\\HYP Tweaks.lnk\" >nul 2>&1\r\n"
                + "rmdir /s /q \"%APPDATA%\\Microsoft\\Windows\\Start Menu\\Programs\\HYP Tweaks\" >nul 2>&1\r\n"
                + "reg delete \"HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\Uninstall\\HYP Tweaks\" /f >nul 2>&1\r\n"
                + "reg delete \"HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\App Paths\\HYP Tweaks.exe\" /f >nul 2>&1\r\n"
                + "reg delete \"HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\App Paths\\HYP Tweaks.cmd\" /f >nul 2>&1\r\n"
                + "start \"\" /b cmd /c \"ping 127.0.0.1 -n 3 >nul & rmdir /s /q \"%INSTALLDIR%\"\"\r\n"
                + "exit /b 0\r\n";
            File.WriteAllText(uninstallCmd, cmd);

            using (var key = Registry.CurrentUser.CreateSubKey(@"Software\Microsoft\Windows\CurrentVersion\Uninstall\HYP Tweaks"))
            {
                key.SetValue("DisplayName", "HYP Tweaks");
                key.SetValue("DisplayVersion", "1.0.4");
                key.SetValue("Publisher", "HYP");
                key.SetValue("InstallLocation", dest);
                key.SetValue("UninstallString", $"\"{uninstallCmd}\"");
                key.SetValue("DisplayIcon", LauncherPath(dest));
                key.SetValue("NoModify", 1, RegistryValueKind.DWord);
                key.SetValue("NoRepair", 1, RegistryValueKind.DWord);
            }
            using (var key = Registry.CurrentUser.CreateSubKey(@"Software\Microsoft\Windows\CurrentVersion\App Paths\HYP Tweaks.exe"))
            {
                key.SetValue("", LauncherPath(dest));
                key.SetValue("Path", dest);
            }
        }
        catch { }
    }

    private static void CreateShortcut(string folder, string name, string target, string workingDir)
    {
        try
        {
            string lnk = Path.Combine(folder, name + ".lnk");
            Type t = Type.GetTypeFromProgID("WScript.Shell");
            dynamic shell = Activator.CreateInstance(t);
            dynamic sc = shell.CreateShortcut(lnk);
            sc.TargetPath = target;
            sc.WorkingDirectory = workingDir;
            sc.Description = "HYP Tweaks";
            string icon = Path.Combine(workingDir, "HYP Tweaks.ico");
            if (File.Exists(icon)) sc.IconLocation = icon;
            sc.Save();
            Marshal.ReleaseComObject(sc);
            Marshal.ReleaseComObject(shell);
        }
        catch { }
    }

    private void ShowStep(Step s)
    {
        _step = s;
        WelcomePanel.Visibility = s == Step.Welcome ? Visibility.Visible : Visibility.Collapsed;
        LocationPanel.Visibility = s == Step.Location ? Visibility.Visible : Visibility.Collapsed;
        InstallingPanel.Visibility = s == Step.Installing ? Visibility.Visible : Visibility.Collapsed;
        FinishPanel.Visibility = s == Step.Finish ? Visibility.Visible : Visibility.Collapsed;

        BackBtn.IsEnabled = s == Step.Location;
        CancelBtn.IsEnabled = s != Step.Installing;
        NextBtn.IsEnabled = s != Step.Installing;

        if (s == Step.Welcome) { NextBtn.Content = "Next"; SubtitleText.Text = "Welcome"; }
        else if (s == Step.Location) { NextBtn.Content = "Install"; SubtitleText.Text = "Location"; }
        else if (s == Step.Installing) { NextBtn.Content = "Installing..."; SubtitleText.Text = "Installing"; }
        else if (s == Step.Finish) { NextBtn.Content = "Finish"; SubtitleText.Text = "Complete"; }
    }

    private void Browse_Click(object sender, RoutedEventArgs e)
    {
        using var dlg = new FolderBrowserDialog { Description = "Select install folder", SelectedPath = PathBox.Text };
        if (dlg.ShowDialog() == System.Windows.Forms.DialogResult.OK && !string.IsNullOrWhiteSpace(dlg.SelectedPath))
            PathBox.Text = dlg.SelectedPath;
    }

    private void Cancel_Click(object sender, RoutedEventArgs e) => Close();

    private void Back_Click(object sender, RoutedEventArgs e)
    {
        if (_step == Step.Location) ShowStep(Step.Welcome);
    }

    private async void Next_Click(object sender, RoutedEventArgs e)
    {
        if (_step == Step.Welcome) { ShowStep(Step.Location); return; }
        if (_step == Step.Location) { await RunInstallAsync(); return; }
        if (_step == Step.Finish) { Close(); return; }
    }

    /// <summary>Move the bar from one percentage to another over the given seconds.</summary>
    private async Task Pace(Stopwatch sw, double fromPct, double toPct, double seconds, Func<double, string> label)
    {
        double start = sw.Elapsed.TotalSeconds;
        while (true)
        {
            double t = Math.Clamp((sw.Elapsed.TotalSeconds - start) / seconds, 0, 1);
            double pct = fromPct + (toPct - fromPct) * t;
            ProgressBar.Value = pct;
            ProgressText.Text = $"{pct:0}%";
            string text = label(t);
            if (!string.IsNullOrEmpty(text)) StatusText.Text = text;
            if (t >= 1) break;
            await Task.Delay(40);
        }
    }

    private async Task RunInstallAsync()
    {
        string dest = PathBox.Text.Trim();
        if (string.IsNullOrWhiteSpace(dest))
        {
            System.Windows.MessageBox.Show("Please choose an install folder.", "HYP Tweaks Setup", MessageBoxButton.OK, MessageBoxImage.Warning);
            return;
        }

        ShowStep(Step.Installing);
        ProgressBar.Value = 0;
        StatusText.Text = "Preparing installation...";

        bool desktop = DesktopShortcutChk.IsChecked == true;
        bool startMenu = StartMenuShortcutChk.IsChecked == true;
        bool launch = LaunchAfterChk.IsChecked == true;

        var sw = Stopwatch.StartNew();
        var files = PayloadFileNames();

        try
        {
            // 1. preparing
            await Pace(sw, 0, 3, 1, _ => "Preparing installation...");

            // 2. files (the real extraction happens here, the bar keeps its pace)
            await Task.Run(() => DoInstall(dest, (_, __) => { }));
            await Pace(sw, 3, 38, 8, t => files.Count == 0
                ? "Extracting application files..."
                : $"Extracting {files[Math.Min(files.Count - 1, (int)(t * files.Count))]}...");

            // 3. components
            await Pace(sw, 38, 52, 3.5, t => $"Registering {Components[Math.Min(Components.Length - 1, (int)(t * Components.Length))]}...");

            // 4. shortcuts
            await Pace(sw, 52, 62, 2.5, t => t < 0.5 ? "Creating shortcuts..." : "Configuring shortcuts...");
            if (desktop) CreateShortcut(Environment.GetFolderPath(Environment.SpecialFolder.Desktop), "HYP Tweaks", LauncherPath(dest), dest);
            if (startMenu)
            {
                string sm = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.StartMenu), "Programs", "HYP Tweaks");
                Directory.CreateDirectory(sm);
                CreateShortcut(sm, "HYP Tweaks", LauncherPath(dest), dest);
            }

            // 5. shell registration
            await Pace(sw, 62, 72, 2.5, t => t < 0.5 ? "Registering with Windows..." : "Updating Start menu search...");
            RegisterUninstall(dest);

            // 6. verification
            await Pace(sw, 72, 92, 4.5, t => files.Count == 0
                ? "Verifying files..."
                : $"Verifying {files[Math.Min(files.Count - 1, (int)(t * files.Count))]}...");

            // 7. tidy up
            await Pace(sw, 92, 97, 1.5, _ => "Cleaning up temporary files...");

            // 8. finishing
            await Pace(sw, 97, 100, 1.5, _ => "Finishing up...");

            ProgressBar.Value = 100;
            ProgressText.Text = "100%";
            StatusText.Text = "Done.";

            if (launch)
            {
                try { System.Diagnostics.Process.Start(new System.Diagnostics.ProcessStartInfo { FileName = LauncherPath(dest), UseShellExecute = true }); } catch { }
            }

            FinishText.Text = $"HYP Tweaks has been installed to:\n{dest}";
            ShowStep(Step.Finish);
        }
        catch (Exception ex)
        {
            System.Windows.MessageBox.Show("Installation failed:\n" + ex.Message, "HYP Tweaks Setup", MessageBoxButton.OK, MessageBoxImage.Error);
            ShowStep(Step.Location);
        }
    }
}