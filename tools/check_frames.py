"""Independently verify the raw intervals of completed SaltWind Release runs."""
import argparse
import csv
import hashlib
import json
import math
import re
from pathlib import Path
import sys


VERSION = "1.3.6"
TIMED_RELEASES = (
    "1.0.0", "1.0.1", "1.0.2", "1.1.0", "1.1.1", "1.2.0-dev", "1.2.0", "1.2.1", "1.2.2",
    "1.3.0", "1.3.1", "1.3.2", "1.3.3", "1.3.4", "1.3.5", VERSION,
)


# The numeric targets describe an intended configuration. A software renderer
# or an emulator cannot stand in for the target machine.
TARGETS = {
    "gtx-1650": ("Windows", "medium", [1920, 1080], 60, 20),
    "iris-xe": ("Windows", "low", [1280, 720], 30, 40),
    "m1": ("macOS", "low", [1600, 900], 60, 20),
    "iris-plus": ("macOS", "low", [1280, 720], 30, 40),
    # Extra 1080p budgets. The plan specifies no reference hardware for these.
    "windows-high": ("Windows", "high", [1920, 1080], 60, 20),
    "mac-medium": ("macOS", "medium", [1920, 1080], 60, 20),
    "mac-high": ("macOS", "high", [1920, 1080], 60, 20),
}


def require(condition, reason):
    if not condition:
        raise ValueError(reason)


def verify(path):
    report = json.loads(path.read_text(encoding="utf-8"))
    require(report["completed"] and report["release"] and not report["quick"], "Incomplete or quick run")
    require(report["mode"] in ("tdm", "demolition", "hostage") and report["bots"] == 9 and report["pulses"] > 0, "Load mismatch")
    if report["mode"] == "demolition":
        require(report.get("activations", 0) > 0, "No site activity")
    require(report["vsync_mode"] == 0 and report["fps_limit"] == 0, "Frame limiter enabled")
    require(report["warmup_seconds"] >= 30 and report["sample_seconds"] >= 120, "Run too short")
    visits = report["visited"]
    route = ["W", "NW", "1F", "2F"] if report["mode"] == "hostage" else ["W", "M", "A", "B"]
    require(report["route_complete"] and 0 <= report["visits_before_sample"] <= len(visits) - 4,
            "Less than a full route in the sample")
    previous = 0
    for index, visit in enumerate(visits):
        require(visit["room"] == route[index % len(route)] and previous < visit["tick"] <= report["tick"],
                f"Unexpected waypoint {index + 1}")
        previous = visit["tick"]

    if report["game"] in TIMED_RELEASES:
        require(report["clock_varies"], "Constant engine step, check --fixed-fps")
        start = report["sample_start_tick"]
        require(0 <= start < report["tick"] and report["pulses"] > report["sample_start_pulses"] >= 0,
                "No movement or shooting in sample")
        require(report["visits_before_sample"] == sum(v["tick"] <= start for v in visits),
                "Route does not match timing boundaries")

    values = verify_intervals(path, report)
    count = report["intervals"]
    size = "x".join(str(n) for n in report["internal_px"])
    summary = " ".join(f"{k}={round(v, 3)}" for k, v in values.items())
    print(f"OK {path.name} {report['renderer']} {report['quality']} {size} n={count} {summary}")
    return report


def verify_intervals(path, report):
    """Audit just the timing data, even when the route was not completed."""
    intervals = []
    elapsed = 0
    with path.with_suffix(".csv").open(encoding="utf-8", newline="") as stream:
        for index, row in enumerate(csv.DictReader(stream), start=1):
            duration = int(row["frame_us"])
            elapsed += duration
            require(duration > 0 and int(row["interval"]) == index and int(row["elapsed_us"]) == elapsed,
                    f"Invalid interval {index}")
            intervals.append(duration)
    count = len(intervals)
    require(count > 0 and count == report["intervals"], "Missing or extra intervals")
    intervals.sort()
    values = {
        "sample_seconds": elapsed / 1e6,
        "avg_fps": 1e6 * count / elapsed,
        "p95_ms": intervals[math.ceil(count * 95 / 100) - 1] / 1000,
        "p99_ms": intervals[math.ceil(count * 99 / 100) - 1] / 1000,
        "max_ms": intervals[-1] / 1000,
        "over_50_ms": sum(t > 50_000 for t in intervals),
    }
    if report["game"] in TIMED_RELEASES:
        values["simulation_hz"] = (report["tick"] - report["sample_start_tick"]) * 1e6 / elapsed
    for field, actual in values.items():
        require(math.isclose(actual, report[field], rel_tol=0, abs_tol=1e-6),
                f"{field} is {report[field]}, recomputed {actual}")
    return values


def check_machine(name, report):
    # An exported Windows build also identifies itself as Windows on Wine.
    # Detect common mismatches. These checks cannot attest physical hardware.
    gpu = re.sub(r"\((?:r|tm)\)", "", report["gpu"].lower())
    cpu = report["cpu"].lower()
    software = ("llvmpipe", "lavapipe", "swiftshader", "software", "basic render", "basic display",
                "warp", "virgl", "vmware", "virtual", "parallels", "virtio", "vbox")
    require(not report["wine_environment"] and report["device_type"] not in (3, 4)
            and not any(tag in gpu for tag in software), "Emulation, virtual or software GPU")
    require(cpu.strip() not in ("", "unknown") and gpu.strip() not in ("", "unknown")
            and report["ram_bytes"] > 0, "Missing hardware details")
    version = [int(n) for n in re.findall(r"\d+", report["os_version"])]
    if report["platform"] == "Windows":
        require(version >= [10, 0, 22000] and report["architecture"] == "x86_64",
                "Expected Windows 11 x64")
        method, driver = "mobile", "vulkan"
    else:
        require(version >= [13], "Expected macOS 13 or later")
        if report["architecture"] == "x86_64":
            method, driver = "gl_compatibility", "opengl3"
        else:
            require(report["architecture"] == "arm64", "Unknown Mac architecture")
            method, driver = "mobile", "metal"
    require((report["renderer"], report["backend"]) == (method, driver),
            f"Expected {method} / {driver}")
    if name == "iris-xe":
        require("i5-1135g7" in cpu and "iris xe" in gpu, "Expected i5-1135G7 / Iris Xe")
    elif name == "gtx-1650":
        require(re.search(r"\bi5-9400\b", cpu) and re.search(r"\bgtx 1650\b(?! (ti|super))", gpu),
                "Expected i5-9400 / GTX 1650")
    elif name == "windows-high":
        require(report["device_type"] == 2, "Expected a discrete Windows GPU")
    elif name == "m1":
        require(report["architecture"] == "arm64" and gpu.strip() == "apple m1", "Expected Apple M1")
    elif name == "iris-plus":
        require(report["architecture"] == "x86_64" and "iris plus" in gpu, "Expected Intel / Iris Plus")
    if name in ("iris-xe", "gtx-1650", "m1", "iris-plus"):
        gib = 8 if name == "m1" else 16
        require(0.83 * gib <= report["ram_bytes"] / 2**30 <= gib * 1.05, f"Expected {gib} GB RAM")


def compare_target(name, runs):
    platform, quality, size, fps, p95 = TARGETS[name]
    require(runs, "No runs available")
    reference = runs[0][1]
    fixed = ("game", "engine", "map", "seed", "cpu", "gpu", "driver", "os_version", "architecture",
             "ram_bytes", "api", "renderer", "backend", "window_px", "scale", "power")
    totals = {"tdm": 0, "demolition": 0, "hostage": 0}
    seen = set()
    traces = set()
    errors = []
    for path, report in runs:
        require(report["game"] == VERSION and report["engine"] in ("4.8-stable (SaltWind)", "4.8-stable (official)")
                and report["map"] == "whitewell_v6" and report["seed"] == 42001, "Unexpected build or route")
        require(all(report[key] == reference[key] for key in fixed), f"Mixed test conditions at {path}")
        require(report["platform"] == platform and report["quality"] == quality
                and report["internal_px"] == size and report["window_px"] == size
                and report["scale"] == 1 and not report["auto_scale"], f"Wrong profile for {name} at {path}")
        check_machine(name, report)
        require(report["power"] == "ac", "Run plugged in and record AC power")
        require(report["physics_hz"] == 60 and report["recoveries"] == 0, "Simulation settings or recovery")
        fxaa = quality == "medium" and report["renderer"] == "mobile"
        require(report["occlusion"] and math.isclose(report["lod_threshold"], {"low": 2, "medium": 1, "high": 0.65}[quality], abs_tol=1e-5)
                and report["msaa_3d"] == int(quality == "high") and report["screen_aa"] == int(fxaa),
                "Unexpected rendering settings")
        # Godot DirectionalLight3D modes 0 and 1 select one map and two splits.
        # A disabled sun has no effective range, regardless of the stored slider.
        high_gl = quality == "high" and report["renderer"] == "gl_compatibility"
        expected_mode = -1 if quality == "low" else int(quality == "high" and not high_gl)
        expected_range = {"low": 0, "medium": 28, "high": 38 if high_gl else 52}[quality]
        require(report.get("shadow_mode") == expected_mode and report.get("shadow_distance_m") == expected_range
                and report.get("shadow_blend") is False, "Unexpected directional shadow settings")
        fingerprint = hashlib.sha256(path.with_suffix(".csv").read_bytes().replace(b"\r", b"")).digest()
        require(report["utc"] not in seen and fingerprint not in traces, f"Repeated run at {path}")
        seen.add(report["utc"])
        traces.add(fingerprint)
        totals[report["mode"]] += 1
        if (report["avg_fps"] < fps or report["p95_ms"] > p95
                or not 59.5 <= report["simulation_hz"] <= 60.5):
            errors.append(path.name)
    require(min(totals.values()) >= 3, f"Need at least three runs per mode, found {totals}")
    require(not errors, f"Missed {fps} FPS, p95 <= {p95} ms or 60 Hz simulation in {', '.join(errors)}")
    print(f"Numeric target {name} passed for {totals}. Confirm native hardware, RAM channels, driver and power separately.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("paths", type=Path, nargs="+", help="JSON file or directory of tdm-*.json / demolition-*.json / hostage-*.json runs")
    parser.add_argument("--target", choices=TARGETS, help="Also compare one machine's complete three-mode set to a target")
    args = parser.parse_args()
    errors = 0
    runs = []
    for item in args.paths:
        paths = sorted([*item.glob("tdm-*.json"), *item.glob("demolition-*.json"), *item.glob("hostage-*.json")]) if item.is_dir() else [item]
        if not paths:
            parser.error(f"No full Release reports in {item}")
        for path in paths:
            try:
                runs.append((path, verify(path)))
            except (OSError, KeyError, ValueError, TypeError, csv.Error) as error:
                print(f"FAIL {path}: {error}", file=sys.stderr)
                errors += 1
    if args.target and not errors:
        try:
            compare_target(args.target, runs)
        except (OSError, KeyError, ValueError, TypeError) as error:
            print(f"FAIL {args.target}: {error}", file=sys.stderr)
            return 1
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
