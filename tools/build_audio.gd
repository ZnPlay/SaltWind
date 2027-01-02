extends SceneTree

# Offline only. Import the processed field recordings and synthesize the UI cues.
const RATE := 22050
const OUT := "res://assets/audio/"
var rng := RandomNumberGenerator.new()
var failed := false


func _initialize() -> void:
	rng.seed = 42001
	DirAccess.make_dir_recursive_absolute(OUT)
	_wind()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--recordings="):
			_recordings(arg.trim_prefix("--recordings="))
	_impacts("hit", 197, 0.78, 0.48, 0.18)
	_impacts("credit", 157, 0.85, 0.57, 0.35)
	_impacts("hurt", 81, 0.42, 1.13, 0.25)
	_swing()
	_chord("out", [392.0, 293.66, 220.0], 0.11, 0.41)
	_chord("ready", [523.25, 784.0, 1046.5], 0.09, 0.42)
	_chord("spawn", [587.33, 880.0], 0.07, 0.26)
	_chord("victory", [392.0, 493.88, 587.33, 784.0], 0.145, 1.15)
	_chord("defeat", [392.0, 329.63, 293.66, 196.0], 0.145, 1.12)
	_chord("draw", [392.0, 523.25, 392.0], 0.145, 0.95)
	_chord("awaken", [440.0, 659.25, 880.0, 1318.51], 0.119, 0.73)
	_chord("hold", [587.33, 880.0], 0.021, 0.174)
	_dial()
	_device(false)
	_device(true)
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


func _recordings(folder: String) -> void:
	var names := ["equip", "mag_out", "mag_in", "rack", "empty", "strike", "land", "bolt_open", "bolt_close", "loaded",
		"rifle_far", "sniper_far", "pistol_far", "rifle_wake", "sniper_wake", "pistol_wake"]
	for family: String in ["rifle", "sniper", "pistol", "rifle_room", "sniper_room", "pistol_room",
			"flyby", "step", "grit", "impact", "timber", "sand", "body", "helmet"]:
		for variant: String in ["", "_b", "_c"]:
			names.append(family + variant)
	for label: String in names:
		var stream := AudioStreamWAV.load_from_file(folder.path_join(label + ".wav"))
		var wake := label.ends_with("_wake")
		if not stream or stream.mix_rate != (16000 if wake else 44100) or stream.stereo \
				or stream.format != AudioStreamWAV.FORMAT_16_BITS or stream.get_length() < 0.08 \
				or (wake and stream.get_length() != 5.0):
			push_error("Invalid field recording: " + label)
			failed = true
			return
		var result := ResourceSaver.save(stream, OUT + label + ".res", ResourceSaver.FLAG_COMPRESS)
		if result != OK:
			push_error(label + " " + error_string(result))
			failed = true
			return
	print("Imported ", names.size(), " field recordings")


func _swing() -> void:
	const DURATION := 0.24
	var samples := PackedFloat32Array()
	var grit := 0.0
	var cloth := 0.0
	for i in int(RATE * DURATION):
		var t := float(i) / RATE
		grit += (rng.randf_range(-1, 1) - grit) * 0.61
		cloth += (grit - cloth) * 0.19
		var slide := pow(sin(PI * t / DURATION), 2.3)
		var sound := 1.68 * (cloth + 0.085 * grit) * slide
		samples.append(tanh(sound * 1.7) * 0.86)
	_save("swing", samples)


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


# A short piezo pulse cuts through gunfire without an accumulating musical tail.
func _pulse(t: float, hz: float, width: float) -> float:
	if t < 0 or t >= width:
		return 0.0
	var phase := TAU * hz * t
	var edge := smoothstep(0, 0.003, t) * (1.0 - smoothstep(width - 0.014, width, t))
	return (sin(phase) + 0.18 * sin(phase * 2.02) + 0.09 * sin(phase * 3.0)) * edge


func _device(safe: bool) -> void:
	var samples := PackedFloat32Array()
	var grit := 0.0
	for i in roundi(RATE * (0.68 if safe else 0.13)):
		var t := float(i) / RATE
		grit = lerpf(grit, rng.randf_range(-1, 1), 0.51)
		var sound := 0.44 * _latch(t, 689, grit)
		if safe:
			# Relay disengages, two acknowledgement pulses, then a falling power whine.
			sound += 0.59 * _latch(t - 0.048, 353, grit)
			sound += 0.35 * _pulse(t - 0.082, 1040, 0.076) + 0.33 * _pulse(t - 0.199, 1560, 0.138)
			var off := maxf(t - 0.335, 0)
			sound += 0.17 * _pulse(off, 860 - 956 * off, 0.34) * exp(-off * 9)
		else:
			sound += 0.38 * _pulse(t - 0.004, 1470, 0.078)
		samples.append(tanh(sound * 1.24))
	_save("rest" if safe else "countdown", samples)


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
