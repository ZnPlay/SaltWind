extends RefCounted

# The SW-20 is a fictional field instrument. The open frame, transmitter,
# rubber overmould, palms and removable power module use the same material.
# Origin is the centre of the optical window. The player looks along -Z.
const Kit = preload("res://tools/kit_geometry.gd")
const GRAPHITE := Color(0.192, 0.209, 0.211, Kit.ENAMEL)
const COAT := Color(0.279, 0.293, 0.287, Kit.ENAMEL)
const STEEL := Color(0.445, 0.462, 0.450, Kit.ENAMEL)
const PEWTER := Color(0.516, 0.479, 0.405, Kit.ENAMEL)
const GRIP := Color(0.123, 0.136, 0.145, Kit.LEATHER)
const SEAL := Color(0.078, 0.083, 0.094, Kit.LEATHER)
const GOLD := Color(0.808, 0.539, 0.169, Kit.ENAMEL)
const LED := Color(0.672, 0.880, 0.928, Kit.LIGHT)
const KEY := Color(0.484, 0.434, 0.351, Kit.LEATHER)
const HIDE := Color(0.280, 0.267, 0.236, Kit.LEATHER)
const PALM := Color(0.219, 0.217, 0.203, Kit.LEATHER)
const THREAD := Color("a39778")
const PLATE := Rect2(10, 10, 1004, 184)
const BARCODE := Rect2(6, 213, 500, 142)
const TAG := Rect2(518, 214, 498, 140)


func unit() -> Kit:
	var m := Kit.new()
	# Lower chamois, black seam and bevelled housing.
	m.casework(Vector3(0, -0.091, -0.063), Vector3(0.055, 0.077, 0.312), 0.008, GRIP)
	m.casework(Vector3(0, -0.073, -0.059), Vector3(0.067, 0.053, 0.304), 0.009, COAT)
	m.casework(Vector3(0, -0.071, -0.003), Vector3(0.070, 0.040, 0.141), 0.006, GRAPHITE)
	m.casework(Vector3(0, -0.069, 0.061), Vector3(0.069, 0.046, 0.079), 0.009, SEAL)
	m.casework(Vector3(0, -0.064, 0.056), Vector3(0.067, 0.046, 0.079), 0.006, COAT)
	m.casework(Vector3(0, -0.064, 0.093), Vector3(0.061, 0.039, 0.013), 0.004, GRIP)
	for k in 7:
		m.casework(Vector3(0, -0.043, 0.058 + k * 0.0048), Vector3(0.055, 0.006, 0.003), 0.001, GRAPHITE)
	m.casework(Vector3(0, -0.049, -0.075), Vector3(0.048, 0.016, 0.26), 0.003, SEAL)
	m.casework(Vector3(0, -0.050, -0.142), Vector3(0.044, 0.022, 0.13), 0.003, COAT)
	for k in 9:
		var c := Vector3(0, -0.038, -0.103 - 0.012 * k)
		m.casework(c, Vector3(0.029, 0.0043, 0.0074), 0.0017, GRIP)
		m.face(c + Vector3.UP * 0.0022, Vector3.RIGHT * 0.013, Vector3.FORWARD * 0.0008, COAT)
	for s: float in [-1, 1]:
		var x := Vector3.RIGHT * s
		var z := Vector3.FORWARD * s
		m.casework(Vector3(s * 0.033, -0.069, -0.061), Vector3(0.009, 0.047, 0.244), 0.004, GRAPHITE)
		m.casework(Vector3(s * 0.035, -0.072, -0.008), Vector3(0.010, 0.041, 0.094), 0.003, COAT)
		m.casework(Vector3(s * 0.039, -0.066, -0.003), Vector3(0.004, 0.023, 0.068), 0.0015, SEAL)
		m.label(Vector3(s * 0.0412, -0.066, -0.003), z * 0.031, Vector3.UP * 0.0096, BARCODE)
		m.casework(Vector3(s * 0.038, -0.071, -0.109), Vector3(0.008, 0.031, 0.109), 0.003, GRIP)
		for j in 7:
			var at := Vector3(s * 0.042, -0.071, -0.073 - j * 0.0113)
			m.casework(at, Vector3(0.0029, 0.022, 0.0063), 0.0009, COAT, Basis(Vector3.RIGHT, 0.32))
		for offset in [0.049, -0.046, -0.157, -0.204]:
			_stud(m, Vector3(s * 0.038, -0.076, offset), x, 0.0043)
		m.casework(Vector3(s * 0.025, -0.052, -0.149), Vector3(0.009, 0.013, 0.119), 0.002, GRAPHITE)
		m.box(Vector3(s * 0.026, -0.045, -0.117), Vector3(0.005, 0.002, 0.041), STEEL)
		m.casework(Vector3(s * 0.021, -0.062, -0.243), Vector3(0.015, 0.054, 0.068), 0.005, GRAPHITE)
	# Front cell, visible over the hand. The two sliders break up the silhouette.
	m.casework(Vector3(0, -0.064, -0.246), Vector3(0.046, 0.052, 0.072), 0.009, GRIP)
	m.casework(Vector3(0, -0.071, -0.212), Vector3(0.077, 0.070, 0.017), 0.004, PEWTER)
	m.casework(Vector3(0, -0.071, -0.219), Vector3(0.079, 0.071, 0.011), 0.003, GRAPHITE)
	m.casework(Vector3(0, -0.067, -0.269), Vector3(0.060, 0.061, 0.018), 0.003, GOLD)
	m.casework(Vector3(0, -0.067, -0.288), Vector3(0.067, 0.068, 0.025), 0.005, COAT)
	m.casework(Vector3(0, -0.067, -0.304), Vector3(0.052, 0.052, 0.016), 0.007, GRIP)
	m.box(Vector3(0, -0.067, -0.313), Vector3(0.041, 0.043, 0.003), LED)
	_window(m)
	return m


func _stud(m: Kit, p: Vector3, axis: Vector3, r: float) -> void:
	var b := Basis(Quaternion(Vector3.UP, axis))
	m.column(p, r * 0.37, r, r, SEAL, 12, b)
	m.column(p + axis * r * 0.24, r * 0.30, r * 0.89, r * 0.77, PEWTER, 12, b)
	m.column(p + axis * r * 0.43, r * 0.13, r * 0.49, r * 0.48, GRIP, 6, b)


# Matched, rounded rings keep the middle completely open. No second viewport
# or screen-reading material is used when changing the field of view.
func _ring(half: Vector2, radius: float, z: float) -> PackedVector3Array:
	var points := PackedVector3Array()
	for corner in 4:
		var mid := (corner + 0.5) * PI * 0.5
		var x := (half.x - radius) * signf(cos(mid))
		var y := (half.y - radius) * signf(sin(mid))
		for i in 6:
			var angle := (corner + i * 0.2) * PI * 0.5
			points.append(Vector3(x + radius * cos(angle), y + radius * sin(angle), z))
	return points


func _window(m: Kit) -> void:
	var previous := _ring(Vector2(0.030, 0.023), 0.009, -0.013)
	# Each step is half size, corner radius, depth and finish.
	for row in [
		[0.030, 0.023, 0.009, 0.010, SEAL],
		[0.0306, 0.0236, 0.009, 0.011, Color(0.195, 0.277, 0.294, Kit.GLASS)],
		[0.0313, 0.0243, 0.009, 0.011, GRAPHITE],
		[0.032, 0.025, 0.010, 0.012, GRIP],
		[0.0325, 0.0255, 0.010, 0.012, STEEL],
		[0.033, 0.026, 0.011, 0.013, SEAL],
		[0.0368, 0.0298, 0.013, 0.013, GRAPHITE],
		[0.038, 0.031, 0.013, 0.0114, COAT],
		[0.038, 0.031, 0.013, -0.016, GRAPHITE],
		[0.036, 0.029, 0.012, -0.019, COAT],
		[0.031, 0.024, 0.010, -0.019, GRIP],
		[0.030, 0.023, 0.009, -0.013, SEAL]
	]:
		var ring := _ring(Vector2(row[0], row[1]), row[2], row[3])
		for i in ring.size():
			var k := (i + 1) % ring.size()
			m.quad(previous[i], ring[i], ring[k], previous[k], row[4])
		previous = ring
	m.casework(Vector3(0, -0.043, 0), Vector3(0.087, 0.010, 0.066), 0.003, GRIP)
	m.casework(Vector3(0, -0.034, 0), Vector3(0.080, 0.017, 0.054), 0.003, GRAPHITE)
	m.casework(Vector3(0, -0.035, 0.022), Vector3(0.079, 0.018, 0.014), 0.002, COAT)
	m.casework(Vector3(0, -0.033, 0.029), Vector3(0.055, 0.012, 0.0023), 0.0009, SEAL)
	m.label(Vector3(0, -0.033, 0.0303), Vector3.RIGHT * 0.026, Vector3.UP * 0.005, PLATE)
	for s: float in [-1, 1]:
		var x := Vector3.RIGHT * s
		m.casework(Vector3(0.036 * s, -0.019, -0.001), Vector3(0.011, 0.036, 0.034), 0.002, GRAPHITE)
		_stud(m, Vector3(s * 0.0328, -0.033, 0.0294), Vector3.BACK, 0.0032)
		_stud(m, Vector3(s * 0.0413, -0.007, -0.003), x, 0.0041)
		m.casework(Vector3(s * 0.043, -0.044, 0.002), Vector3(0.011, 0.012, 0.054), 0.002, GRIP)
		m.box(Vector3(0.0368 * s, -0.019, 0.0164), Vector3(0.0046, 0.0013, 0.001), PEWTER)
	# Knurled ceramic control and a small status strip.
	var axis := Basis(Vector3.BACK, PI / 2)
	var knob := Vector3(-0.044, -0.025, 0.001)
	m.column(knob, 0.013, 0.014, 0.014, SEAL, 24, axis)
	m.column(knob + Vector3.LEFT * 0.006, 0.009, 0.0136, 0.013, COAT, 22, axis)
	m.column(knob + Vector3.LEFT * 0.011, 0.0029, 0.0115, 0.0112, GRIP, 22, axis)
	for i in 32:
		var b := axis * Basis(Vector3.UP, i * TAU / 32)
		m.box(
			knob + b * Vector3(0, 0.005, 0.0134),
			Vector3(0.001, 0.008, 0.0014),
			PEWTER if i == 0 else GRAPHITE,
			b
		)
	m.label(
		knob + Vector3.LEFT * 0.0126, Vector3.BACK * 0.0107, Vector3.UP * 0.0107, Rect2(542, 564, 456, 456)
	)
	m.casework(Vector3(0, -0.0399, 0.048), Vector3(0.037, 0.004, 0.016), 0.0017, GRIP)
	for i in 4:
		m.box(Vector3((i - 1.5) * 0.0068, -0.0377, 0.048), Vector3(0.0043, 0.001, 0.0039), LED)
	m.casework(Vector3(-0.039, -0.053, 0.044), Vector3(0.017, 0.023, 0.024), 0.003, GRAPHITE)
	_stud(m, Vector3(-0.041, -0.053, 0.055), Vector3.BACK, 0.005)
	m.label(Vector3(-0.0356, -0.067, 0.073), Vector3.BACK * 0.017, Vector3.UP * 0.0049, TAG)


func support(side: int) -> Kit:
	var m := Kit.new()
	var wrist := Vector3(-0.091, -0.110, -0.125)
	var arm := Vector3(-0.336, -0.236, 0.152)
	_sleeve(m, arm, wrist, side)
	var palm := Vector3(-0.053, -0.104, -0.160)
	var tilt := Basis(Vector3.BACK, -0.49) * Basis(Vector3.UP, -0.32)
	m.oval(palm, Vector3(0.038, 0.046, 0.063), PALM, tilt, 16, 9)
	m.oval(palm + Vector3(-0.017, 0.002, 0.0), Vector3(0.029, 0.037, 0.056), HIDE, tilt, 16, 8)
	var pad := Basis(Vector3.BACK, -0.43) * Basis(Vector3.UP, -0.34)
	m.casework(palm + Vector3(-0.037, 0.009, -0.004), Vector3(0.014, 0.044, 0.066), 0.006, KEY, pad)
	# Four curved fingers wrap under the insulated part, with a separate thumb
	# and stitched reinforced patches. Only the hand moves during an interaction.
	for i in 4:
		var z := -0.197 + 0.0207 * i
		var y := -0.119 + i * 0.0024
		var end := Vector3(-0.023, y - 0.014, z - 0.004)
		var base := Vector3(-0.052, y, z)
		var tip := Vector3(0.041 - i * 0.003, y + 0.004, z - 0.007)
		var curve := end + Vector3(0.043, 0.002, -0.001)
		m.link(base, end, 0.0146, 0.0115, HIDE, 10)
		m.link(end, curve, 0.0116, 0.0103, PALM, 10)
		m.link(curve, tip, 0.0106, 0.0098, HIDE, 10)
		m.oval(base + Vector3(-0.018, -0.004, -0.003), Vector3(0.013, 0.014, 0.0092), KEY, tilt, 9, 5)
		var arc := palm + pad * Vector3(-0.045, 0.006, (i - 1.5) * 0.0146)
		m.casework(arc, Vector3(0.007, 0.028, 0.0098), 0.003, GRIP, pad)
	var a := Vector3(-0.075, -0.082, -0.125)
	var b := Vector3(-0.065, -0.055, -0.148)
	var c := Vector3(-0.052, -0.048, -0.182)
	var d := Vector3(-0.041, -0.052, -0.199)
	m.link(a, b, 0.023, 0.0187, HIDE, 16)
	m.link(b, c, 0.0185, 0.0154, HIDE, 16)
	m.oval(b, Vector3(0.0186, 0.0187, 0.0192), HIDE, tilt, 16, 7)
	m.link(c, d, 0.0159, 0.0139, KEY, 16)
	m.oval(d, Vector3(0.012, 0.0126, 0.0142), HIDE, tilt, 14, 7)
	var along := b.direction_to(c)
	var nb := Basis(Quaternion(Vector3.UP, along))
	for t: float in [0.63, 0.76, 0.9]:
		m.column(b.lerp(c, t), 0.0021, 0.0175, 0.0175, PALM, 16, nb)
	for i in 13:
		var t := (i + 0.5) / 14.0
		var point := b.lerp(d, t) + Vector3(-0.011, 0.011, 0.0001)
		m.box(point, Vector3(0.001, 0.001, 0.0028), THREAD, nb * Basis(Vector3.RIGHT, PI / 2))
	m.link(a + Vector3(-0.012, 0.009, 0), b + Vector3(-0.009, 0.009, -0.003), 0.009, 0.009, PALM, 10)
	m.link(b + Vector3(-0.009, 0.011, 0), c + Vector3(-0.007, 0.009, 0), 0.007, 0.005, PALM, 10)
	for k in 3:
		m.column(
			a.lerp(b, 0.35 + 0.156 * k),
			0.0023,
			0.0229,
			0.0232,
			PALM,
			12,
			Basis(Quaternion(Vector3.UP, a.direction_to(b)))
		)
	return m


func primary(side: int) -> Kit:
	var m := Kit.new()
	var palm := Vector3(0.043, -0.117, 0.053)
	var wrist := Vector3(0.071, -0.123, 0.089)
	_sleeve(m, Vector3(0.242, -0.217, 0.386), wrist, side)
	m.oval(palm, Vector3(0.039, 0.048, 0.051), HIDE, Basis(Vector3.RIGHT, 0.21), 14)
	m.oval(palm + Vector3(0.017, 0.009, 0), Vector3(0.025, 0.040, 0.040), KEY, Basis.IDENTITY, 14)
	m.link(palm + Vector3(0, 0.027, 0.011), Vector3(0.038, -0.071, 0.034), 0.022, 0.014, HIDE)
	for i in 4:
		var base := Vector3(0.047, -0.093 - 0.018 * i, 0.036)
		var knuckle := base + Vector3(-0.021, -0.006, -0.032)
		m.link(base, knuckle, 0.013, 0.0108, HIDE)
		m.link(knuckle, knuckle + Vector3(-0.046, 0, 0), 0.0108, 0.011, PALM)
	return m


func _sleeve(m: Kit, arm: Vector3, hand: Vector3, side: int) -> void:
	var dir := arm.direction_to(hand)
	var b := Basis(Quaternion(Vector3.UP, dir))
	var shade := Color(Color("555e60") if side == Tuning.CT else Color("a18c67"), Kit.CANVAS)
	var length := arm.distance_to(hand)
	var cloth: Array[Vector4] = [
		Vector4(-length, 0.082, 0.081, 0),
		Vector4(-0.29, 0.069, 0.072, 0.002),
		Vector4(-0.27, 0.079, 0.070, 0.003),
		Vector4(-0.22, 0.069, 0.064, 0),
		Vector4(-0.19, 0.064, 0.063, -0.001),
		Vector4(-0.18, 0.067, 0.068, 0.001),
		Vector4(-0.16, 0.061, 0.060, 0.003),
		Vector4(-0.135, 0.066, 0.067, 0.003),
		Vector4(-0.127, 0.056, 0.060, 0.003),
		Vector4(-0.116, 0.062, 0.064, 0.002),
		Vector4(-0.093, 0.058, 0.056, 0),
		Vector4(-0.085, 0.054, 0.052, 0),
		Vector4(-0.081, 0.062, 0.058, 0),
		Vector4(-0.068, 0.049, 0.051, 0),
		Vector4(-0.056, 0.048, 0.045, 0)
	]
	m.loft(hand, cloth, shade, 20, b, 0.005)
	m.column(hand - dir * 0.064, 0.033, 0.060, 0.051, shade.darkened(0.27), 20, b)
	m.column(hand - dir * 0.081, 0.0054, 0.061, 0.061, shade.darkened(0.08), 20, b)
	m.column(hand - dir * 0.021, 0.074, 0.048, 0.038, HIDE, 20, b)
	m.column(hand - dir * 0.036, 0.031, 0.052, 0.049, GRIP, 20, b)
	for y in [-0.051, -0.024]:
		m.column(hand + dir * y, 0.0031, 0.052, 0.052, KEY, 20, b)
	for i in 36:
		var rotation := b * Basis(Vector3.UP, i * TAU / 36)
		m.box(hand + rotation * Vector3(0, -0.028, 0.0516), Vector3(0.0041, 0.00095, 0.001), THREAD, rotation)
	var base := hand - dir * 0.038
	var y := (Vector3.UP - dir * dir.dot(Vector3.UP)).normalized()
	var x := y.cross(dir)
	var patch := Basis(x, y, dir)
	m.casework(base + y * 0.050, Vector3(0.049, 0.008, 0.028), 0.003, KEY, patch)
	m.casework(base + y * 0.054, Vector3(0.033, 0.004, 0.019), 0.0013, GRIP, patch)
	for i in 3:
		m.box(
			base + patch * Vector3(-0.005 + i * 0.006, 0.0565, 0),
			Vector3(0.003, 0.001, 0.013),
			KEY,
			patch * Basis(Vector3.UP, -0.29)
		)
