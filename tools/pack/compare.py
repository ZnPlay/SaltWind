"""Optional native comparison of stock and compact PCKs in an isolated CI directory."""
import json
import os
from pathlib import Path
import platform
import statistics
import subprocess


def sample(binary, number):
    log = Path(f"sample-{number}.log")
    log.unlink(missing_ok=True)
    command = [str(binary.absolute()), "--headless", "--fixed-fps", "60", "--quit-after", "15000",
               "--log-file", log.name, "--", "--measure"]
    result = subprocess.run(command, timeout=180)
    text = log.read_text(encoding="utf-8")
    if result.returncode or any(msg in text for msg in ("ERROR:", "orphaned nodes", "were leaked")):
        raise RuntimeError(f"{binary.name} exited {result.returncode}\n{text[-3000:]}")
    state, = [json.loads(line[6:]) for line in text.splitlines() if line.startswith("STATE ")]
    timing, = [json.loads(line[7:]) for line in text.splitlines() if line.startswith("TIMING ")]
    if timing["ticks"] != 7200 or min(timing["mean_us"], timing["p95_us"]) <= 0:
        raise ValueError(f"Invalid timing data for {binary.name}")
    print(f"{binary.name} run {number}: {timing}")
    return state, timing


def main():
    if os.name == "nt":
        stock, probe = Path("stock.exe"), Path("probe.exe")
    else:
        stock, probe = Path("stock"), Path("probe")
        Path("godot_macos_release." + platform.machine()).replace(stock)
        stock.chmod(0o755)
    # Reverse the order for the second pair to reduce warm-up and host load bias.
    times = {stock: [], probe: []}
    expected = None
    for number, binary in enumerate((stock, probe, probe, stock), 1):
        state, timing = sample(binary, number)
        if expected is None:
            expected = state
        if state != expected:
            raise RuntimeError(f"Gameplay mismatch in run {number}\n{expected}\n{state}")
        times[binary].append(timing)
    print(f'Identical outcomes, {len(expected["visits"])} visits, {expected["shots"]} player shots, '
          f'{len(expected["rounds"])} completed rounds.')
    for metric in ("mean_us", "p95_us"):
        a, b = [statistics.mean(t[metric] for t in samples) for samples in times.values()]
        print(f"{metric} official {a:.2f}, compact {b:.2f}, change {(b / a - 1) * 100:+.2f}%")


if __name__ == "__main__":
    main()
