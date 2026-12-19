"""Recompute the Saltwind 1.0.0 software-rendered comparisons. Python 3.9+."""
import argparse
import contextlib
import csv
import hashlib
import io
import json
from pathlib import Path
import runpy
from statistics import median
from tempfile import TemporaryDirectory
import zipfile


HERE = Path(__file__).resolve().parent
CHECK = runpy.run_path(str(HERE.parents[2] / "tools/check_frames.py"))
require = CHECK["require"]
OLD, NEW = "0.10.0", "1.0.0"
# Host and graphics API, then internal resolution/profile. No Mac binary
# executes in these Linux tests. Its gameplay pack runs with a Linux template.
PATHS = {
    "wv": ("Windows", "mobile", "vulkan"), "wg": ("Windows", "gl_compatibility", "opengl3"),
    "lv": ("Linux", "mobile", "vulkan"), "lg": ("Linux", "gl_compatibility", "opengl3"),
}
PROFILES = {
    "0": ("low", [1280, 720], 1), "1": ("medium", [1280, 720], 1), "2": ("high", [1280, 720], 1),
    "a": ("low", [960, 540], 0.75), "f": ("low", [768, 432], 0.6), "s": ("low", [640, 360], 0.5),
    "9": ("low", [1600, 900], 1), "m": ("medium", [1920, 1080], 1), "h": ("high", [1920, 1080], 1),
}


def read_run(path, host):
    version, group, run = host["name"].split("/")
    mode, number = run.split("-")
    data = json.loads(path.read_text(encoding="utf-8"))
    require(version in (OLD, NEW) and data["game"] == version and data["mode"] == mode, host["name"])
    require((data["platform"], data["renderer"], data["backend"]) == PATHS[group[:2]], "Wrong API")
    require(data["engine"] == "4.8-stable (official)" and "llvmpipe" in data["gpu"].lower(), "Wrong device")
    require(data["map"] == "whitewell_v2" and data["bots"] == 9 and data["seed"] == 42001, "Wrong match")
    tier, pixels, scale = PROFILES[group[2:]]
    require(data["window_px"] == (pixels if scale == 1 else [1280, 720])
            and data["quality"] == tier and data["internal_px"] == pixels
            and abs(scale - data["scale"]) < 1e-5 and data["auto_scale"] == group.endswith("a"), "Wrong profile")
    require(data["release"] and not data["quick"] and data["vsync_mode"] == data["fps_limit"] == 0,
            "Limiter, editor or quick test")
    require(data["warmup_seconds"] >= 30 and data["sample_seconds"] >= 120, "Insufficient duration")
    if data["completed"]:
        require(host["exit"] == "0", "Exit mismatch")
        with contextlib.redirect_stdout(io.StringIO()):
            CHECK["verify"](path)
    else:
        require(host["exit"] == "5", "Expected a scenario failure")
        CHECK["verify_intervals"](path, data)
    if version == NEW:
        require(data["physics_hz"] == 60 and data["occlusion"] and data["recoveries"] == 0,
                "Check the simulated load")
    row = dict(profile=group, mode=mode, version=version, run=int(number), quality=tier,
               pixels="x".join(map(str, pixels)), exit=int(host["exit"]))
    for f in ("intervals", "sample_seconds", "avg_fps", "p95_ms", "p99_ms", "max_ms", "over_50_ms",
              "simulation_hz", "startup_to_menu_ms", "first_arena_ms", "entry_worst_ms", "warmup_worst_ms",
              "tick", "pulses", "activations", "scene_samples", "visible_draws", "visible_primitives",
              "shadow_primitives"):
        row[f] = data.get(f, "")
    row["waypoints"] = len(data["visited"]) - data["visits_before_sample"]
    row["steal_pct"] = float(host["guest_steal_pct"])
    row["peak_rss_mib"] = int(host["peak_rss_kib"]) / 1024
    row["cpu_ms_per_frame"] = ""
    if host["sample_cpu_s"]:
        require(abs(float(host["sample_wall_s"]) - row["sample_seconds"]) < 1, "Buffered sample markers")
        row["cpu_ms_per_frame"] = 1000 * float(host["sample_cpu_s"]) / row["intervals"]
    return row


def read_archive(source):
    rows = []
    traces = set()
    packs = {}
    with zipfile.ZipFile(source) as z, TemporaryDirectory() as work:
        names = z.namelist()
        expected = {"host.csv"}
        for host in csv.DictReader(io.StringIO(z.read("host.csv").decode("utf-8"))):
            basename = host["name"]
            version = basename.split("/")[0]
            require(packs.setdefault(version, host["pck_sha256"]) == host["pck_sha256"], "Mixed PCK")
            for ext in [".json", ".csv"]:
                key = basename + ext
                require(key not in expected, "Repeated record")
                expected.add(key)
                (Path(work) / ("sample" + ext)).write_bytes(z.read(key))
            trace = hashlib.sha256(z.read(basename + ".csv")).digest()
            require(trace not in traces, "Duplicate intervals")
            traces.add(trace)
            rows.append(read_run(Path(work) / "sample.json", host))
        require(len(names) == len(expected) and set(names) == expected, "Unexpected archive entries")
    print("Verified", len(rows), "records,", sum(r["intervals"] for r in rows), "intervals")
    print("Scenario exits", {x: sum(r["exit"] == x for r in rows) for x in [0, 5]}, "PCKs", packs)
    return sorted(rows, key=lambda r: (r["profile"], r["mode"], r["version"], r["run"]))


def compare(rows):
    for key in sorted({r["profile"] for r in rows}):
        for mode in ("tdm", "demolition"):
            group = [r for r in rows if r["profile"] == key and r["mode"] == mode]
            old, new = [[r for r in group if r["version"] == v] for v in (OLD, NEW)]
            for lst in (old, new):
                require([r["run"] for r in lst] == [1, 2, 3], f"Incomplete set {key} / {mode}")
            # Never pool intervals or discard a slow trial. Show descriptive
            # medians even for partial routes, but omit their comparison.
            out = dict(profile=key, mode=mode, quality=old[0]["quality"], pixels=old[0]["pixels"])
            for name, lst in (("old", old), ("new", new)):
                out[name + "_completed"] = sum(r["exit"] == 0 for r in lst)
                for field in ("avg_fps", "p95_ms", "p99_ms", "steal_pct", "peak_rss_mib", "cpu_ms_per_frame"):
                    values = [r[field] for r in lst]
                    out[name + "_" + field] = "" if "" in values else median(values)
            out["new_simulation_hz"] = median(r["simulation_hz"] for r in new)
            for field in ("avg_fps", "p95_ms", "cpu_ms_per_frame"):
                a, b = out["old_" + field], out["new_" + field]
                out["delta_pct_" + field] = 100 * (b / a - 1) if a and b and not any(r["exit"] for r in group) else ""
            yield out


def table(path, rows, write):
    buffer = io.StringIO(newline="")
    writer = csv.DictWriter(buffer, rows[0].keys(), lineterminator="\n")
    writer.writeheader()
    for row in rows:
        writer.writerow({k: round(v, 4) if isinstance(v, float) else v for k, v in row.items()})
    if write:
        path.write_bytes(buffer.getvalue().encode("utf-8"))
    require(path.read_text(encoding="utf-8") == buffer.getvalue(), "Table mismatch: " + path.name)
    print(path.name, len(rows), "rows matched")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write", action="store_true", help="Regenerate the two CSV files")
    args = parser.parse_args()
    runs = read_archive(HERE / "frames.zip")
    comparisons = list(compare(runs))
    table(HERE / "runs.csv", runs, args.write)
    table(HERE / "profiles.csv", comparisons, args.write)
