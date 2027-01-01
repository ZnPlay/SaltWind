"""Run all 570 real matches in resumable blocks and verify same-seed side swaps."""
import argparse
from concurrent.futures import ThreadPoolExecutor
import json
import os
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "build" / "reports" / "matches"
GODOT = os.environ.get("GODOT_BIN", "godot")
BLOCK = 10
COUNT = 570


def require(condition, error):
    if not condition:
        raise ValueError(error)


def run_block(offset, seed, resume):
    log = OUT / f"{seed}-{offset:03}.txt"
    command = [GODOT, "--headless", "--fixed-fps", "60", "--path", ".",
               "--log-file", str(log.with_suffix(".log")), "--script", "res://tests/run.gd", "--",
               "--suite=matches", f"--seed={seed}", f"--offset={offset}",
               f"--count={BLOCK}", f"--resume={int(resume)}"]
    with log.open("w", encoding="utf-8") as output:
        result = subprocess.run(command, cwd=ROOT, stdout=output, stderr=subprocess.STDOUT, timeout=14400)
    lines = log.read_text(encoding="utf-8").splitlines()
    bad = any("ERROR:" in line or "were leaked" in line for line in lines)
    require(result.returncode == 0 and not bad, f"Failed block {offset}, see {log}")
    meta = next((json.loads(s[6:]) for s in lines if s.startswith("BATCH ")), None)
    summary = next((json.loads(s[8:]) for s in lines if s.startswith("SUMMARY ")), None)
    require(meta and summary and summary["cases"] == BLOCK and not summary["failures"], f"Invalid {log}")
    rows = {}
    for line in Path(meta["path"]).read_text(encoding="utf-8").splitlines():
        try:
            row = json.loads(line)
        except json.JSONDecodeError:  # Ignore an interrupted final line in an earlier run.
            continue
        if isinstance(row, dict) and row.get("signature") == meta["signature"]:
            rows[row["index"]] = row
    require(set(rows) == set(range(offset, offset + BLOCK)), f"Incomplete {log}")
    print(f"Completed {offset:03}–{offset+BLOCK-1:03} ({summary['elapsed_ms']/1000:.1f}s)", flush=True)
    return rows


def verify(rows, seed):
    require(len(rows) == COUNT and len({r["signature"] for r in rows}) == 1, "Mixed or incomplete runs")
    for i, r in enumerate(rows):
        require(r["ok"] and r["index"] == i and r["players"] == 10 and
                r["signals"] == 1 and r["recovery"] == 0 and r["tick"] > 0, f"Invalid row {i}")
        for side_id in [0, 1]:
            require(0 <= r["upstairs"][side_id] <= r["indoors"][side_id] and
                    len(set(r["rooms"][side_id])) <= r["indoors"][side_id],
                    f"Inconsistent indoor visits at {i}")
            require(0 <= r["headshots"][side_id] <= r["head_hits"][side_id] <= r["hits"][side_id]
                    <= r["shots"][side_id] and r["headshots"][side_id] <= r["kills"][side_id],
                    f"Inconsistent shooting totals at {i}")
        if i < 90:
            side = i // 15 % 2
            level = i // 3 % 5
            levels = [level, level]
            mode = i // 30
            value = seed + i % 3
        else:
            slot = i - 90
            mode = slot // 160
            lower = slot // 40 % 4
            levels = [lower + 1, lower] if slot % 2 == 0 else [lower, lower + 1]
            side = 0
            value = seed + slot // 2 % 20
        require((r["mode"], r["seed"], r["levels"], r["side"]) == (mode, value, levels, side),
                f"Incorrect pairing at {i}")
        if mode != 0:
            require(5 <= len(r["rounds"]) <= 9 and r["score"][r["winner"]] == 5 and
                    [sum(x["team"] == k for x in r["rounds"]) for k in [0,1]] == r["score"],
                    f"Incorrect rounds at {i}")
            if mode == 2:
                rooms = {(x["location"], x["upper"]) for x in r["rounds"]}
                rescues = [x for x in r["rounds"] if x["team"] == 0 and x["hostage_hp"] > 0]
                require(len(rooms) == len(r["rounds"]) and r["rescues"] == len(rescues)
                        and all(0 <= x["carrier"] < 10 for x in rescues),
                        f"Incorrect hostage locations or extractions at {i}")
                for entry in r["rounds"]:
                    hp = entry["hostage_hp"]
                    team = entry["killer_team"]
                    shooter = entry["killed_by"]
                    if hp == 0:
                        require(0 <= shooter < 10 and team == (side if shooter < 5 else 1 - side)
                                and entry["team"] == 1 - team,
                                f"Incorrect hostage death ruling at {i}")
                    else:
                        require(0 < hp <= 100 and team == shooter == -1, f"Invalid hostage state at {i}")
        else:
            require((max(r["score"]) >= 50 or r["tick"] == 28800) and r["score"] == r["kills"],
                    f"Incorrect deathmatch at {i}")
    for mode in range(3):
        played = [r for r in rows if r["mode"] == mode]
        for team in [0, 1]:
            places = {p for r in played for p in r["rooms"][team]}
            indoors = sum(r["indoors"][team] for r in played)
            upstairs = sum(r["upstairs"][team] for r in played)
            require(places, f"No indoor routes observed in mode {mode} for side {team}")
            print(f"mode={mode} team={team} buildings={len(places)} indoor_samples={indoors} upstairs={upstairs}")
    for offset in range(90, COUNT, 40):
        group = rows[offset:offset+40]
        wins = [sum(r["winner"] == k and r["levels"][k] > r["levels"][1-k] for r in group) for k in [0,1]]
        draws = sum(r["winner"] == -1 for r in group)
        points = sum(wins) + draws / 2
        print(f"mode={group[0]['mode']} higher_level={group[0]['levels'][0]} CT={wins[0]} T={wins[1]} "
              f"draws={draws} points={points}/40 goal=24")
        require(points >= 24, f"Skill target missed in mode {group[0]['mode']} for level {group[0]['levels'][0]}")
    print("Verified 30 combinations over 90 matches and 240 side-swapped pairs.")
    for key in ["activations", "disarms", "rescues", "rotations", "repaths", "replans", "expired_tasks", "recovery", "expanded"]:
        print(key, sum(r.get(key, 0) for r in rows))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--workers", type=int, default=1, choices=range(1,9))
    parser.add_argument("--seed", type=int, default=42001)
    parser.add_argument("--resume", action="store_true")
    parser.add_argument("--check", type=Path, help="Check an existing merged JSONL without running Godot")
    args = parser.parse_args()
    if args.check:
        rows = [json.loads(s) for s in args.check.read_text(encoding="utf-8").splitlines()]
    else:
        OUT.mkdir(parents=True, exist_ok=True)
        (ROOT/"build"/".gdignore").touch()
        subprocess.run([GODOT, "--headless", "--path", ".", "--import"], cwd=ROOT, check=True)
        with ThreadPoolExecutor(max_workers=args.workers) as pool:
            jobs = [pool.submit(run_block, i, args.seed, args.resume) for i in range(0, COUNT, BLOCK)]
            data = {}
            for job in jobs:
                data.update(job.result())
        rows = [data[i] for i in range(COUNT)]
        dest = OUT / f"matches-{args.seed}.jsonl"
        dest.write_text("".join(json.dumps(r, ensure_ascii=False, separators=(",", ":"))+"\n"
                                for r in rows), encoding="utf-8")
    verify(rows, args.seed)


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, KeyError, subprocess.SubprocessError) as error:
        sys.exit(f"Match verification failed: {error}")
