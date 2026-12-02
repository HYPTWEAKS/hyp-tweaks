"""Rebuild installer/payload.zip from the workspace app files."""
import os
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "installer", "payload.zip")


def main():
    files = []
    for dirpath, _, names in os.walk(os.path.join(ROOT, "app")):
        for n in sorted(names):
            files.append(os.path.relpath(os.path.join(dirpath, n), ROOT))
    files += ["HYP Tweaks.cmd", "README.md", "HYP Tweaks.ico"]

    with zipfile.ZipFile(OUT, "w", zipfile.ZIP_DEFLATED) as z:
        for rel in files:
            z.write(os.path.join(ROOT, rel), rel.replace(os.sep, "/"))
    print("payload entries:", len(files), "bytes:", os.path.getsize(OUT))


if __name__ == "__main__":
    main()
