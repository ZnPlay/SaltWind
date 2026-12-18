extends RefCounted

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
const PLATE := Rect2(10, 10, 1004, 184)
const BARCODE := Rect2(6, 213, 500, 142)
const TAG := Rect2(518, 214, 498, 140)


# The local origin is the sight axis. Keep the optic, receiver and barrel in one
# opaque surface. The independent magazine and moving parts use local pivots.
const OXIDE := Color(0.128, 0.139, 0.151, Kit.ENAMEL)
const DESERT := Color(0.475, 0.420, 0.319, Kit.ENAMEL)
const IRON := Color(0.258, 0.265, 0.258, Kit.ENAMEL)
const BRASS := Color(0.732, 0.586, 0.344, Kit.ENAMEL)
const POLISH := Color(0.609, 0.630, 0.631, Kit.ENAMEL)


func _axial(m: Kit, height: float, z: float, length: float, radius: float, finish: Color,
		edges := 20, x := 0.0) -> void:
	m.column(Vector3(x, height, z), length, radius, radius, finish, edges, Basis(Vector3.RIGHT, PI * 0.5))


func long_arm(sniper: bool) -> Kit:
	var m := Kit.new()
	var coat := DESERT if sniper else IRON
	var tint := PEWTER if sniper else GRAPHITE
	# Cheek rest, wrist, trigger guard and the raised spine of the upper.
	_axial(m, -0.075, 0.131, 0.148, 0.018, OXIDE)
	m.casework(Vector3(0, -0.091, 0.165), Vector3(0.049, 0.070, 0.107), 0.010, GRIP)
	m.casework(Vector3(0, -0.069, 0.167), Vector3(0.053, 0.034, 0.101), 0.011, coat)
	m.casework(Vector3(0, -0.145, 0.048), Vector3(0.036, 0.102, 0.044), 0.008, GRIP, Basis(Vector3.RIGHT, -0.31))
	m.casework(Vector3(0, -0.118, 0.002), Vector3(0.014, 0.008, 0.065), 0.003, OXIDE)
	m.casework(Vector3(0, -0.106, 0.009), Vector3(0.007, 0.023, 0.007), 0.002, STEEL, Basis(Vector3.RIGHT, -0.17))
	m.casework(Vector3(0, -0.085, -0.004), Vector3(0.051, 0.041, 0.182), 0.006, tint)
	m.casework(Vector3(0, -0.104, -0.058), Vector3(0.049, 0.035, 0.082), 0.004, coat, Basis(Vector3.RIGHT, 0.095))
	m.casework(Vector3(0, -0.119, -0.058), Vector3(0.053, 0.008, 0.085), 0.002, OXIDE)
	m.casework(Vector3(0, -0.062, -0.014), Vector3(0.049, 0.040, 0.207), 0.007, coat)
	_axial(m, -0.058, -0.018, 0.226, 0.018, GRAPHITE)
	m.casework(Vector3(0, -0.044, -0.010), Vector3(0.033, 0.011, 0.209), 0.003, GRIP)
	m.casework(Vector3(0, -0.066, 0.089), Vector3(0.051, 0.046, 0.023), 0.005, OXIDE)
	for s: float in [-1, 1]:
		var x := Vector3.RIGHT * s
		m.casework(Vector3(s * 0.024, -0.065, -0.045), Vector3(0.008, 0.025, 0.106), 0.003, tint)
		m.casework(Vector3(s * 0.028, -0.061, -0.035), Vector3(0.003, 0.017, 0.073), 0.001, SEAL)
		m.casework(Vector3(s * 0.026, -0.081, 0.049), Vector3(0.005, 0.034, 0.061), 0.002, coat)
		m.label(Vector3(s * 0.0286, -0.077, 0.044), Vector3.FORWARD * s * 0.022, Vector3.UP * 0.006, TAG)
		m.label(Vector3(s * 0.0251, -0.100, -0.057), Vector3.FORWARD * s * 0.026, Vector3.UP * 0.006, BARCODE)
		for z: float in [-0.087, 0.002, 0.072]:
			_stud(m, Vector3(s * 0.028, -0.081, z), x, 0.0038)
		m.casework(Vector3(s * 0.030, -0.090, 0.037), Vector3(0.005, 0.007, 0.027), 0.002, GRIP, Basis(Vector3.RIGHT, 0.32))
		_stud(m, Vector3(s * 0.029, -0.087, 0.049), x, 0.006)
		m.box(Vector3(s * 0.032, -0.083, 0.024), Vector3(0.001, 0.002, 0.002), GOLD)
		for j in 4:
			m.casework(Vector3(0.023 * s, -0.059, 0.016 + j * 0.0056), Vector3(0.006, 0.020, 0.003), 0.001, GRAPHITE, Basis(Vector3.RIGHT, -0.30))
	# Recessed vents, facets and interrupted rail silhouettes.
	var guard := 0.237 if sniper else 0.201
	var fore := -0.109 - guard * 0.5
	_axial(m, -0.068, fore, guard, 0.032, coat, 12)
	_axial(m, -0.068, -0.111, 0.022, 0.033, OXIDE, 16)
	_axial(m, -0.068, -0.118, 0.008, 0.034, STEEL if sniper else GRAPHITE, 16)
	for s: float in [-1, 1]:
		m.casework(Vector3(s * 0.027, -0.069, fore), Vector3(0.010, 0.035, guard - 0.016), 0.003, tint)
		for j in 6:
			var z := -0.142 - j * (guard - 0.059) / 5
			m.casework(Vector3(s * 0.0321, -0.065, z), Vector3(0.0022, 0.013, 0.022), 0.001, OXIDE)
			m.box(Vector3(s * 0.0333, -0.065, z), Vector3(0.0008, 0.010, 0.019), SEAL)
			m.box(Vector3(s * 0.020, -0.046, z), Vector3(0.011, 0.004, 0.019), SEAL, Basis(Vector3.BACK, s * -0.78))
		for z: float in [-0.124, -0.213, -0.288]:
			_stud(m, Vector3(0.0321 * s, -0.078, z), Vector3.RIGHT * s, 0.0031)
	m.casework(Vector3(0, -0.039, fore), Vector3(0.021, 0.009, guard), 0.002, OXIDE)
	for j in (34 if sniper else 30):
		var z := 0.080 - j * 0.0129
		if not sniper and absf(z) < 0.045:
			continue
		m.casework(Vector3(0, -0.037, z), Vector3(0.029, 0.006, 0.0078), 0.0019, IRON)
		if j % 5 == 1:
			m.face(Vector3(0, -0.03392, z), Vector3.RIGHT * 0.008, Vector3.FORWARD * 0.0004, PEWTER)
	var start := -0.109 - guard
	var end := -0.536 if sniper else -0.441
	_axial(m, -0.068, start, 0.019, 0.0328, GRAPHITE, 12)
	_axial(m, -0.068, start - 0.010, 0.008, 0.026, SEAL, 16)
	_axial(m, -0.068, (end + start) * 0.5, start - end, 0.0134, OXIDE)
	_axial(m, -0.068, start - 0.042, 0.023, 0.0165, IRON)
	for j in 3:
		_axial(m, -0.068, end + 0.050 + j * 0.005, 0.003, 0.016, IRON)
	_axial(m, -0.068, end + 0.022, 0.044, 0.019 if sniper else 0.016, GRAPHITE, 12)
	for j in 4:
		_axial(m, -0.068, end + 0.006 + j * 0.009, 0.004, 0.0198 if sniper else 0.0168, SEAL, 12)
	if sniper:
		_scope(m)
	else:
		_window(m)
		m.casework(Vector3(0, -0.032, -0.279), Vector3(0.031, 0.010, 0.025), 0.003, OXIDE)
		for s: float in [-1, 1]:
			m.casework(Vector3(s * 0.010, -0.019, -0.278), Vector3(0.005, 0.024, 0.011), 0.002, OXIDE, Basis(Vector3.FORWARD, s * 0.19))
		m.casework(Vector3(0, -0.020, -0.278), Vector3(0.003, 0.022, 0.005), 0.001, IRON)
	return m


func moving_parts(kind: int) -> Kit:
	var m := Kit.new()
	if kind == Weapons.Kind.PISTOL:
		_slide(m)
		return m
	for side: float in [-1, 1]:
		m.casework(Vector3(0.0289 * side, -0.061, -0.034), Vector3(0.003, 0.012, 0.070), 0.001, STEEL)
		m.casework(Vector3(0.0305 * side, -0.061, -0.042), Vector3(0.001, 0.010, 0.042), 0.0004, OXIDE)
	if kind == Weapons.Kind.SNIPER:
		m.link(Vector3(0.012, -0.062, 0.043), Vector3(0.066, -0.085, 0.064), 0.007, 0.005, GRAPHITE, 12)
		m.oval(Vector3(0.066, -0.085, 0.064), Vector3(0.012, 0.013, 0.014), GRIP)
	else:
		m.casework(Vector3(0, -0.052, 0.085), Vector3(0.067, 0.016, 0.020), 0.003, OXIDE)
		for side: float in [-1, 1]:
			m.casework(Vector3(side * 0.035, -0.052, 0.082), Vector3(0.014, 0.018, 0.023), 0.003, GRAPHITE)
			for i in 4:
				m.box(Vector3(side * 0.035, -0.057 + i * 0.003, 0.094), Vector3(0.011, 0.001, 0.001), STEEL)
		for s: float in [-1, 1]:
			_stud(m, Vector3(0.028 * s, -0.052, 0.096), Vector3.BACK, 0.0033)
	return m


func magazine(kind: int) -> Kit:
	var m := Kit.new()
	var pistol := kind == Weapons.Kind.PISTOL
	var length: float = [0.147, 0.088, 0.102][kind]
	var width := 0.023 if pistol else 0.035
	var depth := 0.032 if pistol else 0.065
	var at := Vector3(0, -0.093, 0.037) if pistol else Vector3(0, -0.098, -0.057)
	var b := Basis(Vector3.RIGHT, -0.26 if pistol else 0.115)
	var p := at - b.y * (length * 0.5)
	m.casework(p, Vector3(width, length, depth), 0.004, OXIDE, b)
	m.casework(at - b.y * length, Vector3(width + 0.005, 0.011, depth + 0.007), 0.002, GRAPHITE, b)
	for i in 2:
		_axial(m, at.y, at.z, depth * 0.78, 0.0055, BRASS, 12, (i - 0.5) * 0.012)
	for s: float in [-1, 1]:
		var side := Vector3.RIGHT * s * (width * 0.5)
		for j in 3:
			m.casework(p + side + b.z * (j - 1) * (depth * 0.24), Vector3(0.002, length * 0.76, depth * 0.13), 0.0008, GRAPHITE, b)
		for j in 5:
			m.column(p + side + b.y * (j - 2) * length * 0.125 + b.z * depth * 0.37, 0.002, 0.0018, 0.0018, SEAL, 8, Basis(Vector3.BACK, PI / 2))
	for i in 4:
		m.casework(at - b.y * (length * (0.47 + i * 0.14)), Vector3(width + 0.003, 0.003, depth + 0.002), 0.001, GRIP, b)
	m.label(p + b.z * (depth * 0.5 + 0.0003), b.x * (width * 0.39), b.y * (width * 0.13), BARCODE)
	return m


func _scope(m: Kit) -> void:
	# Machined ocular, adjustment turrets, clamps and a blue-tinted recess.
	_axial(m, 0, -0.040, 0.241, 0.018, GRAPHITE, 28)
	for z: float in [0.040, -0.104]:
		m.casework(Vector3(0, -0.026, z), Vector3(0.043, 0.023, 0.033), 0.004, OXIDE)
		_axial(m, 0, z, 0.024, 0.0225, OXIDE, 24)
		for side: float in [-1, 1]:
			m.casework(Vector3(side * 0.023, 0, z), Vector3(0.013, 0.009, 0.024), 0.001, IRON)
			for k: float in [-1, 1]:
				_stud(m, Vector3(side * 0.024, 0.004, z + k * 0.006), Vector3.UP, 0.0034)
			_stud(m, Vector3(side * 0.022, -0.027, z), Vector3.RIGHT * side, 0.005)
	for ring in [[-0.160, 0.066, 0.027, OXIDE], [-0.184, 0.050, 0.034, GRAPHITE],
		[-0.207, 0.007, 0.035, DESERT], [0.078, 0.061, 0.026, OXIDE],
		[0.095, 0.061, 0.030, IRON], [0.078, 0.016, 0.031, GRIP],
		[0.114, 0.014, 0.032, OXIDE], [0.124, 0.006, 0.033, GRIP],
		[0.127, 0.003, 0.032, GRAPHITE], [0.1284, 0.002, 0.029, SEAL],
		[0.1293, 0.001, 0.0267, Color(0.201, 0.289, 0.297, Kit.GLASS)],
		[0.130, 0.001, 0.0262, Color(0.054, 0.114, 0.149, Kit.GLASS)]]:
		_axial(m, 0, ring[0], ring[1], ring[2], ring[3], 36)
	for i in 52:
		var b := Basis(Vector3.BACK, i * TAU / 52)
		m.box(b * Vector3(0, 0.031, 0.079), Vector3(0.002, 0.002, 0.012), STEEL if i % 13 == 0 else GRAPHITE, b)
		m.box(b * Vector3(0, 0.032, 0.114), Vector3(0.002, 0.002, 0.011), IRON, b)
		if i % 2 == 0:
			m.box(b * Vector3(0, 0.0307, 0.095), Vector3(0.0008, 0.001, 0.003 if i % 4 else 0.008), PEWTER, b)
	m.oval(Vector3(-0.007, 0.008, 0.131), Vector3(0.013, 0.012, 0.001), Color(0.067, 0.145, 0.177, Kit.GLASS), Basis.IDENTITY, 20, 8)
	m.oval(Vector3(-0.011, 0.014, 0.132), Vector3(0.008, 0.002, 0.0007), Color(0.244, 0.350, 0.362, Kit.GLASS), Basis(Vector3.BACK, 0.58))
	for v: Vector3 in [Vector3.UP, Vector3.LEFT, Vector3.RIGHT]:
		var b := Basis(Quaternion(Vector3.UP, v))
		var at := Vector3(0, 0, -0.029)
		m.column(at + v * 0.022, 0.020, 0.016, 0.016, OXIDE, 20, b)
		m.column(at + v * 0.027, 0.002, 0.017, 0.017, PEWTER, 20, b)
		m.column(at + v * 0.036, 0.014, 0.018, 0.018, GRAPHITE, 24, b)
		m.column(at + v * 0.044, 0.002, 0.017, 0.016, OXIDE, 24, b)
		for j in 24:
			var turn := b * Basis(Vector3.UP, j * TAU / 24)
			m.box(at + turn * Vector3(0.018, 0.035, 0), Vector3(0.002, 0.010, 0.0015), IRON, turn)


func pistol() -> Kit:
	var m := Kit.new()
	m.casework(Vector3(0, -0.050, -0.046), Vector3(0.035, 0.024, 0.170), 0.004, GRIP)
	m.casework(Vector3(0, -0.042, 0.030), Vector3(0.038, 0.049, 0.071), 0.007, GRAPHITE)
	m.casework(Vector3(0, -0.062, -0.094), Vector3(0.032, 0.009, 0.075), 0.003, GRAPHITE)
	for i in 4:
		m.box(Vector3(0, -0.065, -0.126 + i * 0.012), Vector3(0.034, 0.005, 0.008), OXIDE)
	_axial(m, -0.030, -0.053, 0.188, 0.010, OXIDE)
	_axial(m, -0.030, -0.140, 0.016, 0.011, STEEL)
	var tilt := Basis(Vector3.RIGHT, -0.26)
	var hand := Vector3(0, -0.117, 0.043)
	m.casework(hand, Vector3(0.038, 0.128, 0.055), 0.008, GRIP, tilt)
	m.casework(hand - tilt.y * 0.061, Vector3(0.043, 0.011, 0.059), 0.004, GRAPHITE, tilt)
	m.casework(Vector3(0, -0.088, -0.012), Vector3(0.015, 0.008, 0.064), 0.003, OXIDE)
	m.casework(Vector3(0, -0.074, -0.042), Vector3(0.015, 0.035, 0.008), 0.003, OXIDE)
	m.casework(Vector3(0, -0.069, -0.013), Vector3(0.009, 0.026, 0.009), 0.002, GRIP, tilt)
	for s: float in [-1, 1]:
		var x := Vector3.RIGHT * s
		m.casework(x * 0.0187 + hand, Vector3(0.005, 0.094, 0.042), 0.002, OXIDE, tilt)
		for j in 14:
			m.box(hand + x * 0.021 + tilt.y * (j - 7) * 0.0065, Vector3(0.001, 0.003, 0.035), GRAPHITE, tilt)
		_stud(m, hand + x * 0.021 + tilt.y * 0.034, x, 0.005)
		m.casework(Vector3(0.020 * s, -0.048, 0.019), Vector3(0.007, 0.008, 0.027), 0.002, STEEL)
	return m


func _slide(m: Kit) -> void:
	m.casework(Vector3(0, -0.027, -0.034), Vector3(0.039, 0.036, 0.202), 0.005, IRON)
	m.casework(Vector3(0, -0.025, 0.067), Vector3(0.024, 0.028, 0.004), 0.0015, SEAL)
	m.casework(Vector3(0, -0.024, 0.069), Vector3(0.020, 0.024, 0.002), 0.0009, GRAPHITE)
	_stud(m, Vector3(0, -0.021, 0.070), Vector3.BACK, 0.0041)
	m.casework(Vector3(0, -0.010, -0.034), Vector3(0.029, 0.005, 0.054), 0.0018, OXIDE)
	m.casework(Vector3(0, -0.009, -0.036), Vector3(0.025, 0.004, 0.046), 0.0015, STEEL)
	for i in 7:
		m.box(Vector3((i - 3) * 0.0035, -0.0089, -0.095), Vector3(0.001, 0.001, 0.058), OXIDE)
	for s: float in [-1, 1]:
		for j in 15:
			var z := (0.058 - j * 0.005) if j < 8 else (-0.084 - (j - 8) * 0.005)
			m.box(Vector3(0.020 * s, -0.027, z), Vector3(0.0022, 0.026, 0.0026), OXIDE, Basis(Vector3.RIGHT, 0.21))
		m.label(Vector3(0.0197 * s, -0.027, -0.030), Vector3.FORWARD * s * 0.030, Vector3.UP * 0.009, TAG)
		m.casework(Vector3(s * 0.011, -0.005, 0.051), Vector3(0.013, 0.011, 0.019), 0.002, OXIDE)
		_axial(m, -0.0045, 0.061, 0.002, 0.0024, LED, 12, s * 0.010)
	m.casework(Vector3(0, -0.005, -0.125), Vector3(0.005, 0.009, 0.012), 0.001, OXIDE)
	_axial(m, -0.003, -0.118, 0.002, 0.0017, GOLD, 12)


func blade() -> Kit:
	var m := Kit.new()
	var x := 0.008
	var z := 0.029
	m.column(Vector3(x, -0.129, z), 0.136, 0.021, 0.018, GRIP, 12)
	for i in 11:
		m.column(Vector3(x, -0.188 + i * 0.010, z), 0.0065, 0.022, 0.022, GRAPHITE, 10)
	m.casework(Vector3(x, -0.202, z), Vector3(0.048, 0.017, 0.044), 0.006, STEEL)
	m.casework(Vector3(x - 0.003, -0.064, z), Vector3(0.085, 0.014, 0.033), 0.004, OXIDE)
	m.column(Vector3(x, -0.055, z), 0.007, 0.020, 0.018, DESERT, 12)
	# Tapered drop point with separate spine, fuller, bevel and edge planes.
	for side: float in [-1, 1]:
		var last := PackedVector3Array()
		for row in [[-0.056, -0.024, 0.018, 0.0038], [-0.026, -0.024, 0.019, 0.0036],
			[0.066, -0.025, 0.019, 0.0032], [0.097, -0.021, 0.019, 0.003],
			[0.123, -0.012, 0.017, 0.002], [0.168, 0.014, 0.0145, 0.00015]]:
			var next_ring := PackedVector3Array()
			for p: Vector2 in [Vector2(0, 0), Vector2(0.043, 0.19), Vector2(0.39, 1), Vector2(0.80, 1), Vector2(1, 0)]:
				next_ring.append(Vector3(x + lerpf(row[1], row[2], p.x), row[0], z + side * row[3] * p.y))
			if not last.is_empty():
				for i in 4:
					var tint: Color = [POLISH, STEEL, IRON, PEWTER][i]
					if side > 0:
						m.quad(last[i], last[i + 1], next_ring[i + 1], next_ring[i], tint)
					else:
						m.quad(last[i + 1], last[i], next_ring[i], next_ring[i + 1], tint)
			last = next_ring
		m.label(Vector3(x + 0.002, -0.027, z + side * 0.0039), Vector3.UP * 0.017 * side, Vector3.LEFT * 0.004, TAG)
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
	# Knurled windage control.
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
	m.casework(Vector3(-0.039, -0.053, 0.044), Vector3(0.017, 0.023, 0.024), 0.003, GRAPHITE)
	_stud(m, Vector3(-0.041, -0.053, 0.055), Vector3.BACK, 0.005)


# The cuff surrounds the wrist. Its other end follows a camera-space elbow
# while the hand can roll around the fore-end or reach for an interaction.
func sleeve(side: int, quality: int) -> Kit:
	var m := Kit.new()
	var tone := Color(Color("52616b") if side == Tuning.CT else Color("968264"), Kit.CANVAS)
	var b := Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN)
	var sides: int = [12, 18, 24][quality]
	# Supple palm heel, stitched tab and a gathered combat sleeve.
	m.loft(Vector3.ZERO, [
		Vector4(-0.030, 0.023, 0.028, 0), Vector4(-0.021, 0.032, 0.033, 0),
		Vector4(-0.004, 0.037, 0.036, 0), Vector4(0.014, 0.039, 0.038, 0),
		Vector4(0.031, 0.042, 0.041, 0), Vector4(0.053, 0.043, 0.041, 0)
	], HIDE, sides, b, 0.00065)
	m.loft(Vector3.ZERO, [
		Vector4(0.003, 0.039, 0.038, 0), Vector4(0.005, 0.041, 0.039, 0),
		Vector4(0.009, 0.042, 0.041, 0), Vector4(0.031, 0.044, 0.043, 0),
		Vector4(0.035, 0.043, 0.042, 0)
	], GRIP, sides, b)
	var cloth: Array[Vector4] = [
		Vector4(0.032, 0.042, 0.041, 0), Vector4(0.036, 0.047, 0.045, 0),
		Vector4(0.043, 0.048, 0.045, 0), Vector4(0.056, 0.049, 0.046, -0.001),
		Vector4(0.068, 0.050, 0.050, 0), Vector4(0.079, 0.058, 0.054, 0.001),
		Vector4(0.087, 0.055, 0.053, 0), Vector4(0.102, 0.060, 0.058, -0.002),
		Vector4(0.136, 0.058, 0.059, 0), Vector4(0.153, 0.063, 0.064, 0.001),
		Vector4(0.163, 0.060, 0.061, 0), Vector4(0.187, 0.068, 0.068, 0.002),
		Vector4(0.218, 0.065, 0.066, 0), Vector4(0.255, 0.075, 0.072, 0.002),
		Vector4(0.288, 0.069, 0.071, 0), Vector4(0.351, 0.081, 0.079, 0),
		Vector4(0.460, 0.085, 0.085, 0)
	]
	m.loft(Vector3.ZERO, cloth, tone, sides, b, 0.0047)
	m.casework(Vector3(0, 0.041, 0.020), Vector3(0.044, 0.007, 0.026), 0.003, PALM)
	for j in 3:
		m.box(Vector3((j-1) * 0.006, 0.0448, 0.020), Vector3(0.0033, 0.001, 0.013),
			KEY, Basis(Vector3.UP, -0.32))
	if quality > 0:
		# Stitch loops have their own radius so the seam follows the strap.
		for i in (20 if quality == 1 else 36):
			var basis := Basis(Vector3.BACK, (i + 0.5) * TAU / (20 if quality == 1 else 36))
			var r := 0.0424 if quality == 1 else 0.0425
			m.box(basis * Vector3(0, r, 0.008), Vector3(0.0033, 0.00155, 0.0011),
				Color("92846e", Kit.LEATHER), basis)
	if quality == 2:
		for j in 10:
			m.box(Vector3((j - 4.5) * 0.0039, 0.0447, 0.030), Vector3(0.0025, 0.00085, 0.0008), KEY)
	return m


# Fictional site controller. Key centres match FieldView's tap animation.
func terminal() -> Kit:
	var m := Kit.new()
	m.casework(Vector3.ZERO, Vector3(0.073, 0.148, 0.027), 0.006, GRIP)
	m.casework(Vector3(0, 0, 0.012), Vector3(0.068, 0.139, 0.009), 0.004, IRON)
	m.casework(Vector3(0, 0.039, 0.017), Vector3(0.059, 0.044, 0.007), 0.003, SEAL)
	m.box(Vector3(0, 0.039, 0.0206), Vector3(0.052, 0.036, 0.001), Color("133737", Kit.GLASS))
	for i in 7:
		var x := (i - 3) * 0.0066
		m.box(Vector3(x, 0.030, 0.0213), Vector3(0.0046, 0.0039, 0.0008), LED if i < 5 else PEWTER)
	for j in 5:
		m.box(Vector3(0.010 + j * 0.0027, 0.047 + j * 0.0008, 0.0213),
			Vector3(0.0017, 0.003 + j * 0.0016, 0.0006), LED)
	for i in 2:
		for j in 3:
			var pos := Vector3((j - 1) * 0.018, -0.012 - i * 0.020, 0.018)
			m.casework(pos, Vector3(0.015, 0.015, 0.007), 0.0025, GOLD if j == 2 else OXIDE)
			m.box(pos + Vector3.BACK * 0.0037, Vector3(0.005, 0.001, 0.00075), KEY if j == 2 else PEWTER)
	m.label(Vector3(0, -0.055, 0.0166), Vector3.RIGHT * 0.021, Vector3.UP * 0.006, BARCODE)
	for side: int in [-1, 1]:
		for end: int in [-1, 1]:
			_stud(m, Vector3(0.026 * side, 0.062 * end, 0.017), Vector3.BACK, 0.00195)
		m.casework(Vector3(0.036 * side, 0.043, 0.0), Vector3(0.006, 0.018, 0.014), 0.002, OXIDE)
	m.column(Vector3(0.022, 0.080, 0), 0.021, 0.005, 0.007, OXIDE, 10)
	m.column(Vector3(0.022, 0.103, 0), 0.031, 0.002, 0.004, GRIP, 10)
	return m


# Compact shapes for the squad, expressed in the same space as the hands.
# These share a silhouette with the view model but omit microscopic detail.
func carried(kind: int) -> Kit:
	var m := Kit.new()
	var x := 0.067
	if kind == Weapons.Kind.KNIFE:
		m.column(Vector3(x, -0.089, -0.197), 0.13, 0.019, 0.018, GRIP, 8)
		m.box(Vector3(x, -0.030, -0.197), Vector3(0.078, 0.011, 0.028), OXIDE)
		m.casework(Vector3(x, 0.054, -0.197), Vector3(0.030, 0.16, 0.006), 0.002, STEEL)
		return m
	m.casework(Vector3(x, -0.085, -0.183), Vector3(0.036, 0.129, 0.043), 0.007, GRIP, Basis(Vector3.RIGHT, -0.21))
	if kind == Weapons.Kind.PISTOL:
		m.casework(Vector3(x, -0.036, -0.253), Vector3(0.040, 0.057, 0.203), 0.005, GRAPHITE)
		m.box(Vector3(x, -0.007, -0.174), Vector3(0.030, 0.010, 0.015), GRIP)
		return m
	m.casework(Vector3(x, -0.039, -0.098), Vector3(0.044, 0.088, 0.164), 0.010, GRIP)
	m.casework(Vector3(x, -0.025, -0.252), Vector3(0.061, 0.076, 0.225), 0.008, GRAPHITE)
	m.casework(Vector3(x, -0.097, -0.302), Vector3(0.041, 0.146, 0.066), 0.006, OXIDE, Basis(Vector3.RIGHT, 0.142))
	_axial(m, -0.036, -0.442, 0.252, 0.032, IRON, 10, x)
	_axial(m, -0.036, -0.619, 0.125, 0.014, OXIDE, 10, x)
	_axial(m, -0.036, -0.671, 0.053, 0.018, GRAPHITE, 10, x)
	_axial(m, -0.036, -0.697, 0.003, 0.011, SEAL, 10, x)
	m.box(Vector3(x, -0.001, -0.393), Vector3(0.024, 0.008, 0.321), OXIDE)
	for i in 12:
		m.box(Vector3(x, 0.005, -0.309 - i * 0.020), Vector3(0.029, 0.005, 0.010), GRAPHITE)
	for s: float in [-1, 1]:
		m.box(Vector3(x + s * 0.031, -0.033, -0.452), Vector3(0.007, 0.021, 0.191), GRAPHITE)
		for i in 6:
			m.box(Vector3(x + s * 0.035, -0.032, -0.361 - i * 0.029), Vector3(0.003, 0.012, 0.020), SEAL)
		m.box(Vector3(x + s * 0.031, 0.058, -0.226), Vector3(0.008, 0.054, 0.033), OXIDE)
		m.box(Vector3(x + s * 0.013, 0.014, -0.518), Vector3(0.005, 0.022, 0.012), GRIP)
	m.box(Vector3(x, 0.085, -0.226), Vector3(0.065, 0.008, 0.034), GRAPHITE)
	m.casework(Vector3(x, 0.026, -0.226), Vector3(0.073, 0.031, 0.048), 0.004, OXIDE)
	return m
