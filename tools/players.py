"""Build both offline release players on Linux using tools/templates.py outputs."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import zipfile

from pack import font, resources
import verify
from verify import BUILD, ROOT, require


TOOLS = ROOT / "tools/pack"
TEMPLATES = BUILD / "templates"
# Half of the smaller baseline (v1.3.2 and its recoil fix), in bytes.
# Also check expanded size, including both architectures, notices and launchers.
LIMITS = {
    verify.WIN_ZIP: (36_496_552, 82_318_645),
    verify.MAC_ZIP: (47_133_316, 104_864_446),
}


def templates():
    windows = TEMPLATES / "windows_release_x86_64.exe"
    require(windows.is_file(), "Missing Windows template")
    bundle = TEMPLATES / "macos_template.app"
    for arch in ("arm64", "x86_64"):
        (bundle / f"Contents/MacOS/godot_macos_release.{arch}").chmod(0o755)
    mac = TEMPLATES / "macos.zip"
    mac.unlink(missing_ok=True)
    subprocess.run(["zip", "-0qr", mac.name, bundle.name], cwd=TEMPLATES, check=True)
    return windows, mac


def stage_project(project):
    # Never edit imported files, the font, or settings in the developer's checkout.
    for directory in ("assets", "data", "game", "settings", "ui"):
        shutil.copytree(ROOT / directory, project / directory)
    shutil.copyfile(ROOT / "default_bus_layout.tres", project / "default_bus_layout.tres")
    font.subset_font(ROOT, project / "assets/fonts/NotoSansTC-SemiBold.ttf")
    addon = project / "addons/pack"
    addon.mkdir(parents=True)
    shutil.copyfile(TOOLS / "plugin.gd.in", addon / "plugin.gd")
    (addon / "plugin.cfg").write_text(
        '[plugin]\nname="Pack"\ndescription="Offline resource compression"\n'
        'author="ZnPlay"\nversion="1.0"\nscript="plugin.gd"\n')
    settings = (ROOT / "project.godot").read_text()
    settings += '\n[editor_plugins]\n\nenabled=PackedStringArray("res://addons/pack/plugin.cfg")\n'
    (project / "project.godot").write_text(settings)
    presets = (ROOT / "export_presets.cfg").read_text()
    field = 'custom_template/release=""'
    require(presets.count(field) == 2, "Check custom release template paths")
    for template in templates():
        presets = presets.replace(field, 'custom_template/release="' + template.as_posix() + '"', 1)
    presets = presets.replace('exclude_filter="tests/*', 'exclude_filter="addons/*,tests/*')
    (project / "export_presets.cfg").write_text(presets)
    (project / "build").mkdir()
    (project / "build/.gdignore").touch()


def write_overrides(project, source):
    # The plugin expects either an ordinary resource or a Godot import remap
    # and its payload. Use the exact remaps from the reference PCK.
    overrides = project / "build/blocks"
    packed = dict(source)
    for name, original in source.items():
        data = resources.compact(name, original)
        if data == original:
            continue
        packed[name] = data
        path = overrides / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(data)
        if name.startswith(".godot/imported/"):
            remap, = [key for key, value in source.items()
                      if key.endswith(".import") and name.encode() in value]
            path = overrides / remap
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(source[remap])
    resources.validate(source, packed, resources.compile_checker(BUILD))
    return packed


def export_probe(project, files):
    # Exercise the same binaries in CI with a test-only main scene and the
    # same packed assets. Do this after exporting both unmodified players.
    paths = []
    for name in files:
        if name.endswith((".res", ".scn", ".lmbake", ".tres")):
            paths.append("res://" + name)
        elif name.endswith(".import") and not name.endswith(".csv.import"):
            paths.append("res://" + name.removesuffix(".import"))
    script = (TOOLS / "probe.gd.in").read_text().replace("@RESOURCES@", json.dumps(sorted(paths)))
    (project / "probe.gd").write_text(script)
    (project / "probe.tscn").write_text(
        '[gd_scene format=3]\n\n[ext_resource type="Script" path="res://probe.gd" id="1"]\n\n'
        '[node name="Probe" type="Node"]\nscript = ExtResource("1")\n')
    settings = project / "project.godot"
    settings.write_text(settings.read_text().replace('run/main_scene="res://game/main.tscn"',
                                                     'run/main_scene="res://probe.tscn"'))
    args = ["--headless", "--path", project]
    verify.godot("import-probe", [*args, "--import"])
    verify.godot("export-probe", [*args, "--export-pack", "Windows Desktop", BUILD / "probe.pck"])
    if os.environ.get("COMPARE_TEMPLATES") == "true":
        # The stock player needs the identical test with ordinary Godot encoding.
        (project / "build/blocks").rename(project / "build/unused")
        verify.godot("export-stock", [*args, "--export-pack", "Windows Desktop", BUILD / "stock.pck"])


def recompress(path):
    # More thorough DEFLATE search at build time. The signed bundle, Unix
    # permissions and compatibility with Archive Utility must stay intact.
    before = BUILD / (path.stem + ".initial.zip")
    shutil.copyfile(path, before)
    subprocess.run(["advzip", "-z", "-2", "-p", path], check=True)
    with zipfile.ZipFile(before) as old, zipfile.ZipFile(path) as new:
        require(set(old.namelist()) == set(new.namelist()), "ZIP file list changed")
        for member in old.infolist():
            final = new.getinfo(member.filename)
            require(member.external_attr >> 16 == final.external_attr >> 16 and
                    old.read(member) == new.read(final), f"Recompression changed {member.filename}")
    verify.check_zip(path)
    before.unlink()


def check_limits():
    for path, (download, installed) in LIMITS.items():
        actual = path.stat().st_size
        with zipfile.ZipFile(path) as archive:
            unpacked = sum(item.file_size for item in archive.infolist())
            require(all(item.compress_type in (zipfile.ZIP_DEFLATED, zipfile.ZIP_STORED)
                        for item in archive.infolist()), "Expected standard ZIP compression")
        print(f"{path.name} {actual:,} bytes, {unpacked:,} bytes expanded")
        require(actual <= download and unpacked <= installed, f"{path.name} exceeds its size budget")


def main():
    os.chdir(ROOT)
    verify.REPORTS.mkdir(parents=True, exist_ok=True)
    (BUILD / ".gdignore").touch()
    version = verify.godot("version", ["--version"]).strip()
    require(version.startswith("4.8.stable.official."), f"Expected Godot 4.8, got {version}")
    with tempfile.TemporaryDirectory(dir=BUILD) as workspace:
        project = Path(workspace)
        stage_project(project)
        args = ["--headless", "--path", project]
        verify.godot("import-player", [*args, "--import"])
        reference = project / "build/reference.pck"
        verify.godot("reference", [*args, "--export-pack", "Windows Desktop", reference])
        source = verify.check_pack(reference.read_bytes(), "Reference")
        require(b"addons/pack/" not in source["project.binary"], "Export plugin setting leaked into player")
        expected = write_overrides(project, source)
        for preset, target in (("Windows Desktop", verify.WIN / "SaltWind.exe"), ("macOS", verify.MAC_RAW)):
            target.parent.mkdir(parents=True, exist_ok=True)
            verify.godot("export-" + target.parent.name, [*args, "--export-release", preset, target])
        verify.pack_windows(expected)
        verify.pack_mac(expected)
        export_probe(project, expected)
    for path in LIMITS:
        recompress(path)
    check_limits()


if __name__ == "__main__":
    main()
