"""Prepare mono WAVs for tools/build_audio.gd. Only needed to rebake sounds."""
import argparse
from functools import lru_cache
import hashlib
from pathlib import Path
import subprocess
import urllib.request
from zipfile import ZipFile

import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, fftconvolve, resample_poly, sosfilt


RATE = 44100
GUNS = ("22%20Magnum.wav", "Unkown.wav", "22%20Pistol.wav", "Black%20Powder.wav")
FOLEY = "100-CC0-SFX_0.zip"
STEPS = "footsteps_0.zip"
# Sources, corresponding licences and changes are listed in assets/SOURCES.csv.
SOURCES = {
    GUNS[0]: "132a491a1e52c30042cac867ff461fc895c1a31b5420dfff24f5af0f2185d5cc",
    GUNS[1]: "65e22601c25186ca30aac6bf5d6f4220b84d0c7b45e0113cad3e15d36a75f0c1",
    GUNS[2]: "32f12645134c1d8716f84ea984677ba0ae2cceab5fbc7db736c7754c3a9f4ebb",
    GUNS[3]: "495eadf1c1e41a1264ff75f08a58de9004b3f9792391a174d70fc5c796c41744",
    FOLEY: "a5c135878c132f1c59cca54e60061c296cd0ac27ad031ca2c41b8cd5cab3c706",
    STEPS: "542564e7f6b3a0b89a0d08542438e030e77a46303855fe5bf1644a48185861e9",
}


def prepare(directory):
    directory.mkdir(parents=True, exist_ok=True)
    for name, digest in SOURCES.items():
        path = directory / name
        if path.exists():
            data = path.read_bytes()
        else:
            with urllib.request.urlopen("https://opengameart.org/sites/default/files/" + name,
                                        timeout=40) as response:
                data = response.read()
        if hashlib.sha256(data).hexdigest() != digest:
            raise ValueError(f"Source checksum mismatch: {name}")
        if not path.exists():
            path.write_bytes(data)


def samples(seconds):
    return round(RATE * seconds)


def normalized(audio):
    return audio / np.max(np.abs(audio))


def band(audio, low, high):
    return sosfilt(butter(2, [low, high], fs=RATE, btype="bandpass", output="sos"), audio)


def trim(audio, speed=1.0):
    # Find the direct sound before the louder reflections. Keep 0.8 ms of attack.
    audio = normalized(audio)
    start = max(0, np.flatnonzero(np.abs(audio) > 0.095)[0] - samples(0.0008))
    return resample_poly(audio[start:], 100, round(speed * 100))


@lru_cache(maxsize=None)
def clip(archive, name, speed=1.0):
    data = archive.read(name + ".ogg")
    result = subprocess.run(
        ["ffmpeg", "-v", "error", "-threads", "1", "-i", "pipe:0", "-ac", "1",
         "-ar", str(RATE), "-f", "f32le", "pipe:1"], input=data, stdout=subprocess.PIPE, check=True)
    return trim(np.frombuffer(result.stdout, dtype="<f4"), speed)


def layer(bus, source, gain, delay=0, decay=0):
    target = bus[samples(delay):][:len(source)]
    wave = source[:len(target)]
    if decay:
        wave = wave * np.exp(-np.arange(len(target)) / samples(decay))
    target += wave * gain


def write(out, name, bus, drive=1.0):
    # Short attack, smooth tail and 1.7 dB of headroom before in-game gain.
    wave = normalized(np.tanh(band(bus, 42, 16400) * drive))
    wave[:12] *= np.linspace(0, 1, 12)
    tail = min(len(wave) // 5, samples(0.038))
    wave[-tail:] *= np.linspace(1, 0, tail)
    if not np.all(np.isfinite(wave)):
        raise ValueError(name)
    wavfile.write(out / (name + ".wav"), RATE, np.rint(wave * 27000).astype("<i2"))


def courtyard(bus, source, kind, take):
    # Bake a dense, darker decay behind the three distinct wall reflections.
    # Convolving just the muzzle transient keeps the mechanical action dry.
    random = np.random.default_rng(42001 + take + 3 * kind)
    time = np.arange(len(bus)) / RATE
    scatter = random.standard_normal(len(bus))
    tail = (band(scatter, 145, 1350) + 0.33 * band(scatter, 1350, 5100) * np.exp(-time / 0.052))
    tail *= np.minimum(time / 0.045, 1.0) * np.exp(-time / (0.084, 0.128, 0.060)[kind])
    report = fftconvolve(source[:samples(0.060)], tail)
    layer(bus, normalized(report), (0.123, 0.148, 0.068)[kind], 0.035)


def firing(directory, out, foley):
    # Isolate different shots from each recording, in seconds. No looping tail.
    starts = [[0.235, 0.935, 1.66], [0.265, 2.33, 3.71],
              [0.14, 0.595, 1.39], [0.145, 0.84, 1.555]]
    takes = []
    for name, offsets in zip(GUNS, starts):
        rate, audio = wavfile.read(directory / name)
        mono = resample_poly(audio.mean(axis=1), RATE, rate)
        takes.append([mono[samples(t - 0.04):samples(t + 0.76)] for t in offsets])
    # The muzzle crack, low body and later street reflections have separate envelopes.
    for kind, (name, duration, speed, body) in enumerate([
            ("rifle", 0.64, 0.92, 0.76), ("sniper", 1.15, 0.78, 1.05),
            ("pistol", 0.42, 0.99, 0.40)]):
        for i, raw in enumerate(takes[kind]):
            bus = np.zeros(samples(duration))
            direct = trim(raw[:samples([0.45, 0.74, 0.32][kind])], speed)
            chest = trim(takes[3][i][:samples(0.49)], 0.67 if kind == 1 else 0.85)
            layer(bus, direct, 0.83, decay=duration * 0.5)
            layer(bus, normalized(band(chest, 68, 490)), body, 0.001, 0.098)
            reflection = band(direct, 190, 5100)
            for delay, gain in [(0.036, 0.24), (0.083, 0.17), (0.152, 0.09)]:
                layer(bus, reflection, gain, delay + 0.002 * i, 0.18)
            courtyard(bus, direct, kind, i)
            layer(bus, clip(foley, "metal_02", 0.89), 0.14, 0.027, 0.042)
            if kind == 1:
                # The manual action reaches its stops at ticks 26 and 47.
                layer(bus, clip(foley, "spring_03", 0.72), 0.15, 0.347, 0.077)
                layer(bus, clip(foley, "metal_03", 0.83), 0.20, 26/60, 0.053)
                layer(bus, clip(foley, "switch_01", 0.76), 0.21, 47/60, 0.066)
            write(out, name + ("", "_b", "_c")[i], bus, 1.75)


def movement(out, foley, steps):
    for i, suffix in enumerate(("", "_b", "_c")):
        boot = clip(steps, f"footsteps/boots/{[2, 4, 7][i]}", 0.89)
        grit = clip(steps, f"footsteps/gravel/{[0, 3, 6][i]}", 0.92)
        straps = band(clip(foley, "tools_02", 0.73), 2300, 7800)
        for name, hard, soft in (("step", 0.9, 0.12), ("grit", 0.62, 0.63)):
            bus = np.zeros(samples(0.25))
            layer(bus, boot, hard)
            layer(bus, grit, soft, 0.009)
            layer(bus, straps, 0.078, 0.042 + i * 0.01, 0.055)
            write(out, name + suffix, bus)
    landing = np.zeros(samples(0.43))
    layer(landing, clip(steps, "footsteps/boots/0", 0.69), 1)
    layer(landing, clip(steps, "footsteps/boots/3", 0.75), 0.64, 0.066)
    layer(landing, clip(steps, "footsteps/gravel/4", 0.87), 0.28, 0.03)
    layer(landing, clip(foley, "tools_03", 0.76), 0.14, 0.08, 0.11)
    write(out, "land", landing)


def handling(out, archive):
    # (recording, speed, level, onset, decay). The slide has separate back and forward stops.
    cues = {
        "equip": (0.32, [("tools_05", 0.61, 0.31, 0, 0.13),
                         ("switch_01", 0.74, 0.60, 0.087, 0.061)]),
        "mag_out": (0.30, [("switch_01", 1.14, 0.72, 0, 0.050),
                           ("metal_03", 0.64, 0.61, 0.046, 0.048),
                           ("spring_06", 0.59, 0.31, 0.079, 0.052)]),
        "mag_in": (0.28, [("slam_03", 1.19, 0.89, 0, 0.067),
                          ("switch_02", 1.35, 0.52, 0.011, 0.048),
                          ("metal_02", 0.76, 0.41, 0.026, 0.032)]),
        "rack": (0.29, [("spring_03", 0.54, 0.48, 0, 0.083),
                        ("metal_01", 1.10, 0.68, 0.012, 0.024),
                        ("switch_02", 0.93, 0.89, 0.096, 0.061),
                        ("metal_02", 0.83, 0.45, 0.107, 0.034)]),
        "empty": (0.14, [("switch_01", 1.31, 0.77, 0, 0.026),
                         ("metal_02", 1.02, 0.27, 0.008, 0.023)]),
        "impact": (0.25, [("hit_02", 1.12, 0.89, 0, 0.044),
                          ("hit_04", 1.53, 0.68, 0.003, 0.043),
                          ("tools_02", 1.09, 0.32, 0.056, 0.076)]),
        "strike": (0.23, [("hit_04", 0.68, 0.86, 0, 0.067),
                          ("hit_01", 0.74, 0.37, 0.016, 0.050)]),
    }
    for name, (duration, layers) in cues.items():
        bus = np.zeros(samples(duration))
        for key, speed, gain, delay, decay in layers:
            layer(bus, clip(archive, key, speed), gain, delay, decay)
        write(out, name, bus, 1.17)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path, help="Offline source cache outside the Godot project")
    directory = parser.parse_args().directory.resolve()
    if directory.is_relative_to(Path(__file__).resolve().parents[2]):
        parser.error("Choose a folder outside the project.")
    prepare(directory)
    out = directory / "mix"
    out.mkdir(exist_ok=True)
    with ZipFile(directory / FOLEY) as foley, ZipFile(directory / STEPS) as steps:
        firing(directory, out, foley)
        handling(out, foley)
        movement(out, foley, steps)
    print(f"Ready for Godot: {out}")


if __name__ == "__main__":
    main()
