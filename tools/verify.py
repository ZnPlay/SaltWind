"""Build-time helper shared by verify.sh and verify.ps1. Python standard library only."""
import argparse
import hashlib
import json
import os
import plistlib
from pathlib import Path, PurePosixPath
import re
import shutil
import struct
import subprocess
import sys
import tempfile
import zipfile

ROOT = Path(__file__).resolve().parent.parent
BUILD = ROOT / "build"
REPORTS = BUILD / "reports"
GODOT = os.environ.get("GODOT_BIN", "godot")
MAC_RAW = BUILD / "macos" / "SaltWind.zip"
MAC_MAIN = "SaltWind.app/Contents/MacOS/SaltWind"
WIN = BUILD / "windows"
WIN_ZIP = BUILD / "SaltWind-Windows-x64.zip"
MAC_ZIP = BUILD / "SaltWind-macOS-Universal.zip"
SOURCE_ZIP = BUILD / "SaltWind-Source.zip"


def require(condition, message):
    if not condition:
        raise RuntimeError(message)


def godot(label, args, expected=0, timeout=240):
    command = [GODOT, *args]
    print("+", " ".join(str(arg) for arg in command), flush=True)
    call = subprocess.run(command, cwd=ROOT, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                          timeout=timeout, encoding="utf-8", errors="replace")
    output = re.sub(r"\x1b\[[0-9;]*m", "", call.stdout)
    log = REPORTS / (label + ".txt")
    log.write_text(output, encoding="utf-8")
    errors = re.findall(r"^.*(?:\bERROR:|Parse Error:|orphaned nodes|were leaked).*$", output, re.M)
    if call.returncode != expected or errors:
        print(output[-3500:], file=sys.stderr)
        raise RuntimeError(f"{label} exited {call.returncode}, expected {expected}. Check {log}")
    return output


def test_suite(suite, expected=0, cap=None):
    args = ["--headless", "--path", "."]
    args += ["--fixed-fps", "60"] if cap is None else ["--disable-vsync", "--max-fps", str(cap)]
    args += ["--script", "res://tests/run.gd", "--", "--suite=" + suite, "--seed=42001"]
    if suite == "self_timeout":
        args.append("--timeout=1")
    label = suite if cap is None else f"{suite}-{cap}"
    # Give the watchdog in tests/run.gd 30 seconds to report a timeout and exit.
    watchdog = 3600 if suite == "obstruction" else 600
    output = godot(label, args, expected, timeout=watchdog + 30)
    summaries = [line[8:] for line in output.splitlines() if line.startswith("SUMMARY ")]
    require(len(summaries) == 1, f"{label} must emit exactly one SUMMARY")
    result = json.loads(summaries[0])
    require(result["exit"] == expected and result["suite"] == suite, f"Unexpected {label} result")
    if expected == 0:
        require(result["cases"] > 0 and not result["failures"], f"No passing cases in {label}")
    print(f"  {label} cases={result['cases']} exit={expected} ({result['result']})", flush=True)
    return output


def test():
    subprocess.run([sys.executable, "-B", "tests/test_frames.py"], check=True, timeout=30)
    test_suite("smoke")
    for name, code in [("self_fail", 1), ("self_empty", 3), ("invalid", 2), ("self_timeout", 124)]:
        test_suite(name, code)
    test_suite("controller")
    test_suite("field")
    test_suite("weapons")
    test_suite("headshots")
    distances = []
    for cap in (30, 60, 120):
        report = test_suite("movement", cap=cap)
        movement = re.search(rf"MOVE cap={cap}\b.*distance=([\d.]+)m", report)
        require(movement, f"Missing movement report for {cap} FPS")
        distances.append(float(movement[1]))
    require(min(distances) > 0 and max(distances) / min(distances) <= 1.02, "Movement differs by >2%")
    for suite in ("navigation", "obstruction", "bots", "tactics", "rules", "demolition", "hostage", "clock", "rounds", "transitions", "ads", "gloves", "presentation", "feedback", "benchmark"):
        test_suite(suite)


def add(archive, source, name=None):
    path = Path(source)
    name = name or path.as_posix()
    info = zipfile.ZipInfo.from_file(path, name)
    info.create_system = 3
    info.external_attr = (0o100755 if name.endswith((".command", ".sh")) else 0o100644) << 16
    content = path.read_bytes()
    if name.endswith((".cmd", ".ps1")):
        content = content.replace(b"\r\n", b"\n").replace(b"\n", b"\r\n")
    if name.endswith((".command", ".sh")):
        content = content.replace(b"\r\n", b"\n")
    archive.writestr(info, content, compress_type=zipfile.ZIP_DEFLATED, compresslevel=6)


def notice_paths():
    licenses = sorted(Path("assets/licenses").glob("*.txt"))
    return ["assets/SOURCES.csv"] + [file.as_posix() for file in licenses]


def add_notices(archive):
    for name in notice_paths():
        add(archive, name)


def check_zip(path):
    with zipfile.ZipFile(path) as archive:
        require(archive.testzip() is None, f"Bad ZIP checksum in {path.name}")
        files = set(archive.namelist())
        require(len(files) == len(archive.infolist()), "Duplicate archive entries")
        notices = set(notice_paths())
        require("assets/licenses/Godot.txt" in files and notices <= files, "Missing licenses or sources")
        for name in notices:
            require(archive.read(name) == (ROOT / name).read_bytes(), f"Stale notice: {name}")
        if path in (WIN_ZIP, MAC_ZIP):
            if path == WIN_ZIP:
                expected = notices | {"SaltWind.exe", "SaltWind.pck", "Compatibility.cmd"}
            else:
                with zipfile.ZipFile(MAC_RAW) as original:
                    bundle = {name for name in original.namelist() if name.startswith("SaltWind.app/")}
                expected = notices | bundle | {"Compatibility.command"}
            require(files == expected, f"Unexpected or missing entries in {path.name}: {sorted(files ^ expected)}")
    print(f"{path.name}  SHA-256 {hashlib.sha256(path.read_bytes()).hexdigest()}")


def check_pack(content, platform, expected=None):
    """Read the unencrypted Godot 4.8 PCK index and verify each payload before shipping."""
    header, version, major, minor, _, _, base, index = struct.unpack_from("<4s5IQQ", content)
    require((header, version, major, minor) == (b"GDPC", 4, 4, 8), f"Unexpected {platform} PCK format")
    count, = struct.unpack_from("<I", content, index)
    index += 4
    files = {}
    names = files.keys()
    entries = memoryview(content)
    for _ in range(count):
        length, = struct.unpack_from("<I", content, index)
        index += 4
        name = content[index:index+length].rstrip(b"\0").decode("utf-8")
        index += length
        offset, size, digest, flags = struct.unpack_from("<QQ16sI", content, index)
        index += 36
        rel = PurePosixPath(name)
        require(name and not flags and name not in names and not rel.is_absolute() and ".." not in rel.parts,
                f"Invalid {platform} PCK entry {name!r}")
        require(not name.startswith(("addons/pack/", "build/", "docs/", "tools/", "tests/", "work/", "output/", "attachments/")),
                f"Unexpected development file in PCK: {name}")
        data = entries[base+offset:base+offset+size]
        require(len(data) == size and hashlib.md5(data).digest() == digest, f"Corrupt {platform} entry: {name}")
        if expected is not None:
            require(expected.get(name) == data, f"Unexpected payload in {platform} PCK: {name}")
        elif (name in {"data/maps/whitewell.json", "assets/SOURCES.csv", "assets/ui/icon.svg", "assets/ui/splash.png"}
                or name.startswith("assets/licenses/") or (name.startswith("assets/audio/") and name.endswith(".res"))):
            require((ROOT / name).read_bytes() == data, f"Stale data in {platform} PCK: {name}")
        files[name] = bytes(data) if expected is None else expected[name]
    if expected is not None:
        require(names == expected.keys(), f"Changed {platform} PCK contents: {names ^ expected.keys()}")
    require("default_bus_layout.tres" in names or "default_bus_layout.tres.remap" in names,
            f"{platform} is missing the master limiter")
    required = {"project.binary", "data/maps/whitewell.json", "assets/SOURCES.csv", "game/main.gdc",
                "game/match/round_rules.gdc", "game/match/hostage_rules.gdc", "game/bots/rescue_director.gdc",
                "game/maps/market_building.gdc", "game/visual/rescue_view.gdc",
                "assets/kit/worker_seated.res", "assets/kit/worker_carried.res",
                "game/match/demolition_rules.gdc", "game/match/field_drops.gdc", "game/benchmark.gdc", "game/visual/field_view.gdc",
                "data/weapons.gdc", "game/actors/loadout.gdc", "game/visual/impacts.gdc", "game/visual/blood_spray.gdc",
                "game/visual/tracer.gdshader", "game/visual/feedback.gdc", "game/visual/site_device.gdc",
                "game/visual/zone_beacon.gdc", "game/visual/market_particles.gdc",
                "game/visual/detonation.gdshader", "game/visual/wind_dust.gdshader",
                "assets/audio/detonation.wav.import", "assets/ui/icon.svg", "assets/ui/splash.png",
                "game/actors/hit_zones.gdc", "game/actors/hostage_zones.gdc", "game/actors/stride.gdc",
                "game/bots/squad_radio.gdc",
                "game/bots/retake_route.gdc",
                "game/visual/field_hand.gdc", "game/visual/glove.gdshader", "game/visual/operator_gait.gdc",
                "game/visual/operator_rig.gdc", "game/visual/office_scale.gdc", "game/visual/rifle_bolt.gdc",
                "game/visual/carried.gdshader", "game/visual/runner_model.gdc",
                "game/maps/whitewell.lmbake", "game/maps/whitewell.tscn.remap"}
    for folder in ("assets/audio", "assets/materials", "assets/kit", "game/maps/baked", "assets/licenses"):
        required.update(f.as_posix() for f in Path(folder).glob("*") if f.suffix in (".res", ".txt", ".scn"))
    # Both 4.8 Windows x64 and macOS Universal use S3TC for these maps.
    # Each import must resolve to a texture actually present inside the PCK.
    for folder in ("assets/materials", "assets/ui"):
        for source in Path(folder).glob("*.import"):
            required.add(source.as_posix())
            base_name = source.name.removesuffix(".import")
            suffix = ".s3tc.ctex" if folder == "assets/materials" else ".ctex"
            require(any(n.startswith(".godot/imported/" + base_name + "-") and n.endswith(suffix) for n in names),
                    f"Missing {platform} compressed texture for {base_name}")
    require(any(n.startswith(".godot/imported/detonation.wav-") and n.endswith(".sample") for n in names),
            f"Missing {platform} detonation sound")
    require(not required - names, f"Missing {platform} resources: {sorted(required - names)}")
    require(any("whitewell.exr-" in n and n.endswith(".ctexarray") for n in names), "Missing baked lighting")
    print(f"{platform} PCK verified {count} files, SHA-256 {hashlib.sha256(content).hexdigest()}")
    return files


def pack_windows(expected=None):
    exe = WIN / "SaltWind.exe"
    pck = WIN / "SaltWind.pck"
    with exe.open("rb") as stream:
        require(stream.read(2) == b"MZ", "Missing Windows PE header")
        stream.seek(60)
        stream.seek(int.from_bytes(stream.read(4), "little"))
        require(stream.read(6) == b"PE\0\0\x64\x86", "Expected x86_64 Windows Release")
    check_pack(pck.read_bytes(), "Windows", expected)
    with zipfile.ZipFile(WIN_ZIP, "w") as archive:
        add(archive, exe, exe.name)
        add(archive, pck, pck.name)
        add(archive, "tools/launch/Compatibility.cmd", "Compatibility.cmd")
        add_notices(archive)
    check_zip(WIN_ZIP)


def pack_mac(expected=None):
    # Append outside the bundle. Preserve original executable modes, signature and PCK.
    with zipfile.ZipFile(MAC_RAW) as archive:
        check_pack(archive.read("SaltWind.app/Contents/Resources/SaltWind.pck"), "macOS", expected)
    if os.name == "nt":
        print(f"Preserved the original Mac export at {MAC_RAW}. Run 'package' on macOS or Linux.")
        return
    shutil.copyfile(MAC_RAW, MAC_ZIP)
    with zipfile.ZipFile(MAC_ZIP, "a") as archive:
        add(archive, "tools/launch/Compatibility.command", "Compatibility.command")
        add_notices(archive)
    with zipfile.ZipFile(MAC_ZIP) as archive:
        for name in (MAC_MAIN, "Compatibility.command"):
            require((archive.getinfo(name).external_attr >> 16) & 0o111, f"Not executable: {name}")
        with archive.open(MAC_MAIN) as stream:
            magic, count = struct.unpack(">II", stream.read(8))
            require(magic == 0xCAFEBABE and count == 2, "Missing Universal 2 header")
            types = {struct.unpack(">IIIII", stream.read(20))[0] for _ in range(count)}
            require(types == {0x01000007, 0x0100000C}, "Expected arm64 and x86_64")
        plist = plistlib.loads(archive.read("SaltWind.app/Contents/Info.plist"))
        require(plist["CFBundleName"] == "SaltWind" and plist["CFBundleExecutable"] == "SaltWind",
                "Unexpected macOS game name")
        require(plist["CFBundleIdentifier"] == "games.saltwind.whitewell", "Unexpected Mac identifier")
        require("SaltWind.app/Contents/_CodeSignature/CodeResources" in archive.namelist(),
                "Missing ad-hoc signing metadata")
        if sys.platform == "darwin":
            with tempfile.TemporaryDirectory() as directory:
                subprocess.run(["ditto", "-x", "-k", str(MAC_ZIP), directory], check=True)
                binary = Path(directory) / MAC_MAIN
                arches = subprocess.check_output(["lipo", "-archs", binary], text=True).split()
                require(set(arches) == {"arm64", "x86_64"}, "lipo architecture mismatch")
                subprocess.run(["codesign", "--verify", "--deep", "--strict",
                                Path(directory) / "SaltWind.app"], check=True)
    check_zip(MAC_ZIP)


def pack_source():
    with zipfile.ZipFile(SOURCE_ZIP, "w") as archive:
        for name in (".gitattributes", ".gitignore", "docs/.gdignore", "tools/art/.gdignore",
                     "project.godot", "default_bus_layout.tres", "export_presets.cfg",
                     "README.md", "README.tw.md"):
            add(archive, name)
        for folder in ("assets", "data", "docs", "game", "settings", "tests", "tools", "ui"):
            for file in sorted(Path(folder).rglob("*")):
                if not file.is_file() or any(p.startswith(".") or p == "__pycache__" for p in file.parts):
                    continue
                if file.suffix.lower() not in {".log", ".tmp", ".pfx", ".p12", ".pyc", ".key", ".pem"}:
                    add(archive, file)
    check_zip(SOURCE_ZIP)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("action", choices=["test", "build", "all", "package", "source"],
                        nargs="?", default="all")
    action = parser.parse_args().action
    os.chdir(ROOT)
    REPORTS.mkdir(parents=True, exist_ok=True)
    (BUILD / ".gdignore").touch()
    if action == "source":
        pack_source()
        return
    if action != "package":
        version = godot("version", ["--version"]).strip()
        require(version.startswith("4.8.stable.official."), f"Need Godot 4.8 stable Standard, got {version}")
        print(version)
        godot("import", ["--headless", "--path", ".", "--import"])
    if action in ("test", "all"):
        test()
    if action in ("build", "all"):
        for preset, target in (("Windows Desktop", WIN / "SaltWind.exe"), ("macOS", MAC_RAW)):
            target.parent.mkdir(parents=True, exist_ok=True)
            godot("export-" + target.parent.name,
                  ["--headless", "--path", ".", "--export-release", preset, str(target.relative_to(ROOT))])
    if action in ("build", "all", "package"):
        pack_windows()
        pack_mac()


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, KeyError, RuntimeError, struct.error, subprocess.SubprocessError, zipfile.BadZipFile) as error:
        sys.exit(f"Verification failed: {error}")
