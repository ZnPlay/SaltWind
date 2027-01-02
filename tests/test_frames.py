"""Synthetic fixtures for the numeric acceptance gate. No hardware results."""
import contextlib
import io
import json
from pathlib import Path
import runpy
import tempfile
import unittest

checker = runpy.run_path(str(Path(__file__).resolve().parents[1] / "tools/check_frames.py"))


class FrameChecks(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.reference = dict(
            game="1.3.6", engine="4.8-stable (SaltWind)", map="whitewell_v6", seed=42001,
            platform="Windows", os_version="10.0.22621", architecture="x86_64", power="ac", clock_varies=True,
            gpu="Intel(R) Iris(R) Xe Graphics", cpu="Intel Core i5-1135G7", ram_bytes=16 * 2**30,
            driver="test", api="1.3", renderer="mobile", backend="vulkan", device_type=1,
            wine_environment=False, quality="low", window_px=[1280, 720], internal_px=[1280, 720],
            scale=1, auto_scale=False, physics_hz=60, recoveries=0, simulation_hz=60,
            shadow_mode=-1, shadow_distance_m=0, shadow_blend=False,
            occlusion=True, lod_threshold=2, msaa_3d=0, screen_aa=0, avg_fps=30, p95_ms=40,
        )
        self.runs = []
        for i in range(9):
            mode = ("tdm", "demolition", "hostage")[i % 3]
            path = self.root / f"{mode}-{i}.json"
            # compare_target receives intervals which have already passed verify().
            path.with_suffix(".csv").write_text(f"{i}\n", encoding="utf-8")
            self.runs.append((path, dict(self.reference, mode=mode, utc=str(i))))

    def compare(self, runs):
        with contextlib.redirect_stdout(io.StringIO()):
            checker["compare_target"]("iris-xe", runs)

    def test_every_run_must_pass(self):
        self.compare(self.runs)
        with self.assertRaises(ValueError):
            self.compare(self.runs[:-1])
        for key, value in (("avg_fps", 29.999), ("p95_ms", 40.001), ("simulation_hz", 58)):
            changed = self.runs.copy()
            path, record = changed[4]
            changed[4] = (path, dict(record, **{key: value}))
            with self.subTest(key=key), self.assertRaises(ValueError):
                self.compare(changed)

    def test_keep_template_results_separate(self):
        official = [(p, dict(r, engine="4.8-stable (official)")) for p, r in self.runs]
        self.compare(official)
        with self.assertRaisesRegex(ValueError, "Mixed test conditions"):
            self.compare(self.runs[:4] + official[4:])

    def test_no_relabeling(self):
        for key, value in (
            ("gpu", "llvmpipe"), ("gpu", "Microsoft Basic Render Driver"), ("gpu", "Iris Plus"),
            ("cpu", "CPU"), ("ram_bytes", 8 * 2**30), ("os_version", "10.0.19043"),
            ("wine_environment", True), ("device_type", 4), ("auto_scale", True),
            ("game", "0.10.0"), ("game", "1.0.0"), ("game", "1.0.1"), ("game", "1.1.1"),
            ("game", "1.2.0"), ("game", "1.3.0"), ("game", "1.3.1"), ("game", "1.3.2"), ("game", "1.3.3"), ("game", "1.3.4"), ("game", "1.3.5"),
            ("power", "battery"), ("scale", 0.5), ("recoveries", 1),
            ("shadow_mode", 0), ("shadow_distance_m", 28), ("shadow_blend", True),
            ("screen_aa", 1), ("occlusion", False), ("seed", 123), ("backend", "opengl3"),
        ):
            with self.subTest(key=key, value=value), self.assertRaises(ValueError):
                self.compare([(p, dict(r, **{key: value})) for p, r in self.runs])
        path = self.runs[0][0].with_suffix(".csv")
        path.write_text("3\n", encoding="utf-8")
        with self.assertRaisesRegex(ValueError, "Repeated run"):
            self.compare(self.runs)

    def test_other_reference_adapters(self):
        for name, os_name, version, cpu, gpu, ram, arch, driver in (
            ("iris-plus", "macOS", "13.5", "Intel", "Intel Iris Plus Graphics 655", 16, "x86_64", "opengl3"),
            ("m1", "macOS", "14.2", "Apple M1", "Apple M1", 8, "arm64", "metal"),
            ("gtx-1650", "Windows", "10.0.22621", "i5-9400", "NVIDIA GeForce GTX 1650", 16, "x86_64", "vulkan"),
        ):
            record = dict(self.reference, platform=os_name, os_version=version, cpu=cpu, gpu=gpu, backend=driver,
                          architecture=arch, ram_bytes=ram * 2**30,
                          renderer="gl_compatibility" if driver == "opengl3" else "mobile")
            checker["check_machine"](name, record)
            with self.assertRaises(ValueError):
                checker["check_machine"](name, dict(record, backend="other"))

    def test_additional_targets(self):
        for name, platform, quality, api in (
            ("windows-high", "Windows", "high", "vulkan"),
            ("mac-medium", "macOS", "medium", "metal"),
            ("mac-high", "macOS", "high", "opengl3"),
        ):
            alt = dict(platform=platform, backend=api, quality=quality, device_type=2,
                       avg_fps=60, p95_ms=20, window_px=[1920, 1080], internal_px=[1920, 1080],
                       lod_threshold=0.65 if quality == "high" else 1, msaa_3d=int(quality == "high"),
                       shadow_mode=int(quality == "high" and api != "opengl3"),
                       shadow_distance_m=28 if quality == "medium" else (38 if api == "opengl3" else 52),
                       screen_aa=int(quality == "medium"), gpu="Test GPU")
            if platform == "macOS":
                alt.update(os_version="13.6", architecture="arm64" if api == "metal" else "x86_64",
                           renderer="mobile" if api == "metal" else "gl_compatibility")
            sample = [(p, dict(r, **alt)) for p, r in self.runs]
            with self.subTest(name=name), contextlib.redirect_stdout(io.StringIO()):
                checker["compare_target"](name, sample)
                if name == "mac-high":
                    old = [(p, dict(r, shadow_mode=1, shadow_distance_m=52, shadow_blend=True)) for p, r in sample]
                    with self.assertRaisesRegex(ValueError, "directional shadow"):
                        checker["compare_target"](name, old)
        with self.assertRaises(ValueError):
            checker["check_machine"]("windows-high", self.reference)

    def test_raw_intervals_and_route(self):
        path = self.root / "tdm-example.json"
        record = dict(self.reference, mode="tdm", warmup_seconds=30, sample_seconds=120, tick=9000,
                      sample_start_tick=1800, bots=9, pulses=50, sample_start_pulses=10, vsync_mode=0,
                      fps_limit=0, completed=True, release=True, quick=False, visits_before_sample=1,
                      route_complete=True, intervals=4800, avg_fps=40, p95_ms=25, p99_ms=25, max_ms=25,
                      over_50_ms=0, visited=[dict(room=r, tick=1 + 1800 * i) for i, r in enumerate("WMABW")])
        path.write_text(json.dumps(record), encoding="utf-8")
        raw = "interval,elapsed_us,frame_us\n" + "".join(f"{i},{i*25000},25000\n" for i in range(1, 4801))
        path.with_suffix(".csv").write_text(raw, encoding="utf-8")
        with contextlib.redirect_stdout(io.StringIO()):
            checker["verify"](path)
        indoor = dict(record, mode="hostage")
        path.write_text(json.dumps(indoor), encoding="utf-8")
        with self.assertRaisesRegex(ValueError, "Unexpected waypoint"):
            checker["verify"](path)
        indoor["visited"] = [dict(room=room, tick=1 + 1800 * i)
                             for i, room in enumerate(["W", "NW", "1F", "2F", "W"])]
        path.write_text(json.dumps(indoor), encoding="utf-8")
        with contextlib.redirect_stdout(io.StringIO()):
            checker["verify"](path)
        for key, value in (("quick", True), ("clock_varies", False), ("visits_before_sample", 0), ("simulation_hz", 61), ("p95_ms", 20)):
            path.write_text(json.dumps(dict(record, **{key: value})), encoding="utf-8")
            with self.subTest(key=key), self.assertRaises(ValueError):
                checker["verify"](path)
        path.write_text(json.dumps(record), encoding="utf-8")
        # Historical samples must still reject synthetic clock timings.
        for version in ("1.1.0", "1.1.1", "1.2.0-dev", "1.2.0", "1.3.0", "1.3.1", "1.3.2", "1.3.3", "1.3.4", "1.3.5"):
            previous = dict(record, game=version, clock_varies=False)
            path.write_text(json.dumps(previous), encoding="utf-8")
            with self.subTest(version=version), self.assertRaisesRegex(ValueError, "Constant engine step"):
                checker["verify"](path)
        path.write_text(json.dumps(record), encoding="utf-8")
        path.with_suffix(".csv").write_text(raw.replace("2,50000,", "2,51000,"), encoding="utf-8")
        with self.assertRaisesRegex(ValueError, "Invalid interval"):
            checker["verify"](path)


if __name__ == "__main__":
    unittest.main()
