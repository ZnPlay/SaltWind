"""Summarize the archived probes without importing Godot or rerunning AI."""
import csv
import json
import math
from pathlib import Path
from statistics import mean, median

HERE = Path(__file__).resolve().parent


def csv_rows(name):
    with (HERE / name).open(encoding="utf-8", newline="") as src:
        return list(csv.DictReader(src))


def matches(name):
    rows = [json.loads(line) for line in (HERE / name).read_text(encoding="utf-8").splitlines()]
    for r in rows:
        assert r["ok"] and r["players"] == 10 and r["recovery"] == 0 and r["signals"] == 1
        for i in (0, 1):
            assert 0 <= r["headshots"][i] <= r["head_hits"][i] <= r["hits"][i] <= r["shots"][i]
            assert r["headshots"][i] <= r["kills"][i]
        if r["mode"] == 1:
            assert 5 <= len(r["rounds"]) <= 9 and r["score"][r["winner"]] == 5
            assert [sum(x["team"] == k for x in r["rounds"]) for k in (0, 1)] == r["score"]
        else:
            assert max(r["score"]) >= 50 or r["tick"] == 28800
            assert r["score"] == r["kills"]
    return rows


def stance():
    velocities = {"walk": (0, -3), "run": (0, -5.5), "back": (0, 5.5), "strafe": (5.5, 0), "sneak": (0, -2)}
    for edition in ("090", "0100"):
        data = csv_rows(f"stance-{edition}.csv")
        assert len(data) == 2400
        for name, (x, z) in velocities.items():
            samples = []
            head = []
            for foot in (0, 1):
                seq = [{k: float(v) for k, v in row.items() if k != "profile"}
                       for row in data if row["profile"] == name and int(row["foot"]) == foot
                       and int(row["tick"]) >= 46]
                for a, b in zip(seq, seq[1:]):
                    head.append(b["head_error"] * 1000)
                    if max(a["y"], b["y"]) < 0.0995 and max(abs(a["tilt"]), abs(b["tilt"])) < 0.01:
                        dx = b["x"] - a["x"] + x / 60
                        dz = b["z"] - a["z"] + z / 60
                        samples.append(1000 * math.hypot(dx, dz))
            print(f"stance {edition} {name} n={len(samples)} mean={mean(samples):.2f} "
                  f"max={max(samples):.2f} head={max(head):.2f} mm")


def aim():
    for edition in ("090", "initial", "0100"):
        data = [{k: int(v) for k, v in r.items()} for r in csv_rows(f"aim-{edition}.csv")]
        keys = {(r["level"], r["strafe"], r["distance"], r["seed"]) for r in data}
        assert len(data) == len(keys) == 768
        for level in range(4):
            rows = [r for r in data if r["level"] == level]
            ticks = [r["tick100"] for r in rows if r["tick100"]]
            strip = sum(r["strip"] for r in rows) / sum(r["shots"] for r in rows)
            print(f"aim {edition} level={level} strip={strip:.1%} lethal={len(ticks)}/{len(rows)} "
                  f"median={median(ticks)} ticks")
            if edition == "initial":
                continue
            first = [r["first"] for r in rows]
            assert min(first) > 0 and len(first) == 192
            assert all(r["first"] <= r["tick100"] <= 180 or not r["tick100"] for r in rows)
            one_shot = sum(r["first"] == r["tick100"] for r in rows)
            print(f"exposure {edition} level={level} first (min, median, max) ticks="
                  f"{min(first)}/{median(first)}/{max(first)} first round lethal={one_shot} "
                  f"within 30/60/180 ticks={[sum(t <= n for t in ticks) for n in (30, 60, 180)]}")
            if edition == "0100":
                for distance in (8, 16, 28):
                    groups = [[r for r in rows if r["distance"] == distance and r["strafe"] == s]
                              for s in (0, 1)]
                    assert all(len(g) == 32 for g in groups)
                    counts = [sum(0 < r["tick100"] <= 60 for r in g) for g in groups]
                    print(f"within 60 ticks level={level} {distance}m static/moving={counts} n=32")
    for edition in ("090", "0100"):
        data = csv_rows(f"groups-{edition}.csv")
        assert len(data) == 152 and sum(int(r["n"]) for r in data) == 38912
        for profile in ("hip", "hold", "crouch", "run", "burst", "air"):
            rows = [r for r in data if r["weapon"] == "AR-30" and r["profile"] == profile]
            assert [int(r["shot"]) for r in rows] == list(range(1, 13))
            inside = sum(int(r["inside"]) for r in rows) / (12 * 256)
            print(f"groups {edition} AR-30 {profile} inside={inside:.1%} "
                  f"peak={rows[-1]['peak_deg']} deg return={rows[-1]['return_ticks']} ticks")


def sight_window():
    rows = csv_rows("sight-window.csv")
    assert len(rows) == 234
    for weapon in ("AR-30", "SR-5", "P-12"):
        for dist in (8, 16, 28):
            for action, steps in (("raise", 19), ("brake", 7)):
                group = [r for r in rows if r["weapon"] == weapon and int(r["metres"]) == dist
                         and r["input"] == action]
                assert [int(r["ticks"]) for r in group] == list(range(steps))
                for row in group:
                    counts = [int(row[k]) for k in ("first_head", "first_body", "miss")]
                    assert min(counts) >= 0 and sum(counts) == int(row["trials"]) == 256
                hits = [int(r["first_head"]) for r in group]
                assert hits == sorted(hits)
                print(f"sight {weapon} {dist}m {action} first 256/256 at step {hits.index(256)} "
                      f"head hits={hits}")


def displayed():
    rows = csv_rows("displayed-hits.csv")
    assert len(rows) == 720
    for rate, n in ((30, 16), (60, 32), (90, 32), (120, 32), (144, 32)):
        tests = [r for r in rows if int(r["rate"]) == rate]
        assert len(tests) == n * 5
        times = {int(r["frame_tick"]) for r in tests}
        assert len(times) == n and min(times) >= 21 and max(times) <= 52
        keys = {(t, offset) for t in times for offset in (-19, -7, 0, 7, 19)}
        old = [0, 0, 0]
        new = [0, 0, 0]
        for r in tests:
            offset, t = int(r["offset_cm"]), int(r["frame_tick"])
            keys.remove((t, offset))
            assert int(r["shot_tick"]) == t + 1
            assert 0 <= float(r["x_px"]) < 640 and 0 <= float(r["y_px"]) < 360
            assert int(r["expected_head"]) == int(abs(offset) in (0, 7)) == int(r["presented"])
            i = (0, 7, 19).index(abs(offset))
            old[i] += int(r["after_movement"])
            new[i] += int(r["presented"])
        assert not keys and new == [n, 2 * n, 0]
        print(f"displayed fixed={rate} views={n} head hits center/7cm/19cm before={old} now={new}")


def tracking():
    rows = csv_rows("tracking.csv")
    assert len(rows) == 270
    readings = {}
    for r in rows:
        key = (r["tier"], int(r["metres"]), float(r["metres_per_second"]), int(r["direction"]), r["aim"])
        counts = tuple(int(r[name]) for name in ("head", "body", "miss"))
        assert key not in readings and min(counts) >= 0 and sum(counts) == int(r["attempts"]) == 128
        readings[key] = counts
    cases = ("now", "past_1", "past_2", "past_3", "project_2")
    for dist in (8, 16, 28):
        for speed in (2.0, 3.0, 5.5):
            scores = []
            for name in cases:
                heads = 0
                for sign in (-1, 1):
                    group = [readings[(t, dist, speed, sign, name)] for t in ("low", "medium", "high")]
                    assert group[0] == group[1] == group[2]
                    heads += group[0][0]
                scores.append(heads)
            assert scores[0] == 256
            print(f"tracking {dist}m {speed}m/s head hits per tier and 256 rounds {dict(zip(cases, scores))}")


def follow_up():
    rows = csv_rows("follow-up.csv")
    assert len(rows) == 160 and sum(int(r["tries"]) for r in rows) == 40960
    for weapon, size, interval in (("AR-30", 1, 8), ("AR-30", 3, 8), ("AR-30", 6, 8),
                                   ("SR-5", 1, 78), ("P-12", 1, 14)):
        shots = [r for r in rows if r["weapon"] == weapon and int(r["volley"]) == size]
        last = interval + (32 if weapon == "AR-30" else 12)
        assert [int(r["tap_tick"]) for r in shots] == list(range(interval - 7, last + 1))
        for row in shots:
            counts = [int(row[k]) for k in ("head", "body", "miss", "no_shot")]
            assert min(counts) >= 0 and sum(counts) == int(row["tries"]) == 256
            tap = int(row["tap_tick"])
            assert int(row["fire_tick"]) == (0 if tap < interval - 5 else max(tap, interval))
            assert counts[-1] == (256 if tap < interval - 5 else 0)
        head = [int(r["head"]) for r in shots if int(r["tap_tick"]) >= interval]
        assert head == sorted(head)
        print(f"follow-up {weapon} volley={size} first queued tap={interval - 5} "
              f"fires at {interval} ticks first 256/256 at {interval + head.index(256)} "
              f"head hits after cooldown={head}")


def sidearm():
    rows = csv_rows("sidearm.csv")
    cases = ("draw", "draw_ads", "cancel_ads", "reload_ads")
    expected = {(gun, d, aim, act) for gun in ("AR-30", "SR-5") for d in (8, 16, 28)
                for aim in ("chest", "head") for act in cases}
    signatures = {}
    assert len(rows) == len(expected)
    for r in rows:
        gun, distance, aim, act = r["primary"], int(r["metres"]), r["aim"], r["action"]
        expected.remove((gun, distance, aim, act))
        start, interval = int(r["first_tick"]), int(r["interval"])
        first, gap = {"AR-30": (124, 8), "SR-5": (167, 78)}[gun]
        assert (start, interval) == {"draw": (15, 14), "draw_ads": (23, 14),
                                     "cancel_ads": (53, 14), "reload_ads": (first, gap)}[act]
        n = int(r["trials"])
        hits = [int(r[k]) for k in ("first_head", "first_body")]
        kills = [int(r[f"lethal_{i}"]) for i in range(1, 5)]
        assert n == 256 and min(hits + kills) >= 0 and max(sum(hits), sum(kills)) <= n
        if act != "reload_ads":
            assert kills[0] == 0 and kills[1] <= sum(hits)
            key = (distance, aim, "draw" if act == "draw" else "raised")
            assert signatures.setdefault(key, hits + kills) == hits + kills
            if gun == "SR-5":
                continue
        else:
            assert kills[0] == (sum(hits) if gun == "SR-5" else hits[0])
        reached = next((i for i in range(4) if 2 * sum(kills[:i+1]) >= n), None)
        median_tick = start + reached * interval if reached is not None else "beyond four shots"
        print(f"empty {gun} {distance}m {aim} {act} first={start} first head/body={hits} "
              f"100 damage on shots 1/2/3/4={kills} beyond four={n-sum(kills)} median tick={median_tick}")
    assert not expected


def gait_alignment():
    rows = csv_rows("gait-alignment.csv")
    assert [int(r["tick"]) for r in rows] == list(range(1, 290))
    offsets = []
    for row in rows:
        tick = int(row["tick"])
        assert float(row["move_z"]) == (-1.0 if tick <= 164 else 0.0)
        assert float(row["move_x"]) == (1.0 if 165 <= tick <= 218 else 0.0)
        assert int(row["walk"]) == (tick <= 94 or tick > 164)
        assert int(row["focus"]) == (tick >= 165)
        assert int(row["crouch"]) == int(row["crouched"]) == (tick >= 241)
        dx, dy, dz = (float(row[f"{k}_0100"]) - float(row[f"{k}_090"]) for k in "xyz")
        assert all(math.isfinite(v) for v in (dx, dy, dz))
        offsets.append((math.hypot(dx, dy, dz), math.hypot(dx, dz), tick))
    peak, _, tick = max(offsets)
    side = max(sample[1] for sample in offsets)
    print(f"gait replay ticks={len(rows)} max 3D difference={peak * 1000:.5f} mm at tick {tick} "
          f"max horizontal difference={side * 1000:.5f} mm")


def play_slots(data, label):
    # One ordinary match per side, mode, opponent level and starting seed.
    # The slot normally filled by a human is controlled by a medium bot.
    for mode in (0, 1):
        for level in range(4):
            rows = [r for r in data if r["group"] == "play" and r["mode"] == mode
                    and r["levels"][1 - r["side"]] == level]
            assert len(rows) == 6
            assert {(r["side"], r["seed"]) for r in rows} == {
                (team, seed) for team in (0, 1) for seed in range(42001, 42004)}
            assert all(r["levels"][r["side"]] == 1 for r in rows)
            wins = sum(r["side"] == r["winner"] for r in rows)
            draws = sum(r["winner"] < 0 for r in rows)
            scores = [sum(r["score"][r["side"] ^ opposite] for r in rows) for opposite in (0, 1)]
            print(f"{label} slot=medium mode={mode} opponents={level} wins={wins}/6 "
                  f"draws={draws} points={scores[0]}/{scores[1]}")


def adjacent(data, label, size):
    for mode in (0, 1):
        for low in range(3):
            rows = [r for r in data if r["mode"] == mode and sorted(r["levels"]) == [low, low+1]]
            assert len(rows) == size
            assert {(r["seed"], r["levels"].index(low)) for r in rows} == {
                (seed, team) for seed in range(42001, 42001 + size // 2) for team in (0, 1)}
            lower = mean(r["score"][r["levels"].index(low)] for r in rows)
            higher = mean(r["score"][r["levels"].index(low+1)] for r in rows)
            wins = sum(r["winner"] == r["levels"].index(low+1) for r in rows)
            draws = sum(r["winner"] == -1 for r in rows)
            print(f"{label} mode={mode} {low} vs {low+1} score={lower:.3f}/{higher:.3f} "
                  f"higher={wins} draws={draws} n={size} "
                  f"median_tick={median(r['tick'] for r in rows)} "
                  f"shutouts={sum(0 in r['score'] for r in rows)}")


def last_tick(batch):
    end = json.loads((HERE / "last-tick.json").read_text(encoding="utf-8"))
    row = end["match"]
    assert row == batch[57] and row["index"] == 57 and row["signals"] == 1
    assert [r["index"] for r in batch if r["mode"] == 0 and max(r["score"]) > 50] == [57]
    finish = end["finish"]
    events = finish["events"]
    assert len(events) == 2 and len({e["victim"] for e in events}) == 2
    assert all(5 <= e["source"] < 10 and 0 <= e["victim"] < 5 for e in events)
    assert finish["before"] == [25, 49] and row["score"] == [25, 51]
    print(f"last tick={row['tick']} score={finish['before']} -> {row['score']} "
          f"kills={len(events)} headshots={sum(e['headshot'] for e in events)} "
          f"signals={row['signals']}")


def check_replays(batch):
    samples = [json.loads(l) for l in (HERE / "paths.jsonl").read_text(encoding="utf-8").splitlines()]
    assert [r["match"]["index"] for r in samples] == [21, 159, 180, 261]
    assert sum(r["repaths"] for r in batch) == 5
    for sample in samples:
        row = sample["match"]
        assert row == batch[row["index"]] and len(sample["paths"]) == row["repaths"]
        for event in sample["paths"]:
            start, stop = [json.loads("[" + event[k][1:-1] + "]") for k in ("origin", "end")]
            assert event["outcome"] == "moved" and math.dist(start, stop) > .70
            print(f"repath index={row['index']} tick={event['tick']} actor={event['actor']} "
                  f"displacement={math.dist(start, stop):.3f} m after {event['after']} ticks")
    trade = samples[-1]["trade"]
    result = samples[-1]["match"]["rounds"][2]
    assert trade["5365"]["alive"] == [0, 7] and trade["5366"]["alive"] == []
    assert {tuple(k[:2]) for k in trade["5366"]["kills"]} == {(0, 7), (7, 0)}
    assert trade["5365"]["site"] == trade["5366"]["site"] == result["site"] == 1
    assert result["tick"] == 5366 and result["team"] == 1
    print("simultaneous kills: index=261 round=3 tick=5366 site=B T wins")


def site_outcomes(label, rows):
    # A missing activation is not a failed disarm. Compare fractions only
    # within seeds that reached both sites, pooling the two player slots.
    seeds = sorted({r["seed"] for r in rows})
    assert len(seeds) == 20
    counts = {s: [[0, 0], [0, 0]] for s in seeds}
    before, after = [0, 0], [0, 0]
    for match in rows:
        for rd in match["rounds"]:
            site = rd["site"]
            if site < 0:
                assert rd["activated_by"] < 0 and rd["disarmed_by"] < 0
                before[rd["team"]] += 1
                continue
            assert site in (0, 1) and rd["activated_by"] >= 0
            disarmed = rd["disarmed_by"] >= 0
            assert disarmed == (rd["team"] == 0)
            after[rd["team"]] += 1
            pair = counts[match["seed"]][site]
            pair[0] += disarmed
            pair[1] += 1
    ratios = []
    for site in (0, 1):
        won, active = (sum(pair[site][k] for pair in counts.values()) for k in (0, 1))
        ratios.append(f"{won}/{active} ({won/active:.1%})" if active else "no activations")
    outcomes = []
    for (a, na), (b, nb) in counts.values():
        diff = a * nb - b * na
        outcomes.append("missing" if not na or not nb else "A" if diff > 0 else "B" if diff < 0 else "=")
    print(f"{label} CT/T before={before} after={after} disarmed A={ratios[0]} B={ratios[1]} "
          f"seeds A higher/B higher/tie/missing="
          f"{[outcomes.count(item) for item in ('A', 'B', '=', 'missing')]}")


def peers(data):
    expected = {(mode, level, seed, side) for mode in range(2) for level in range(4)
                for seed in range(44001, 44021) for side in range(2)}
    assert len(data) == len(expected)
    for r in data:
        assert r["group"] == "peers" and r["levels"][0] == r["levels"][1]
        expected.remove((r["mode"], r["levels"][0], r["seed"], r["side"]))
        if r["mode"] == 1:
            assert r["activations"] == sum(x["site"] >= 0 for x in r["rounds"])
            assert r["disarms"] == sum(x["disarmed_by"] >= 0 for x in r["rounds"])
            if r["levels"][0] < 2:
                assert r["rotations"] == 0
    assert not expected
    for mode in (0, 1):
        for level in range(4):
            rows = [r for r in data if r["mode"] == mode and r["levels"][0] == level]
            wins = [sum(r["winner"] == k for r in rows) for k in (0, 1, -1)]
            score = [sum(r["score"][k] for r in rows) for k in (0, 1)]
            hits, shots, heads, kills = [sum(sum(r[k]) for r in rows)
                                       for k in ("hits", "shots", "headshots", "kills")]
            print(f"peers mode={mode} level={level} CT/T/draw={wins} score={score} "
                  f"hit={hits}/{shots} ({hits/shots:.1%}) head kills={heads}/{kills} ({heads/kills:.1%})")
            # A pair has the same seed, level and mode. Only the player slot changes sides.
            pairs = [sum(r["winner"] == 0 for r in rows if r["seed"] == seed)
                     for seed in range(44001, 44021)]
            assert sum(pairs) == wins[0]
            print(f"peers mode={mode} level={level} CT wins per seed 2/1/0: "
                  f"{pairs.count(2)}/{pairs.count(1)}/{pairs.count(0)}")
            if mode == 1:
                rounds = [rd for r in rows for rd in r["rounds"]]
                print(f"peers demolition level={level} rounds={len(rounds)} "
                      f"activations={sum(r['activations'] for r in rows)} "
                      f"disarms={sum(r['disarms'] for r in rows)} "
                      f"rotations={sum(r['rotations'] for r in rows)}")
                site_outcomes(f"peers level={level}", rows)
    demo = [r for r in data if r["mode"] == 1]
    for k in ("rotations", "activations", "disarms", "expired_tasks", "replans", "recovery"):
        print("peers demolition", k, sum(r[k] for r in demo))


def peer_paths(data):
    def key(row):
        return row["mode"], row["levels"][0], row["seed"], row["side"]

    corner = (0, 0, 44004, 1)
    expected = {key(r): r for r in data if r["repaths"] > 0 or key(r) == corner}
    assert expected[corner]["repaths"] == 0
    for line in (HERE / "peer-paths.jsonl").read_text(encoding="utf-8").splitlines():
        case = json.loads(line)
        row = case["match"]
        assert row == expected.pop(key(row))
        assert len(case["paths"]) == row["repaths"] and not case["trade"]
        for event in case["paths"]:
            start, end = [json.loads("[" + event[k][1:-1] + "]") for k in ("origin", "end")]
            distance = math.dist(start, end)
            assert event["outcome"] in ("moved", "eliminated", "round_end")
            if event["outcome"] == "moved":
                assert distance > .70
            elif event["outcome"] == "round_end":
                assert distance <= .70 and row["mode"] == 1
                assert any(rd["tick"] == event["tick"] + event["after"] for rd in row["rounds"])
            print(f"peer retry level={row['levels'][0]} seed={row['seed']} side={row['side']} "
                  f"tick={event['tick']} actor={event['actor']} {event['outcome']} "
                  f"after {event['after']} ticks ({distance:.3f} m)")
    assert not expected


def squad_pairs(data):
    expected = {(level, seed, side) for level in (2, 3)
                for seed in range(46001, 46021) for side in (0, 1)}
    for row in data:
        assert row["group"] == "squads" and row["mode"] == 1 and row["side"] == 0
        assert row["levels"][0] == row["levels"][1]
        expected.remove((row["levels"][0], row["seed"], row["advanced"]))
        assert row["advanced"] == 0 or row["rotations"] == 0
    assert not expected
    for level in (2, 3):
        rows = [r for r in data if r["levels"][0] == level]
        for team in (0, 1):
            tests = [r for r in rows if r["advanced"] == team]
            wins = sum(r["winner"] == team for r in tests)
            scores = [sum(r["score"][i] for r in tests) for i in (team, 1 - team)]
            counts = [sum(r[k] for r in tests) for k in ("activations", "disarms", "rotations")]
            print(f"coordination level={level} advanced={team} wins={wins}/{len(tests)} "
                  f"rounds={scores} activations/disarms/rotations={counts}")
        pairs = [sum(r["advanced"] == r["winner"] for r in rows if r["seed"] == seed)
                 for seed in range(46001, 46021)]
        print(f"coordination level={level} sweep/split/no wins: "
              f"{pairs.count(2)}/{pairs.count(1)}/{pairs.count(0)}")


def squad_controls(one_side, both_sides):
    # -1 = neither, 0 = only CT, 1 = only T, 2 = both. Hold the opponent's
    # condition, level, player slot and seed fixed when comparing each pair.
    assert len(both_sides) == 80 and len(one_side) == 80
    table = {}
    for r in one_side + both_sides:
        flag = r["advanced"]
        assert r["mode"] == 1 and r["side"] == 0 and r["levels"][0] == r["levels"][1]
        assert r["group"] == ("controls" if flag in (-1, 2) else "squads")
        assert flag in (0, 2) or r["rotations"] == 0
        assert r["activations"] == sum(rd["site"] >= 0 for rd in r["rounds"])
        assert r["disarms"] == sum(rd["disarmed_by"] >= 0 for rd in r["rounds"])
        table[r["levels"][0], flag, r["seed"]] = r
    assert len(table) == 160
    for level in (2, 3):
        groups = {flag: [table[level, flag, s] for s in range(46001, 46021)]
                  for flag in (-1, 0, 1, 2)}
        for flag, rows in groups.items():
            ct = sum(r["winner"] == 0 for r in rows)
            count = sum(len(r["rounds"]) for r in rows)
            events = [sum(r[k] for r in rows) for k in ("activations", "disarms", "rotations")]
            print(f"controls level={level} flag={flag} CT/T={ct}/{len(rows)-ct} "
                  f"rounds={count} activations/disarms/rotations={events}")
            site_outcomes(f"controls level={level} flag={flag}", rows)
        for team in (0, 1):
            for other, before, after in (("basic", -1, team), ("advanced", 1 - team, 2)):
                outcomes = [[r["winner"] == team for r in groups[k]] for k in (before, after)]
                gains = sum(not a and b for a, b in zip(*outcomes))
                losses = sum(a and not b for a, b in zip(*outcomes))
                start, end = map(sum, outcomes)
                assert end - start == gains - losses
                print(f"paired level={level} team={team} opponent={other} "
                      f"wins={start} -> {end} gained={gains} lost={losses} n=20")


def retakes(controls):
    expected = {(r["levels"][0], r["seed"]): r for r in controls if r["advanced"] == 2}
    assert len(expected) == 40
    groups = {(level, site): [] for level in (2, 3) for site in (0, 1)}
    endings = {}
    for line in (HERE / "retakes.jsonl").read_text(encoding="utf-8").splitlines():
        data = json.loads(line)
        row = data["match"]
        level = row["levels"][0]
        assert row == expected.pop((level, row["seed"]))
        for rd, r in zip(row["rounds"], data["observations"], strict=True):
            if rd["site"] == -1:
                assert r["armed"] == r["entry"] == r["hold"] == -1 and r["peak"] == 0
                continue
            assert r["plan"] == rd["site"] and 0 < r["armed"] <= rd["tick"]
            assert 0 <= r["alive"][0] <= 5 and 1 <= r["alive"][1] <= 5
            if r["entry"] != -1:
                assert r["armed"] <= r["entry"] <= rd["tick"]
                assert all(0 <= a <= b for a, b in zip(r["entry_alive"], r["alive"], strict=True))
                assert r["entry_alive"][0] >= 1
            assert 0 <= r["peak"] <= 300 and (r["peak"] == 300) == (rd["disarmed_by"] >= 0)
            if r["peak"] > 0:
                assert r["armed"] <= r["entry"] <= r["hold"] <= rd["tick"]
                assert r["hold"] + r["peak"] - 1 <= rd["tick"]
                assert all(0 <= a <= b for a, b in zip(r["hold_alive"], r["entry_alive"], strict=True))
                assert r["hold_alive"][0] >= 1
                if r["peak"] == 300:
                    assert rd["tick"] - r["hold"] == 299
            else:
                assert r["hold"] == -1
            reason = rd["reason"]
            endings[reason] = endings.get(reason, 0) + 1
            groups[level, rd["site"]].append(r)
    assert not expected
    print("Rounds after activation, by final outcome:", endings)
    for (level, site), cases in groups.items():
        ct, t = (mean(r["alive"][team] for r in cases) for team in (0, 1))
        down = sum(r["alive"][0] < r["alive"][1] for r in cases)
        entered = sum(r["entry"] >= 0 for r in cases)
        attempted = sum(r["peak"] > 0 for r in cases)
        won = sum(r["peak"] == 300 for r in cases)
        print(f"retake level={level} site={'AB'[site]} mean alive CT/T={ct:.2f}/{t:.2f} "
              f"CT outnumbered={down}/{len(cases)} activated/entered/held/disarmed="
              f"{len(cases)}/{entered}/{attempted}/{won}")
        with_t = [sum(r[field] >= 0 and r[field + "_alive"][1] > 0 for r in cases)
                  for field in ("entry", "hold")]
        wins_under_threat = sum(r["peak"] == 300 and r["hold_alive"][1] > 0 for r in cases)
        results = f"{wins_under_threat}/{with_t[1]}" if with_t[1] else "no such holds"
        print(f"  T alive at first entry={with_t[0]}/{entered}, first hold={with_t[1]}/{attempted}, "
              f"successful after starting with T alive={results}")
        # The most frequent personnel count at activation in these games.
        subset = [r for r in cases if r["alive"] == [2, 3]]
        print(f"  Two CT vs three T at activation: {len(subset)} activated, "
              f"{sum(r['entry'] >= 0 for r in subset)} entered, "
              f"{sum(r['peak'] == 300 for r in subset)} disarmed")
        print("  Interrupted holds in lost rounds (longest uninterrupted hold, ticks):",
              [r["peak"] for r in cases if 0 < r["peak"] < 300])


def animated_poses(batch):
    def samples(phase):
        rows = (HERE / f"poses-{phase}.jsonl").read_text(encoding="utf-8").splitlines()
        return [json.loads(line) for line in rows]

    # These two historical runs use the same trajectories as each other.
    # Spawn synchronization subsequently changed some routes and results.
    baseline, fixed = samples("before"), samples("stance")
    assert len(baseline) == len(fixed) == 2
    for a, b in zip(baseline, fixed):
        a["match"].pop("signature")
        b["match"].pop("signature")
        assert a["match"] == b["match"]
        old, new = a["measurements"], b["measurements"]
        assert all(v == new[k] for k, v in old.items() if k not in ("changing_out", "changing_max"))
        assert new["changing_out"] == new["head_out"] == new["invalid"] == 0
        print(f"stance A/B index={a['match']['index']} poses={old['poses']} "
              f"changing={old['transitions']} outside={old['changing_out']} -> {new['changing_out']} "
              f"max mm={old['changing_max']*1000:.2f} -> {new['changing_max']*1000:.2f}")

    current = samples("final")
    indices = (9, 30, 27, 42)
    assert len(current) == len(indices)
    for i, sample in zip(indices, current):
        assert sample["match"] == batch[i]
        result = sample["measurements"]
        assert result["poses"] == sum(result["levels"]) and min(result["levels"]) > 0
        assert result["head_out"] == result["changing_out"] == result["invalid"] == 0
        assert 0 <= result["instant_out"] <= result["transitions"] <= result["poses"]
        print(f"pose final index={i} poses={result['poses']} sloped={result['sloped']} "
              f"changing={result['transitions']} instant outside={result['instant_out']} "
              f"current outside={result['changing_out']} "
              f"max mm instant={result['instant_max'] * 1000:.2f} "
              f"current={result['changing_max'] * 1000:.2f} settled={result['head_max'] * 1000:.2f}")


def traces(batch):
    replay = (HERE / "squad-trace.jsonl").read_text(encoding="utf-8").splitlines()
    assert len(replay) == 4
    for raw, i in zip(replay, (30, 33, 42, 45)):
        record = json.loads(raw)
        row, frames = record["match"], record["frames"]
        assert row == batch[i] and row["index"] == i and record["step"] == 12
        assert len(frames) == len(row["rounds"])
        for sample, result in zip(frames, row["rounds"]):
            assert len(sample["roles"]) == 5
            assert all(len(moment) == 10 for moment in sample["positions"])
            assert len(sample["positions"]) == math.ceil((result["tick"] - sample["start"]) / 12)
        assert sum(len(f["rotate"]) for f in frames) == row["rotations"]
        shots, bursts, elevated = [sum(f[k] for f in frames) for k in ("shots", "bursts", "elevated")]
        side = 1 - row["side"]
        assert shots == row["shots"][side] and max(bursts, elevated) <= shots
        print(f"trace {i} rounds={len(frames)} shots={shots} bursts={bursts} "
              f"elevated={elevated} headshots={row['headshots'][side]} rotations={row['rotations']}")


if __name__ == "__main__":
    stance()
    gait_alignment()
    aim()
    sight_window()
    displayed()
    tracking()
    follow_up()
    sidearm()
    trials = matches("accuracy-ab.jsonl")
    for test in ("A", "B"):
        adjacent([r for r in trials if r["trial"] == test], test, 8)
    old = (HERE.parent / "v09" / "matches-42001.jsonl").read_text(encoding="utf-8")
    original = [json.loads(line) for line in old.splitlines()]
    assert len(original) == 288 and all(r["ok"] for r in original)
    play_slots(original, "0.9.0")
    adjacent([r for r in original if r["group"] == "pair"], "0.9.0", 40)
    linux = (HERE / "matches-linux.jsonl").read_bytes()
    assert linux == (HERE / "matches-windows-wine.jsonl").read_bytes()
    for label in ("linux", "windows-wine"):
        batch = matches(f"matches-{label}.jsonl")
        assert len(batch) == 288 and len({r["signature"] for r in batch}) == 1
        for a, b in zip(original, batch):
            assert all(a[k] == b[k] for k in ("index", "mode", "seed", "side", "levels", "group"))
        play_slots(batch, label)
        adjacent([r for r in batch if r["group"] == "pair"], label, 40)
        if label == "linux":
            last_tick(batch)
            check_replays(batch)
            traces(batch)
            animated_poses(batch)
    same_level = matches("peers.jsonl")
    peers(same_level)
    peer_paths(same_level)
    single = matches("squad-pairs.jsonl")
    squad_pairs(single)
    controls = matches("squad-controls.jsonl")
    squad_controls(single, controls)
    retakes(controls)
