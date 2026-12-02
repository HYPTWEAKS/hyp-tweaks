"""Build HYP Tweaks.exe - the app's native entry point - from Launcher.cs.

Uses the C# compiler that ships with Windows (.NET Framework 4.x), so the build
needs no SDK and the resulting exe needs no runtime beyond what Windows has.
"""
import os
import shutil
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
OUT = os.path.join(ROOT, "HYP Tweaks.exe")


def find_csc():
    windir = os.environ.get("WINDIR", r"C:\Windows")
    for framework in ("Framework64", "Framework"):
        path = os.path.join(windir, "Microsoft.NET", framework, "v4.0.30319", "csc.exe")
        if os.path.isfile(path):
            return path
    return None


def main():
    csc = find_csc()
    if not csc:
        print("csc.exe not found - .NET Framework 4.x is required to build the launcher.")
        return 1

    # the icon is copied next to Launcher.cs so no path contains a space
    shutil.copyfile(os.path.join(ROOT, "HYP Tweaks.ico"), os.path.join(HERE, "app.ico"))

    cmd = [
        csc,
        "/nologo",
        "/target:winexe",
        "/platform:anycpu",
        "/optimize+",
        "/win32icon:app.ico",
        "/win32manifest:launcher.manifest",
        "/r:System.Windows.Forms.dll",
        "/r:System.Drawing.dll",
        "/out:" + OUT,
        os.path.join(HERE, "Launcher.cs"),
    ]
    result = subprocess.run(cmd, cwd=HERE)
    if result.returncode != 0:
        print("launcher build failed")
        return result.returncode
    print("built", OUT, os.path.getsize(OUT), "bytes")
    return 0


if __name__ == "__main__":
    sys.exit(main())
