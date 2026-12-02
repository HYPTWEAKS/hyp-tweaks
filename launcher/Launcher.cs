using System;
using System.Diagnostics;
using System.IO;
using System.Windows.Forms;

[assembly: System.Reflection.AssemblyTitle("HYP Tweaks")]
[assembly: System.Reflection.AssemblyProduct("HYP Tweaks")]
[assembly: System.Reflection.AssemblyDescription("HYP Tweaks - Windows 10 / 11 optimizer")]
[assembly: System.Reflection.AssemblyCompany("HYP")]

namespace HypTweaks
{
    /// <summary>
    /// HYP Tweaks.exe - the app's entry point. The manifest asks for administrator
    /// rights, then this starts the WPF app (app\HYPTweaks.ps1) inside a hidden
    /// PowerShell host, so the user sees one app and no console window.
    /// </summary>
    internal static class Program
    {
        [STAThread]
        private static int Main()
        {
            string dir = AppDomain.CurrentDomain.BaseDirectory;
            string script = Path.Combine(dir, "app", "HYPTweaks.ps1");

            if (!File.Exists(script))
            {
                MessageBox.Show(
                    "HYP Tweaks: app\\HYPTweaks.ps1 is missing.\r\nMake sure the whole folder was installed together.",
                    "HYP Tweaks", MessageBoxButtons.OK, MessageBoxIcon.Error);
                return 1;
            }

            string shell = Path.Combine(
                Environment.GetFolderPath(Environment.SpecialFolder.System),
                "WindowsPowerShell", "v1.0", "powershell.exe");
            if (!File.Exists(shell)) { shell = "powershell.exe"; }

            var start = new ProcessStartInfo
            {
                FileName = shell,
                Arguments = "-NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File \"" + script + "\"",
                WorkingDirectory = dir,
                UseShellExecute = false,
                CreateNoWindow = true,
                WindowStyle = ProcessWindowStyle.Hidden,
            };

            try
            {
                using (Process app = Process.Start(start))
                {
                    if (app == null) { return 2; }
                    app.WaitForExit();
                    return app.ExitCode;
                }
            }
            catch (Exception ex)
            {
                MessageBox.Show(
                    "HYP Tweaks could not start:\r\n" + ex.Message,
                    "HYP Tweaks", MessageBoxButtons.OK, MessageBoxIcon.Error);
                return 2;
            }
        }
    }
}
