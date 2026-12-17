extends SceneTree

# Rebuild the original mono PCM cues once. Nothing is synthesized at game time.
const RATE := 22050
const OUT := "res://assets/audio/"
var rng := RandomNumberGenerator.new()
var failed := false


func _initialize() -> void:
	rng.seed = 42001
	DirAccess.make_dir_recursive_absolute(OUT)
	_wind()
	_step()
	_report("rifle", 94, 0.54, 0.55, 0.81)
	_report("pistol", 148, 0.36, 0.68, 0.59)
	_report("sniper", 65, 0.98, 0.44, 1.02)
	_impacts("hit", 197, 0.78, 0.48, 0.18)
	_impacts("credit", 157, 0.85, 0.57, 0.35)
	_impacts("hurt", 81, 0.42, 1.13, 0.25)
	_impacts("impact", 244, 0.89, 0.31, 0.23)
	_impacts("strike", 119, 0.35, 0.92, 0.22)
	_handling("mag_out", 0.26, [Vector3(0.005, 721, 0.75), Vector3(0.053, 421, 0.53)], 0.60)
	_handling("mag_in", 0.21, [Vector3(0.005, 304, 0.94), Vector3(0.023, 908, 0.78)], 0.28)
	_handling("rack", 0.26, [Vector3(0.002, 414, 0.72), Vector3(0.086, 723, 0.98), Vector3(0.098, 965, 0.47)], 0.65)
	_handling("empty", 0.13, [Vector3(0.001, 1129, 0.65)], 0.03)
	_handling("draw", 0.21, [Vector3(0.041, 970, 0.32), Vector3(0.082, 444, 0.42)], 0.74)
	_handling("swing", 0.24, [], 1.68)
	_chord("out", [392.0, 293.66, 220.0], 0.11, 0.41)
	_chord("ready", [523.25, 784.0, 1046.5], 0.09, 0.42)
	_chord("spawn", [587.33, 880.0], 0.07, 0.26)
	_chord("victory", [392.0, 493.88, 587.33, 784.0], 0.145, 1.15)
	_chord("defeat", [392.0, 329.63, 293.66, 196.0], 0.145, 1.12)
	_chord("draw", [392.0, 523.25, 392.0], 0.145, 0.95)
	_chord("awaken", [440.0, 659.25, 880.0, 1318.51], 0.119, 0.73)
	_chord("rest", [987.77, 739.99, 493.88, 659.25], 0.17, 0.83)
	_chord("expire", [196.0, 146.83, 98.0, 293.66], 0.051, 1.14)
	_chord("hold", [587.33, 880.0], 0.021, 0.174)
	_chord("countdown", [880.0, 1760.0], 0.01, 0.139)
	_dial()
	quit(1 if failed else 0)


func _wind() -> void:
	# Two low-pass filters form a soft band of wind. Crossfade the spare
	# second into the first so that the loop boundary has continuous samples.
	var samples := PackedFloat32Array()
	var gust := 0.0
	var low := 0.0
	var length := 12 * RATE
	for i in length + RATE:
		var cycle := TAU * i / length
		var flutter := sin(cycle * 3.0) * 0.21 + sin(cycle * 7.0) * 0.08
		gust += (rng.randf_range(-1, 1) - gust) * (0.105 + 0.074 * flutter)
		low += (gust - low) * 0.04
		samples.append((gust - low) * (0.67 + 0.16 * sin(cycle) + flutter))
	for i in RATE:
		samples[i] = lerpf(samples[i + length], samples[i], smoothstep(0, RATE, i))
	samples.resize(length)
	_save("wind", samples, true)


func _step() -> void:
	var samples := PackedFloat32Array()
	var grit := 0.0
	for i in int(RATE * 0.21):
		var t := float(i) / RATE
		grit += (rng.randf_range(-1.0, 1.0) - grit) * 0.39
		var sound := grit * (0.68 * exp(-t * 26) + 0.19 * exp(-absf(t - 0.071) * 44))
		sound += 0.35 * sin(TAU * (117.0 - 183.0 * t) * t) * exp(-t * 39)
		samples.append(sound * smoothstep(0, 0.003, t))
	_save("step", samples)


func _report(label: String, bass: float, duration: float, texture: float, echo: float) -> void:
	# Pre-render the transient, low body, mechanical tail and scattered
	# reflections off the market walls into a single mono voice.
	var samples := PackedFloat32Array()
	var mid := 0.0
	var low := 0.0
	var wall := 0.0
	var tail := PackedFloat32Array()
	for i in int(RATE * duration):
		var t := float(i) / RATE
		var time := t / duration
		var noise := rng.randf_range(-1.0, 1.0)
		mid += (noise - mid) * texture
		low += (mid - low) * (bass * 0.0011)
		var crack := (noise - mid) * exp(-t * 390) + mid * 1.77 * exp(-time * 28)
		var body := 0.78 * sin(TAU * (bass * t + 2.1 * (1.0 - exp(-82.0 * t))))
		var dry := crack + (2.4 * low + body) * exp(-time * 16)
		dry += 0.32 * _latch(t - 0.017, 710, mid)
		dry += 0.38 * _latch(t - 0.067, 501, mid)
		dry *= smoothstep(0.0, 0.00042, t)
		wall += (dry - wall) * 0.48
		tail.append(wall)
		var room := 0.0
		for pair: Vector2 in [Vector2(428, 0.37), Vector2(781, -0.31), Vector2(1256, 0.28),
				Vector2(1794, 0.20), Vector2(2342, -0.16), Vector2(3161, 0.13), Vector2(4161, 0.07)]:
			if i >= pair.x:
				room += tail[i - int(pair.x)] * pair.y
		room += (mid * 0.55 + low * 2.03) * exp(-time * 6.7) * smoothstep(0.01, 0.055, t)
		var fade := 1.0 - smoothstep(0.79, 1.0, time)
		samples.append(tanh(1.85 * (dry + echo * room)) * 0.925 * fade)
	_save(label, samples)


func _handling(label: String, duration: float, clicks: Array[Vector3], rustle: float) -> void:
	var samples := PackedFloat32Array()
	var grit := 0.0
	var cloth := 0.0
	for i in int(RATE * duration):
		var t := float(i) / RATE
		grit += (rng.randf_range(-1, 1) - grit) * 0.61
		cloth += (grit - cloth) * 0.19
		var slide := pow(sin(PI * t / duration), 2.3)
		var sound := rustle * (cloth + 0.085 * grit) * slide
		for click in clicks:
			sound += click.z * _latch(t - click.x, click.y, grit)
		samples.append(tanh(sound * 1.7) * 0.86)
	_save(label, samples)


func _impacts(label: String, bass: float, bite: float, body: float, tail: float) -> void:
	var samples := PackedFloat32Array()
	var lo := 0.0
	var mid := 0.0
	for i in int(RATE * tail):
		var t := float(i) / RATE
		var noise := rng.randf_range(-1, 1)
		mid += (noise - mid) * 0.44
		lo += (mid - lo) * 0.082
		var shell := sin(TAU * (bass * t + 0.46 * (1.0 - exp(-96 * t))))
		var punch := body * (2.1 * lo + 0.67 * shell) * exp(-8 * t / tail)
		var snap := bite * (mid * 1.74 + noise) * exp(-111 * t)
		snap += 0.34 * _latch(t - 0.024, 619, mid)
		var ring := 0.0
		if label in ["hit", "credit"]:
			ring = 0.23 * sin(TAU * 1278 * t) * exp(-t * 45)
			if label == "credit" and t > 0.051:
				ring += 0.35 * sin(TAU * 1842 * (t - 0.051)) * exp(-(t - 0.051) * 21)
		if label == "impact":
			snap += 0.22 * _latch(t - 0.068, 1431, mid) + 0.14 * _latch(t - 0.103, 1138, mid)
		var fade := smoothstep(0, 0.00065, t) * (1.0 - smoothstep(0.8 * tail, tail, t))
		samples.append(tanh((punch + snap + ring) * 1.53) * 0.88 * fade)
	_save(label, samples)



func _chord(label: String, notes: Array, gap: float, tail: float) -> void:
	var samples := PackedFloat32Array()
	var duration := tail + gap * (notes.size() - 1)
	for i in int(RATE * duration):
		var sound := 0.0
		for n in notes.size():
			var t := float(i) / RATE - gap * n
			if t < 0.0:
				continue
			var phase: float = TAU * notes[n] * t
			var ring := sin(phase) + 0.26 * sin(phase * 2.003) + 0.085 * sin(phase * 3.98)
			sound += ring * exp(-6.8 * t / tail) * smoothstep(0.0, 0.004, t)
		samples.append(sound * 0.29)
	_save(label, samples)


func _latch(t: float, pitch: float, grit: float) -> float:
	if t < 0.0 or t > 0.11:
		return 0.0
	var spring := sin(TAU * pitch * t) + 0.53 * sin(TAU * pitch * 2.38 * t)
	return (spring * 0.42 + grit * 1.85) * exp(-t * 83.0) * smoothstep(0.0, 0.0009, t)


func _dial() -> void:
	var samples := PackedFloat32Array()
	var air := 0.0
	for i in int(RATE * 0.19):
		var t := float(i) / RATE
		air = lerpf(air, rng.randf_range(-1.0, 1.0), 0.32)
		var slide := air * sin(PI * t / 0.19) * 0.45
		var click := 0.28 * _latch(t - 0.027, 832, air) + 0.49 * _latch(t - 0.119, 396, air)
		samples.append(slide + click)
	_save("dial", samples)


func _save(label: String, samples: PackedFloat32Array, looped := false) -> void:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	var peak := 0.0
	for i in samples.size():
		peak = maxf(peak, absf(samples[i]))
		bytes.encode_s16(2 * i, roundi(clampf(samples[i], -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = bytes
	if looped:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = samples.size()
	var result := ResourceSaver.save(stream, OUT + label + ".res", ResourceSaver.FLAG_COMPRESS)
	print("AUDIO %s  samples=%d  peak=%.3f  %s" % [label, samples.size(), peak, error_string(result)])
	if peak == 0 or peak > 1.0 or result != OK:
		failed = true
