"""Build SaltWind's Godot 4.8 player templates with the native SDK and SCons."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tarfile
import tempfile
import zlib


# Keep the Mobile and Compatibility renderers, the 3D physics and navigation
# servers, Embree occlusion, CJK shaping, SVG, WebP and S3TC decoding.
# The prebuilt ANGLE libraries also link against the ASTC decoder.
MODULES = ("gdscript", "godot_physics_3d", "navigation_3d", "raycast", "glslang", "noise",
           "meshoptimizer", "astcenc", "bcdec", "webp", "svg", "freetype", "text_server_adv")

# Godot excludes subclasses too. The game animates its own Skeleton3D poses
# and draws effects with MultiMesh. The HUD uses Control, Button, Label and HSlider.
UNUSED = (
    "AnimationMixer", "AnimationNode", "AnimationNodeObserver", "AnimationNodeStateMachinePlayback",
    "AnimationNodeStateMachineTransition", "BoneAttachment3D", "CPUParticles3D", "FogVolume",
    "GPUParticles3D", "GPUParticlesAttractor3D", "GPUParticlesCollision3D", "ImporterMesh",
    "ImporterMeshInstance3D", "Joint3D", "JointLimitation3D", "Label3D", "Path3D", "PathFollow3D",
    "PhysicalBone3D", "ReflectionProbe", "SkeletonModifier3D", "SoftBody3D", "SpringBoneCollision3D",
    "SpriteBase3D", "TextMesh", "VehicleBody3D", "VehicleWheel3D", "VoxelGI", "VoxelGIData",
    "AudioStreamGenerator", "AudioStreamMicrophone", "AudioStreamRandomizer", "CameraTexture",
    "Decal", "FogMaterial", "HTTPRequest", "ItemList", "LineEdit", "MeshDataTool", "MeshLibrary",
    "NavigationLink3D", "NavigationObstacle3D", "ParticleProcessMaterial", "PrismMesh", "ProgressBar",
    "RayCast3D", "RibbonTrailMesh", "ShapeCast3D", "StatusIndicator", "TabBar", "TabContainer",
    "TextureProgressBar", "TorusMesh", "TubeTrailMesh", "VideoStreamPlayer", "VideoStream",
)

PACK = Path(__file__).resolve().parent / "pack"

ANGLE = {
    "x86_64-msvc": "8c837f3d583dbf699da857d86ae821b3759524f0e646eb6f9528ff5a09347993",
    "arm64-macos": "e04ab7af05995749ec66f363a720ec72071ff85df6996a36127a4770962ceb6a",
    "x86_64-macos": "63fb4c8e9afdfe7a1be005540f0f8d24c34ce684b78a4e0adcc60320a78fea0a",
}


def fetch(repository, version, filename, digest):
    url = f"https://github.com/{repository}/releases/download/{version}/{filename}"
    subprocess.run(["curl", "-fsSL", "--retry", "4", url, "-o", filename], check=True)
    with open(filename, "rb") as stream:
        if hashlib.file_digest(stream, "sha256").hexdigest() != digest:
            raise RuntimeError(f"Unexpected SHA-256 for {filename}")
    return Path(filename)


def dependencies(platform, arch):
    # Use the same graphics and accessibility libraries as Godot's build scripts.
    target = f"{arch}-" + ("msvc" if platform == "windows" else "macos")
    angle = fetch("godotengine/godot-angle-static", "chromium/8118.1",
                  f"godot-angle-static-{target}-release.zip", ANGLE[target])
    shutil.unpack_archive(angle, "angle")
    access = fetch("godotengine/godot-accesskit-c-static", "0.23.1", "accesskit-c-0.23.1.zip",
                   "b9b42ccf2443c880afdb69057347c0d359e10865e29c35bff92ef7a4981ec3f7")
    shutil.unpack_archive(access, ".")
    Path("accesskit-c-0.23.1/version").write_text("0.23.1", encoding="utf-8")
    flags = [f"angle_libs={Path('angle').resolve()}", f"accesskit_sdk_path={Path('accesskit-c-0.23.1').resolve()}"]
    if platform == "windows":
        nir = fetch("godotengine/godot-nir-static", "25.3.1-3", "godot-nir-static-x86_64-msvc-release.zip",
                    "f7796c97657fab348774906dc938bb46fbfd1e45434244141fc8886e5e4b5530")
        shutil.unpack_archive(nir, "nir")
        flags.extend(["use_llvm=yes", "d3d12=yes", f"mesa_libs={Path('nir').resolve()}"])
    else:
        molten = fetch("KhronosGroup/MoltenVK", "v1.4.2", "MoltenVK-macos.tar",
                       "f95765a6229cb7b915990a2890ce12ebe36a730b021545d3d52ae69ce4c4024e")
        sdk = Path("MoltenVK/MoltenVK/static/MoltenVK.xcframework")
        with tarfile.open(molten) as archive:
            archive.extract(str(sdk / "macos-arm64_x86_64/libMoltenVK.a"), filter="data")
        # Only the crash reporter looks up main dynamically. Static libraries
        # such as ANGLE need no exported C++ symbols in this standalone player.
        flags.extend([f"vulkan_sdk_path={sdk.resolve()}", "metal=yes" if arch == "arm64" else "metal=no",
                      "linkflags=-Wl,-exported_symbol,_main"])
    return flags


def build(platform, arch, output):
    source = fetch("godotengine/godot", "4.8-stable", "godot-4.8-stable.tar.xz",
                   "c2686fa37cee39830d25424722d9d17a2c942e062efab5792cc0faeae43303d4")
    with tarfile.open(source) as archive:
        archive.extractall(filter="data")
    engine = Path("godot-4.8-stable")
    # Add support for lossless resource blocks and include GraphEdit's
    # internal Line2D dependencies, which the Windows linker requires.
    subprocess.run(["git", "apply", PACK / "godot.patch"], check=True, cwd=engine)
    readers = engine / "core/io/saltwind"
    readers.mkdir()
    for header in ("filters.h", "reader.h"):
        shutil.copyfile(PACK / header, readers / header)
    (engine / "player.build").write_text(json.dumps({"disabled_classes": UNUSED}), encoding="utf-8")
    flags = [
        f"platform={platform}", f"arch={arch}", "target=template_release",
        "production=yes", "lto=thin", "modules_enabled_by_default=no",
        "optimize=size" if platform == "windows" else "optimize=size_extra",
        "build_profile=player.build",
        "disable_2d=yes", "disable_xr=yes", "disable_advanced_gui=yes",
        "forward_plus_renderer=no", "graphite=no", "brotli=no", "deprecated=no", "minizip=no",
        *[f"module_{module}_enabled=yes" for module in MODULES],
        *dependencies(platform, arch),
    ]
    subprocess.run([sys.executable, "-m", "SCons", "-j4", *flags], check=True,
                   cwd=engine, env={**os.environ, "BUILD_NAME": "SaltWind"})
    output.mkdir(parents=True, exist_ok=True)
    if platform == "windows":
        binary = output / "windows_release_x86_64.exe"
        shutil.copyfile(engine / "bin/godot.windows.template_release.x86_64.llvm.exe", binary)
    else:
        bundle = output / "macos_template.app"
        if arch == "arm64":
            shutil.copytree(engine / "misc/dist/macos_template.app", bundle, dirs_exist_ok=True)
        binary = bundle / f"Contents/MacOS/godot_macos_release.{arch}"
        binary.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(engine / f"bin/godot.macos.template_release.{arch}", binary)
        subprocess.run(["strip", "-x", str(binary)], check=True)
    data = binary.read_bytes()
    print(f"{binary.name} {len(data)} bytes, deflate {len(zlib.compress(data, 9))} bytes")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("platform", choices=["windows", "macos"])
    parser.add_argument("arch", choices=["x86_64", "arm64"])
    args = parser.parse_args()
    destination = Path("build/templates").resolve()
    original = Path.cwd()
    with tempfile.TemporaryDirectory() as workspace:
        try:
            os.chdir(workspace)
            build(args.platform, args.arch, destination)
        finally:
            os.chdir(original)
