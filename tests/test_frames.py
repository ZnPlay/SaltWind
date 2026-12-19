"""Exercise the Release report audit with synthetic traces, never hardware claims."""
import io
import json
import tempfile
import unittest
from contextlib import redirect_stdout
from pathlib import Path

from tools import check_frames as audit


class FrameAudit(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.directory = Path(directory.name)
        self.log = io.StringIO()

    def write_run(self, n, **changes):
        mode = "tdm" if n % 2 == 0 else "demolition"
        path = self.directory / f"{mode}-{n}.json"
        # Keep elapsed time exactly 120 s, with a different trace on every run.
        durations = [25_000 + n, 25_000 - n] + [25_000] * 4798
        with path.with_suffix(".csv").open("w", encoding="utf-8") as stream:
            stream.write("interval,elapsed_us,frame_us\n")
            elapsed = 0
            for i, duration in enumerate(durations, 1):
                elapsed += duration
                stream.write(f"{i},{elapsed},{duration}\n")
        report = dict(
            game=audit.VERSION, engine="4.8-stable (official)", mode=mode, map="whitewell_v2",
            completed=True, release=True, quick=False, bots=9, pulses=50, activations=1,
            vsync_mode=0, fps_limit=0, warmup_seconds=30, sample_seconds=120, route_complete=True,
            visits_before_sample=0, tick=9000, clock_varies=True, sample_start_tick=1800,
            sample_start_pulses=2, intervals=4800, avg_fps=40, p95_ms=25, p99_ms=25,
            max_ms=25 + n / 1000, over_50_ms=0, simulation_hz=60, physics_hz=60, recoveries=0,
            seed=42001, cpu="Intel Core i5-1135G7", gpu="Intel(R) Iris(R) Xe Graphics",
            platform="Windows", driver="fixture", os_version="10.0.22631", architecture="x86_64",
            ram_bytes=16 * 2**30, api="Vulkan 1.3", renderer="mobile", backend="vulkan",
            window_px=[1280, 720], scale=1, power="ac", quality="low", internal_px=[1280, 720],
            auto_scale=False, occlusion=True, lod_threshold=2, msaa_3d=0, screen_aa=0,
            device_type=1, wine_environment=False, utc=f"test-{n}",
            visited=[dict(room=room, tick=2000 + i * 400) for i, room in enumerate("WMAB")],
        )
        report.update(changes)
        path.write_text(json.dumps(report), encoding="utf-8")
        return path

    def batch(self):
        with redirect_stdout(self.log):
            return [(path, audit.verify(path)) for path in (self.write_run(i) for i in range(6))]

    def test_two_modes_and_three_runs(self):
        runs = self.batch()
        with redirect_stdout(self.log):
            audit.compare_target("iris-xe", runs)
        with self.assertRaisesRegex(ValueError, "three runs"):
            audit.compare_target("iris-xe", runs[:-1])

    def test_recompute_from_csv(self):
        for field in ("max_ms", "avg_fps", "p95_ms", "p99_ms", "simulation_hz", "over_50_ms"):
            with self.subTest(field=field), self.assertRaisesRegex(ValueError, field):
                audit.verify(self.write_run(0, **{field: 99}))
        path = self.write_run(0)
        path.with_suffix(".csv").write_text("interval,elapsed_us,frame_us\n1,100,1\n", encoding="utf-8")
        with self.assertRaisesRegex(ValueError, "Invalid interval"):
            audit.verify(path)

    def test_reject_invalid_sampling(self):
        for change in (dict(quick=True), dict(release=False), dict(clock_varies=False),
                       dict(visits_before_sample=2), dict(sample_start_pulses=50), dict(activations=0)):
            with self.subTest(change=change), self.assertRaises(ValueError):
                audit.verify(self.write_run(1, **change))

    def test_emulation_and_mixed_settings(self):
        for changes in (dict(wine_environment=True), dict(device_type=4), dict(gpu="llvmpipe"),
                        dict(auto_scale=True), dict(screen_aa=1), dict(recoveries=1)):
            runs = self.batch()
            runs[-1][1].update(changes)
            with self.subTest(changes=changes), self.assertRaises(ValueError):
                audit.compare_target("iris-xe", runs)

    def test_duplicate_trace_and_slow_simulation(self):
        runs = self.batch()
        runs[-1][1]["simulation_hz"] = 59.0
        with self.assertRaisesRegex(ValueError, "60 Hz"):
            audit.compare_target("iris-xe", runs)
        runs[-1] = runs[1]
        with self.assertRaisesRegex(ValueError, "Repeated run"):
            audit.compare_target("iris-xe", runs)


if __name__ == "__main__":
    unittest.main()
