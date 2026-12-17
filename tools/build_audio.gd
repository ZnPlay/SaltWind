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
	_pulse()
	_chord("hit", [1046.5, 1567.98], 0.028, 0.135)
	_chord("credit", [784.0, 1174.66, 1567.98], 0.06, 0.29)
	_chord("hurt", [146.83, 110.0], 0.022, 0.15)
	_chord("out", [392.0, 293.66, 220.0], 0.11, 0.41)
	_recharge()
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


func _pulse() -> void:
	# A short air transient, a low body resonance and a few filtered early
	# reflections off the street. All layers are summed into a single voice.
	var samples := PackedFloat32Array()
	var mid := 0.0
	var low := 0.0
	var wall := 0.0
	var tail := PackedFloat32Array()
	for i in int(RATE * 0.32):
		var t := float(i) / RATE
		var noise := rng.randf_range(-1.0, 1.0)
		mid += (noise - mid) * 0.44
		low += (mid - low) * 0.098
		var snap := ((noise - mid) * exp(-t * 192) + 1.35 * mid * exp(-t * 68))
		var body := 0.48 * sin(TAU * (89.0 * t + 1.98 * (1.0 - exp(-72.0 * t))))
		var dry := snap + (1.43 * low + body) * exp(-t * 27)
		dry += 0.14 * sin(TAU * 568.0 * t) * exp(-t * 66)
		dry *= smoothstep(0.0, 0.00067, t)
		wall += (dry - wall) * 0.42
		tail.append(wall)
		var room := 0.0
		if i >= 579:
			room += tail[i - 579] * 0.25
		if i >= 994:
			room -= tail[i - 994] * 0.19
		if i >= 1687:
			room += tail[i - 1687] * 0.13
		room += 0.21 * mid * exp(-t * 14.0) * smoothstep(0.02, 0.042, t)
		var fade := 1.0 - smoothstep(0.26, 0.32, t)
		samples.append(tanh(1.36 * (dry + room)) * 0.92 * fade)
	_save("pulse", samples)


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


func _recharge() -> void:
	var samples := PackedFloat32Array()
	var grit := 0.0
	var cloth := 0.0
	for i in int(RATE * 1.38):
		var t := float(i) / RATE
		grit += (rng.randf_range(-1.0, 1.0) - grit) * 0.59
		cloth += (grit - cloth) * 0.24
		var slide := exp(-pow(8.4 * (t - 0.36), 2)) + 0.68 * exp(-pow(7.1 * (t - 1.0), 2))
		var sound := (0.53 * cloth + 0.062 * grit) * slide
		sound += 0.41 * _latch(t - 0.166, 750, grit)
		sound += 0.25 * _latch(t - 0.212, 510, grit)
		sound += 0.3 * _latch(t - 0.762, 380, grit)
		sound += 0.63 * _latch(t - 1.142, 294, grit)
		sound += 0.47 * _latch(t - 1.21, 961, grit)
		samples.append(tanh(sound * 1.13) * 0.89)
	_save("charge", samples)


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
