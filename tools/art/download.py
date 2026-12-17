"""Optional, one-time download of the CC0 originals for tools/build_surfaces.gd."""
import argparse
import hashlib
import json
from pathlib import Path
import urllib.request


def main():
    args = argparse.ArgumentParser(description=__doc__)
    args.add_argument("directory", type=Path, help="Destination outside the game project")
    dest = args.parse_args().directory.resolve()
    if Path(__file__).resolve().parents[2] in [dest, *dest.parents]:
        args.error("Use a directory outside the Godot project.")
    scans = json.loads(Path(__file__).with_name("scans.json").read_text())
    for relative, info in scans.items():
        path = (dest / relative).resolve()
        if dest not in path.parents or not info["url"].startswith("https://dl.polyhaven.org/"):
            raise ValueError(relative)
        if path.exists():
            raw = path.read_bytes()
        else:
            request = urllib.request.Request(info["url"], headers={
                "User-Agent": "Saltwind/0.8 (art rebuild, github.com/ZnPlay/saltwind)"
            })
            with urllib.request.urlopen(request, timeout=90) as response:
                raw = response.read()
        if hashlib.sha256(raw).hexdigest() != info["sha256"]:
            raise ValueError(f"Unexpected SHA-256 for {relative}")
        if not path.exists():
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(raw)
        print("Verified", relative)


if __name__ == "__main__":
    main()
