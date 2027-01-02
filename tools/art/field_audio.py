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
    "854227_71257-hq.ogg": "2be4a069c22c07bdefeefdc58e042619ad9ad4ee80ae995092ada3898fe237d3",
    "854229_71257-hq.ogg": "900f0269a78a846efcb0191ba549bfe1203496f043a74beede53f29b11e85463",
    "854233_71257-hq.ogg": "6f2155633f126336ee6706a253483d147c371cbf602d1c5f60c170a89db20a58",
    "855606_71257-hq.ogg": "161d8f3bb6c499753fc1119ce1a97ac2ab3d81c7c93f8c80555785f69aa1172e",
    "855607_71257-hq.ogg": "ebe295f44ea9ce1389d7bf9ef16be81a1f0bb6a6409c08ec9080a6498fb594ad",
    "855608_71257-hq.ogg": "88505bab0adb28b3a3009b15a59af2c58d4bf22e19f85ec5383d371f692ec08b",
    "696023_15072041-hq.ogg": "7178cf694fc468965b9784d12b3362f587ca1aa4d97c2962e8bfc5bd9492089a",
    "377789_4817223-hq.ogg": "cd77be315a6b50421f44e9de09d03a4c55008b5f8d57ed0d3d57f4e3a3ea65fe",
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
            if name.endswith(".ogg"):
                url = f"https://cdn.freesound.org/previews/{name[:3]}/{name}"
            else:
                url = "https://opengameart.org/sites/default/files/" + name
            with urllib.request.urlopen(url, timeout=40) as response:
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


def decode(data):
    result = subprocess.run(
        ["ffmpeg", "-v", "error", "-threads", "1", "-i", "pipe:0", "-ac", "1",
         "-ar", str(RATE), "-f", "f32le", "pipe:1"], input=data, stdout=subprocess.PIPE, check=True)
    return np.frombuffer(result.stdout, dtype="<f4")


@lru_cache(maxsize=None)
def clip(archive, name, speed=1.0):
    return trim(decode(archive.read(name + ".ogg")), speed)


def layer(bus, source, gain, delay=0, decay=0):
    target = bus[samples(delay):][:len(source)]
    wave = source[:len(target)]
    if decay:
        wave = wave * np.exp(-np.arange(len(target)) / samples(decay))
    target += wave * gain


def write(out, name, bus, drive=1.0, *, trim_db=0.0):
    # Short attack, smooth tail and at least 1.7 dB of headroom.
    wave = normalized(np.tanh(band(bus, 42, 16400) * drive))
    wave[:12] *= np.linspace(0, 1, 12)
    tail = min(len(wave) // 5, samples(0.038))
    wave[-tail:] *= np.linspace(1, 0, tail)
    if not np.all(np.isfinite(wave)):
        raise ValueError(name)
    peak = 27000 * 10 ** (trim_db / 20)
    wavfile.write(out / (name + ".wav"), RATE, np.rint(wave * peak).astype("<i2"))


def range_takes(directory):
    # Separate discharges, not three pitches of one recording. Keep the crack
    # and natural early reflections, cutting before the next action or shot.
    def field(name):
        return decode((directory / (name + "-hq.ogg")).read_bytes()).astype(np.float64)

    rifle = [trim(field(f"{n}_71257")) for n in (854227, 854229, 854233)]
    sniper = [trim(field(f"{n}_71257")[:samples(0.180)]) for n in (855606, 855607, 855608)]
    pistol = field("377789_4817223")
    shots = [trim(pistol[samples(t):samples(t + 0.60)]) for t in (0.615, 10.738, 15.309)]
    return [rifle, sniper, shots], trim(field("696023_15072041"))


def pressure(bus, source, frequency, gain, delay, decay):
    # Short compression and release followed by the uneven low end of this take.
    t = np.arange(samples(0.050)) / RATE
    u = np.pi * (t - 0.005) * frequency
    pulse = (1 - 2 * u ** 2) * np.exp(-u ** 2)
    layer(bus, pulse, gain, delay)
    layer(bus, normalized(band(np.tanh(4 * pulse), 160, 410)), gain * 0.37, delay + 0.002)
    layer(bus, normalized(band(source, 40, 135)), gain * 0.79, delay + 0.002, decay)


def rifle(bus, field, action, body, take):
    # A forward, ragged M4A1 crack with a short shoulder impact. Leave
    # the middle of the next burst interval clear for the cycling action.
    layer(bus, field, 1.35, decay=0.107)
    layer(bus, normalized(band(field, 2700, 14600)), 1.46, decay=0.008)
    layer(bus, normalized(band(action, 1850, 13800)), 1.29, 0.001, 0.007)
    layer(bus, normalized(band(field, 670, 1900)), 0.44, 0.002, 0.033)
    layer(bus, body, 0.66, 0.002, 0.053)
    layer(bus, normalized(band(body, 147, 346)), 1.21, 0.006, 0.069)
    weight = resample_poly(body, 100, 35)
    pressure(bus, weight, (68, 71, 65)[take], 1.67, 0.001, 0.064)
    layer(bus, normalized(band(weight, 45, 72)), -1.63, 0.014, 0.084)


def sniper(bus, field, action, body, take, heavy, chest):
    # Two different perspectives on one event. Lead with the close .308
    # crack. The broad field report swells behind it, ahead of the bolt.
    layer(bus, normalized(band(action, 2000, 13900)), 0.99, decay=0.009)
    layer(bus, normalized(band(heavy, 1500, 13200)), 1.03, decay=0.009)
    layer(bus, heavy, 0.94, decay=0.272)
    layer(bus, field, 0.94, 0.002, 0.049)
    layer(bus, body, 0.75, 0.001, 0.146)
    layer(bus, normalized(band(chest, 115, 352)), 1.55, 0.013, 0.100)
    layer(bus, normalized(band(heavy, 136, 335)), 1.65, 0.006, 0.130)
    weight = resample_poly(heavy, 100, (31, 30, 32)[take])
    pressure(bus, weight, (52, 49, 54)[take], 1.53, 0.005, 0.151)
    layer(bus, normalized(band(body, 43, 63)), 1.42, 0.010, 0.145)
    layer(bus, normalized(band(weight, 41, 63)), -1.56, 0.040, 0.145)


def pistol(bus, field, action, body, take):
    # A compact 9 mm pop. Preserve its midrange and quick cutoff instead
    # of filling the gap between the slide's two stops with rifle rumble.
    layer(bus, field, 1.22, decay=0.348)
    layer(bus, normalized(band(field, 390, 1520)), 0.64, decay=0.018)
    layer(bus, normalized(band(action, 2200, 10900)), 0.60, 0.001, 0.009)
    layer(bus, body, 0.85, 0.001, 0.032)
    layer(bus, normalized(band(body, 212, 495)), 0.78, 0.004, 0.031)
    pressure(bus, resample_poly(body, 100, 53), (98, 104, 94)[take], 1.23, 0.002, 0.028)
    layer(bus, normalized(band(field, 68, 154)), 0.72, 0.008, 0.026)
    layer(bus, normalized(band(body, 49, 94)), -1.06, 0.011, 0.044)


def reflections(bus, kind, take, indoors):
    # Fixed wall delays keep the size of each space consistent. Close to
    # the shooter we hear the mechanism, at range just the blast and its tail.
    direct = bus[:samples((0.039, 0.063, 0.023)[kind])].copy()
    direct[-samples(0.010):] *= np.linspace(1, 0, samples(0.010))
    time = np.arange(len(bus)) / RATE
    if indoors:
        echoes = [(0.006, -0.26), (0.015, 0.24), (0.027, 0.22), (0.042, -0.16),
                  (0.071, 0.11), (0.109, -0.16), (0.156, 0.15)]
        start, decay, gain = 0.012, (0.169, 0.196, 0.134)[kind], (0.79, 0.90, 0.63)[kind]
        bus *= np.exp(-np.maximum(time - 0.057, 0.0) / (0.068, 0.107, 0.051)[kind])
    else:
        echoes = [
            [(0.027, 0.16), (0.064, -0.15), (0.103, 0.09), (0.173, -0.29), (0.254, 0.17), (0.331, -0.12)],
            [(0.027, 0.15), (0.075, -0.15), (0.142, 0.12), (0.209, -0.33), (0.355, 0.22),
             (0.486, -0.15), (0.648, 0.07)],
            [(0.027, 0.11), (0.052, -0.13), (0.094, 0.09), (0.151, -0.23), (0.235, 0.14)],
        ][kind]
        start, decay, gain = 0.033, (0.239, 0.350, 0.186)[kind], (0.61, 0.62, 0.48)[kind]
    for delay, level in echoes:
        wall = band(direct, (134, 93, 187)[kind], 1520 + 9300 * np.exp(-delay / 0.18))
        layer(bus, wall, level, delay + 0.0006 * take, 0.067)
    # Scatter only the short, broadband front. Feeding the pressure pulse
    # through the reverb again creates a pitched resonance on every gun.
    front = band(direct, 530, 11900) + 0.57 * band(direct, 155, 490)
    scatter = np.random.default_rng(42001 + take + 3 * kind).standard_normal(len(bus))
    tail = band(scatter, 192, 3260) + 0.72 * band(scatter, 3200, 9630) * np.exp(-time / 0.149)
    tail *= np.minimum(time / start, 1.0) * np.exp(-time / decay)
    if not indoors:
        early = (0.089, 0.162, 0.069)[kind]
        tail *= (0.81 + 0.47 * np.exp(-((time - early) / 0.041) ** 2)
                 + 0.62 * np.exp(-((time - 2.5 * early) / 0.068) ** 2))
    layer(bus, normalized(fftconvolve(front, tail)), gain, start)
    release = (0.378, 0.618, 0.317)[kind] * (0.83 if indoors else 1.0)
    bus *= np.exp(-np.maximum(time - release, 0.0) / (0.091, 0.185, 0.084)[kind])


def air_tear(layers, take, kind):
    # Centre a very short pressure break at the front of the swell. The
    # spectrum drops into a turbulent wake, clear of the next automatic shot.
    passing = kind == 3
    t = np.arange(samples(0.21 if passing else 0.15)) / RATE
    rush = layers["rush"][samples(0.094):]
    snap = layers["snap"][samples(0.038):]
    scale = (1.03, 0.95, 1.10)[take] * (1.34, 1.06, 1.48, 1.0)[kind]
    pos = (0.75 * t + 0.8 * 0.043 * (1 - np.exp(-t / 0.043))) * scale
    wave = np.interp(pos * RATE, np.arange(len(rush)), rush, right=0.0)
    # Blend from a sharp hiss into a broader flutter over about 80 ms.
    noise = np.random.default_rng(817 + 3 * kind + take).standard_normal(len(t))
    bright = band(noise, 3100, 9750)
    dark = band(noise, 970, 4300)
    blend = np.exp(-t / 0.035)
    air = (0.78 * bright * blend + dark * (1.0 - blend))
    air *= (1.0 - np.exp(-t / 0.026)) * np.exp(-t / (0.055, 0.078, 0.041, 0.064)[kind])
    air = normalized(air) + 0.71 * normalized(band(wave, 1830, 11000))
    air += (0.38 if passing else 0.24) * normalized(band(wave, 620, 2250))
    air *= np.minimum(t / 0.008, 1.0) * np.exp(-np.maximum(t - 0.071, 0) / 0.033)
    layer(air, normalized(band(snap, 1870, 13400)), 0.56, 0.003 * take, 0.029)
    air[-samples(0.016):] *= np.linspace(1, 0, samples(0.016))
    return normalized(air)


def air_wake(out, kind, name):
    # Only the low-bandwidth tail is resampled. The crack stays at 44.1 kHz.
    t = np.arange(samples(5)) / RATE
    rng = np.random.default_rng(136 + kind)
    noise = rng.standard_normal(len(t))
    floor = (0.70, 0.56, 0.79)[kind]
    sweep = (0.125, 0.192, 0.068)[kind]
    cursor = floor * t + sweep * (1 - np.exp(-t / sweep))
    cursor += 0.47 * (1 - np.exp(-t / 1.28))
    rush = band(noise, (1150, 470, 1730)[kind], (2530, 1480, 3320)[kind])
    count = (88, 52, 117)[kind]
    gusts = np.interp(t, np.linspace(0, 5, count), rng.uniform(0.62, 1.10, count))
    wave = normalized(np.interp(cursor, t, rush)) * gusts
    wave += normalized(band(noise, 2190, 6050)) * (0.75, 0.49, 0.83)[kind] * np.exp(-t / 0.404)
    swell = np.exp(-t / (0.164, 0.355, 0.095)[kind])
    tail = (0.24, 0.32, 0.15)[kind] * np.exp(-t / (3.2, 3.7, 3.0)[kind])
    wave *= (1 - np.exp(-t / 0.030)) * (swell + tail)
    wave *= np.sin(np.clip((5.0 - t) / 0.32, 0, 1) * np.pi / 2) ** 2
    wave = normalized(resample_poly(wave, 16000, RATE))
    wavfile.write(out / (name + "_wake.wav"), 16000, np.rint(wave * 27000).astype("<i2"))


def distant_report(out, name, bus, kind):
    # At range the early reflections carry the weapon's rhythm. Leave space
    # for the slow sniper thump before the first strong return.
    far = band(bus, (74, 44, 92)[kind], (5100, 5740, 4300)[kind])
    layer(far, band(bus, 135, 1730), (0.40, 0.24, 0.22)[kind], (0.034, 0.075, 0.052)[kind], 0.22)
    layer(far, band(bus, 105, 900), -0.28, 0.111, 0.25)
    write(out, name + "_far", np.pad(far, (samples(0.039), 0)), 0.91,
          trim_db=(-2.5, -2.9, -2.6)[kind])


def firing(directory, out, foley, layers):
    starts = [[0.235, 0.935, 1.66], [0.265, 2.33, 3.71],
              [0.14, 0.595, 1.39], [0.145, 0.84, 1.555]]
    takes = []
    for name, offsets in zip(GUNS, starts):
        rate, audio = wavfile.read(directory / name)
        mono = resample_poly(audio.mean(axis=1), RATE, rate)
        takes.append([mono[samples(t - 0.04):samples(t + 0.76)] for t in offsets])
    field, heavy = range_takes(directory)
    flybys(out, layers, takes[0])
    for kind, (name, core, duration) in enumerate([
            ("rifle", "carbine", 0.78), ("sniper", "marksman", 1.34), ("pistol", "pistol", 0.61)]):
        air_wake(out, kind, name)
        for i, suffix in enumerate(("", "_b", "_c")):
            dry = np.zeros(samples(duration))
            shot = field[kind][i]
            action = trim(takes[kind][i], (1.02, 0.89, 1.12)[kind])
            body = resample_poly(layers[core], 100, (99, 102, 96)[i])
            if kind == 0:
                rifle(dry, shot, action, body, i)
            elif kind == 1:
                sniper(dry, shot, action, body, i, heavy, trim(takes[3][i], 0.67))
            else:
                pistol(dry, shot, action, body, i)
            tear = air_tear(layers, i, kind)
            for indoor in (False, True):
                bus = dry[:samples(duration * 0.73) if indoor else len(dry)].copy()
                reflections(bus, kind, i, indoor)
                # Take two has a clearer delayed sniper thump. Keep the mechanical action local.
                if not indoor and i == (0, 1, 0)[kind]:
                    distant_report(out, name, bus, kind)
                layer(bus, tear, (0.29, 0.28, 0.19)[kind], (0.018, 0.024, 0.016)[kind])
                if kind == 0:
                    layer(bus, layers["cycle3"], 0.40, 0.021, 0.030)
                    layer(bus, clip(foley, "metal_06", 0.78), 0.33, 0.067, 0.019)
                elif kind == 2:
                    layer(bus, layers["cycle4"], 0.72, 0.022, 0.021)
                    layer(bus, clip(foley, "metal_03", 1.31), 0.62, 0.059, 0.020)
                    layer(bus, layers["cycle2"], 0.41, 0.053, 0.023)
                write(out, name + ("_room" if indoor else "") + suffix, bus, (0.82, 0.91, 0.76)[kind])


def flybys(out, layers, attacks):
    # A ballistic double edge and a longer near-ear rush. Only the nearest
    # unobstructed point on an incoming trajectory can trigger this voice.
    for i, suffix in enumerate(("", "_b", "_c")):
        bus = np.zeros(samples(0.28))
        shock = np.linspace(1.0, -1.0, samples(0.00047 + i * 0.00008))
        layer(bus, shock, 0.91, 0.001)
        layer(bus, band(trim(attacks[i], 1.13 + 0.09 * i), 170, 13800), 0.82, 0.002, 0.012)
        layer(bus, air_tear(layers, i, 3), 0.77, 0.003)
        write(out, "flyby" + suffix, bus, 1.18)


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
