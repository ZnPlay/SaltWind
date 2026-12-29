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
    tail *= np.minimum(time / 0.045, 1.0) * np.exp(-time / (0.107, 0.147, 0.080)[kind])
    report = fftconvolve(source[:samples(0.060)], tail)
    layer(bus, normalized(report), (0.145, 0.182, 0.093)[kind], 0.035)


def firing(directory, out, foley, layers):
    # Combine three different recorded attacks with a weapon-specific body.
    # Store the action in the near mix only. All reflections are baked offline.
    starts = [[0.235, 0.935, 1.66], [0.265, 2.33, 3.71],
              [0.14, 0.595, 1.39], [0.145, 0.84, 1.555]]
    takes = []
    for name, offsets in zip(GUNS, starts):
        rate, audio = wavfile.read(directory / name)
        mono = resample_poly(audio.mean(axis=1), RATE, rate)
        takes.append([mono[samples(t - 0.04):samples(t + 0.76)] for t in offsets])
    flybys(out, layers, takes[0])
    for kind, (name, core, duration, speed) in enumerate([
            ("rifle", "carbine", 0.73, 0.94), ("sniper", "marksman", 1.34, 0.81),
            ("pistol", "pistol", 0.58, 1.04)]):
        for i, raw in enumerate(takes[kind]):
            bus = np.zeros(samples(duration))
            direct = trim(raw, speed)
            chest = trim(takes[3][i], (0.79, 0.67, 0.97)[kind])
            body = resample_poly(layers[core], 100, (99, 102, 96)[i])
            layer(bus, body, (0.73, 0.71, 0.77)[kind])
            layer(bus, direct, (0.81, 0.91, 0.87)[kind], decay=0.074)
            layer(bus, normalized(band(chest, 68, 370)), (0.42, 0.63, 0.42)[kind], 0.002, 0.078)
            # Secondary pressure wave under the first few milliseconds of the report.
            thump = resample_poly(layers["carbine"], 100, (85, 58, 105)[kind])
            layer(bus, normalized(band(thump, 64, 660)), (0.18, 0.51, 0.35)[kind], 0.005, 0.062)
            reflection = band(bus, 200, 5800)
            for delay, gain in [(0.024, 0.15), (0.049, -0.11), (0.083, 0.076)]:
                layer(bus, reflection, gain, delay + i * 0.001, 0.048)
            courtyard(bus, reflection, kind, i)
            if i == 0:
                # The far field carries more reflected energy and less treble.
                far = band(bus, 104, 3100)
                layer(far, band(reflection, 155, 1950), 0.49, 0.028, 0.19)
                layer(far, band(body, 160, 1010), 0.35, 0.093, 0.17)
                # Allow the crack of a passing round to lead a distant muzzle
                # report by roughly one courtyard of sound travel.
                write(out, name + "_far", np.pad(far, (samples(0.039), 0)), 0.90)
            # A short, receding air tear, distinct from an incoming near miss.
            air = resample_poly(layers["rush"][samples(0.105):], 100, 106 + 7 * i)
            layer(bus, normalized(band(air, 1570, 13300)), 0.16, 0.023)
            layer(bus, band(layers["snap"], 2400, 14100), 0.22, 0.015)
            if kind != 1:  # The SR-5 bolt is driven separately by the weapon state.
                layer(bus, layers["cycle3"], 0.14, 0.023, 0.029)
                layer(bus, clip(foley, "metal_02", 0.91), 0.090, 0.047, 0.039)
            write(out, name + ("", "_b", "_c")[i], bus, (0.81, 0.79, 0.99)[kind])


def flybys(out, layers, attacks):
    # A fast pressure crack followed by a falling rush. Move the crack
    # against the swell so a rapid burst has three different envelopes.
    for i, suffix in enumerate(("", "_b", "_c")):
        bus = np.zeros(samples(0.31))
        rush = resample_poly(layers["rush"][samples(0.110):], 100, (112, 99, 123)[i])
        rush[:samples(0.009)] *= np.linspace(0, 1, samples(0.009))
        snap = resample_poly(layers["snap"][samples(0.032):], 100, (100, 125, 108)[i])
        crack = trim(attacks[i], 1.12 + 0.09 * i)
        layer(bus, band(crack, 160, 14100), 0.89, 0.002, 0.018)
        layer(bus, band(rush, 720, 12100), 0.18, 0.003 * i)
        layer(bus, normalized(band(rush, 1830, 13000)), 0.23)
        layer(bus, snap, 0.54)
        # Scatter a little of the turbulent tail after the initial shock.
        time = np.arange(samples(0.13)) / RATE
        scatter = np.random.default_rng(324 + i).standard_normal(len(time))
        scatter *= np.exp(-time / 0.043)
        wake = fftconvolve(band(rush, 1820, 9300), scatter)
        layer(bus, normalized(wake), 0.42, 0.011)
        write(out, "flyby" + suffix, bus)


def contacts(out, foley, layers):
    # Each set has a direct transient and a separate, softer debris tail.
    for i, suffix in enumerate(("", "_b", "_c")):
        chip = layers[f"stone{i}"]
        split = layers[f"wood{i}"]
        ring = layers[f"steel{i % 2}"]
        stone = np.zeros(samples(0.39))
        layer(stone, chip, 1.0)
        layer(stone, band(split, 250, 1800), 0.33, 0.003, 0.045)
        layer(stone, layers["stone3"], 0.27, 0.046 + i * 0.01)
        write(out, "impact" + suffix, stone, 1.40)
        wood = np.zeros(samples(0.34))
        layer(wood, split, 1.0)
        layer(wood, band(chip, 1600, 8700), 0.37, 0.013, 0.146)
        layer(wood, clip(foley, "tools_02"), 0.15, 0.041, 0.090)
        write(out, "timber" + suffix, wood, 1.18)
        sand = np.zeros(samples(0.27))
        layer(sand, band(layers["stone3"], 470, 7800), 0.83)
        layer(sand, band(chip, 1000, 5500), 0.5, 0.006, 0.057)
        layer(sand, clip(foley, "hit_01", 0.82 + i * 0.04), 0.31, 0.002, 0.042)
        write(out, "sand" + suffix, sand, 1.24)
        vest = np.zeros(samples(0.28))
        layer(vest, layers[f"plate{i}"], 1.0)
        layer(vest, band(split, 80, 420), 0.36, 0.002, 0.046)
        layer(vest, band(chip, 1800, 7100), 0.23, 0.006, 0.047)
        layer(vest, layers["cycle4"], 0.15, 0.037, 0.042)
        write(out, "body" + suffix, vest, 1.61)
        helmet = np.zeros(samples(0.33))
        layer(helmet, resample_poly(ring, 100, 76 + i * 5), 0.88, 0, 0.176)
        layer(helmet, split, 0.38, 0.002, 0.053)
        layer(helmet, vest, 0.79, 0.004)
        write(out, "helmet" + suffix, helmet, 1.16)

    # The action is triggered by the bolt state, so switching weapons won't
    # play a second lock sound out of the gunshot's natural reverberation.
    for name, hits in [
            ("bolt_open", [(0, 0.73, 0), (3, 0.32, 0.066), (2, 0.86, 0.19)]),
            ("bolt_close", [(1, 0.76, 0), (4, 0.70, 0.111), (5, 0.84, 0.197)]),
            ("loaded", [(4, 0.78, 0), (5, 0.58, 0.073)])]:
        bus = np.zeros(samples(0.32 if name != "loaded" else 0.23))
        for index, gain, at in hits:
            layer(bus, layers[f"cycle{index}"], gain, at)
        if name == "loaded":
            layer(bus, clip(foley, "switch_02", 1.11), 0.38, 0.086, 0.058)
        else:
            layer(bus, clip(foley, "spring_03", 0.59), 0.22, 0.049, 0.054)
        write(out, name, bus, 1.34)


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
        # Trimmed, DC-filtered mono layers only. The source bank stays out of the game pack.
        with np.load(Path(__file__).with_name("field_layers.npz"), allow_pickle=False) as bank:
            layers = {name: bank[name].astype(np.float64) / 30200.0 for name in bank.files}
        firing(directory, out, foley, layers)
        contacts(out, foley, layers)
        handling(out, foley)
        movement(out, foley, steps)
    print(f"Ready for Godot: {out}")


if __name__ == "__main__":
    main()
