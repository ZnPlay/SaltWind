"""Repeat the original strafing test with a fixed aim reference in the collision capsule.

Usage: python3 zone_tracking.py /path/to/godot /path/to/Saltwind.pck output.csv
Use the Godot 4.8 Standard editor binary as the first argument. The temporary
script and the CSV are external to the release PCK. No changes to the game.
"""
import argparse
from pathlib import Path
import subprocess
import tempfile


def create_control():
    source = Path(__file__).resolve().parent.parent / "v10" / "tracking.gd"
    text = source.read_text(encoding="utf-8")
    old = (
        "var bone := target.model.get_bone_global_pose(OperatorRig.Joint.HEAD)\n"
        "\t\thistory.push_front(target.model.to_global(bone.origin))"
    )
    if text.count(old) != 1:
        raise ValueError("The original tracking probe changed. Check its aim reference.")
    return text.replace(old, "history.push_front(target.zones.head.global_position)")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("editor")
    parser.add_argument("pack", type=Path)
    parser.add_argument("csv", type=Path)
    args = parser.parse_args()
    if args.csv.exists():
        parser.error("Pick an unused CSV output path.")
    with tempfile.TemporaryDirectory() as folder:
        script = Path(folder) / "control.gd"
        script.write_text(create_control(), encoding="utf-8")
        subprocess.run([
            args.editor, "--headless", "--main-pack", str(args.pack.resolve()),
            "--fixed-fps", "60", "--script", str(script), "--", str(args.csv.resolve()),
        ], check=True)
