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
	_chord("charge", [369.99, 554.37, 739.99, 1108.73], 0.078, 0.32)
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
	var samples := PackedFloat32Array()
	for i in int(RATE * 0.32):
		var t := float(i) / RATE
		var sweep := TAU * (186.0 * t + 18.5 * (1.0 - exp(-56.0 * t)))
		var sound := sin(sweep) * exp(-t * 24) + sin(2.01 * sweep) * 0.28 * exp(-t * 35)
		sound += 0.19 * sin(TAU * 987.77 * t) * exp(-t * 16)
		sound += rng.randf_range(-0.2, 0.2) * exp(-t * 38)
		samples.append(sound * 0.64 * smoothstep(0.0, 0.003, t))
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


func _dial() -> void:
	var samples := PackedFloat32Array()
	var air := 0.0
	for i in int(RATE * 0.19):
		var t := float(i) / RATE
		air = lerpf(air, rng.randf_range(-1.0, 1.0), 0.32)
		var slide := air * sin(PI * t / 0.19) * 0.34
		var elapsed := maxf(t - 0.058, 0.0)
		var click := (sin(TAU * 1760.0 * elapsed) + 0.61 * sin(TAU * 2447.0 * elapsed))
		samples.append(slide + click * exp(-elapsed * 47.0) * 0.205)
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
