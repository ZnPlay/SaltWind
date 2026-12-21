"""Recheck the Saltwind 1.0.2 animation and model update against 1.0.1. Python 3.9+."""
import argparse
import importlib.util
from pathlib import Path


HERE = Path(__file__).resolve().parent
# Both editions use the same report schema, sampling rules and comparison.
# Load an independent instance to keep the earlier report reproducible.
spec = importlib.util.spec_from_file_location("frame_comparison", HERE.parent / "v100/summarize.py")
comparison = importlib.util.module_from_spec(spec)
spec.loader.exec_module(comparison)
comparison.OLD, comparison.NEW = "1.0.1", "1.0.2"
read_archive = comparison.read_archive
compare = comparison.compare


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write", action="store_true", help="Regenerate the two main CSV files and the separate retest CSV")
    args = parser.parse_args()
    runs = read_archive(HERE / "frames.zip")
    profiles = list(compare(runs))
    comparison.table(HERE / "runs.csv", runs, args.write)
    comparison.table(HERE / "profiles.csv", profiles, args.write)

    # Retest the four low-resolution Vulkan cases separately from the original triples.
    retest = read_archive(HERE / "retest-frames.zip")
    cases = [("lva", "tdm"), ("lvs", "demolition"), ("wvf", "demolition"), ("wvf", "tdm")]
    expected = [(profile, mode, version, trial) for profile, mode in cases
                for version in (comparison.OLD, comparison.NEW) for trial in range(1, 5)]
    observed = [(r["profile"], r["mode"], r["version"], r["run"]) for r in retest]
    comparison.require(observed == expected, "Incomplete Vulkan retest")
    comparison.table(HERE / "retest-runs.csv", retest, args.write)
