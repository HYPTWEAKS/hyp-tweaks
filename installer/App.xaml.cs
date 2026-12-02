using System;
using System.IO;
using System.Windows;

namespace HypInstaller;

public partial class App : System.Windows.Application
{
    protected override void OnStartup(StartupEventArgs e)
    {
        base.OnStartup(e);

        var args = e.Args;
        bool silent = false;
        string target = null;
        for (int i = 0; i < args.Length; i++)
        {
            if (args[i].Equals("/S", StringComparison.OrdinalIgnoreCase) ||
                args[i].Equals("/silent", StringComparison.OrdinalIgnoreCase) ||
                args[i].Equals("--silent", StringComparison.OrdinalIgnoreCase))
            {
                silent = true;
            }
            else if (args[i].Equals("/D", StringComparison.OrdinalIgnoreCase) && i + 1 < args.Length)
            {
                // A caller that passes the path through a process argument list has to
                // quote it when it contains spaces, so strip the quotes here.
                target = args[++i].Trim('"');
            }
        }

        if (silent)
        {
            if (string.IsNullOrWhiteSpace(target))
                target = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Programs", "HYP Tweaks");

            try
            {
                HypInstaller.MainWindow.DoInstall(target, (_, __) => { });
                HypInstaller.MainWindow.CreateShortcuts(target);
                HypInstaller.MainWindow.RegisterUninstall(target);
                Shutdown(0);
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine(ex);
                Shutdown(1);
            }
            return;
        }

        var window = new MainWindow();
        window.Show();
    }
}