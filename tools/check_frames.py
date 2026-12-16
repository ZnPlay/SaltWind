"""Independently verify the raw intervals of completed Saltwind Release runs."""
import argparse
import csv
import json
import math
from pathlib import Path
import sys


def require(condition, reason):
    if not condition:
        raise ValueError(reason)


def verify(path):
    report = json.loads(path.read_text(encoding="utf-8"))
    require(report["completed"] and report["release"] and not report["quick"], "Incomplete or quick run")
    require(report["mode"] == "tdm" and report["bots"] == 9 and report["pulses"] > 0, "Load mismatch")
    require(report["vsync_mode"] == 0 and report["fps_limit"] == 0, "Frame limiter enabled")
    require(report["warmup_seconds"] >= 30 and report["sample_seconds"] >= 120, "Run too short")
    visits = report["visited"]
    require(report["route_complete"] and 0 <= report["visits_before_sample"] <= len(visits) - 4,
            "Less than a full route in the sample")
    previous = 0
    for index, visit in enumerate(visits):
        require(visit["room"] == "WMAB"[index % 4] and previous < visit["tick"] <= report["tick"],
                f"Unexpected waypoint {index + 1}")
        previous = visit["tick"]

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
    for field, actual in values.items():
        require(math.isclose(actual, report[field], rel_tol=0, abs_tol=1e-6),
                f"{field} is {report[field]}, recomputed {actual}")
    size = "x".join(str(n) for n in report["internal_px"])
    summary = " ".join(f"{k}={round(v, 3)}" for k, v in values.items())
    print(f"OK {path.name} {report['renderer']} {report['quality']} {size} n={count} {summary}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("paths", type=Path, nargs="+", help="JSON file or directory of tdm-*.json runs")
    errors = 0
    for item in parser.parse_args().paths:
        paths = sorted(item.glob("tdm-*.json")) if item.is_dir() else [item]
        if not paths:
            parser.error(f"No tdm-*.json files in {item}")
        for path in paths:
            try:
                verify(path)
            except (OSError, KeyError, ValueError, TypeError, csv.Error) as error:
                print(f"FAIL {path}: {error}", file=sys.stderr)
                errors += 1
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
