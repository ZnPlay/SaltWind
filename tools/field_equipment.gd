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
const HIDE := Color(0.248, 0.224, 0.184, Kit.LEATHER)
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


# A common swell under the three curled fingers, with a narrow waist
# behind the trigger guard. The base of the sidearm leaves room for its mag.
func _backstrap(m: Kit, at: Vector3, pistol: bool) -> void:
	var tilt := Basis(Vector3.RIGHT, -0.26)
	var base := -0.061 if pistol else -0.055
	m.loft(at, [
		Vector4(base, 0.019, 0.022, 0.001),
		Vector4(base + 0.004, 0.021, 0.024, 0.001),
		Vector4(-0.034, 0.019, 0.021, 0.001),
		Vector4(-0.012, 0.020, 0.022, 0.000),
		Vector4(0.011, 0.020, 0.022, 0.000),
		Vector4(0.030, 0.017, 0.020, 0.002),
		Vector4(0.045, 0.017, 0.022, 0.003),
		Vector4(0.054, 0.020, 0.027, 0.006)
	], GRIP, 16, tilt, 0.0, 0.69)
	m.casework(at + tilt.y * (base + 0.001), Vector3(0.042, 0.006, 0.049), 0.002, OXIDE, tilt)


func _trigger(m: Kit, stem: Vector3) -> void:
	m.loft(stem, [
		Vector4(-0.028, 0.003, 0.002, -0.003), Vector4(-0.025, 0.004, 0.002, 0.000),
		Vector4(-0.016, 0.004, 0.002, 0.003), Vector4(-0.008, 0.004, 0.003, 0.003),
		Vector4(0.010, 0.005, 0.004, -0.002)
	], IRON, 8, Basis.IDENTITY, 0.0, 0.6)


# A short bevel catches light along the lower lip of each milled opening.
# Use just the visible skin instead of stacking boxes and hidden back faces.
func _vent(m: Kit, center: Vector3, normal: Vector3, width: float, height: float) -> void:
	var along := Vector3.FORWARD * signf(normal.x)
	var up := normal.cross(along)
	var edge := PackedVector3Array()
	var recess := PackedVector3Array()
	for sign_x: float in [1, -1]:
		var end := center + (width - height) * along * sign_x
		for k in 5:
			var angle := (k - 2) * PI / 4.0
			var dir := (along * cos(angle) + up * sin(angle)) * sign_x
			edge.append(end + dir * height + normal * 0.0011)
			recess.append(end + dir * (height - 0.0012))
	for i in edge.size():
		var j := (i + 1) % edge.size()
		m.quad(edge[i], edge[j], recess[j], recess[i], GRAPHITE if i in [3, 4, 5, 6] else COAT)
	for i in range(1, recess.size() - 1):
		m.triangle(recess[0], recess[i], recess[i + 1], SEAL)


# The rail is one continuous bed with a narrow, relieved profile. Extrude
# each visible tooth across it instead of stacking fully bevelled boxes.
func _rail(m: Kit, sniper: bool, end: float) -> void:
	var length := 0.084 - end
	m.casework(Vector3(0, -0.0375, end + length * 0.5),
		Vector3(0.017, 0.0075, length), 0.001, OXIDE)
	var section := PackedVector2Array([
		Vector2(-8,-35), Vector2(8,-35), Vector2(10.7,-33.1), Vector2(10.7,-32.1),
		Vector2(9.1,-30.5), Vector2(-9.1,-30.5), Vector2(-10.7,-32.1), Vector2(-10.7,-33.1)
	])
	var finishes := [GRIP, GRAPHITE, OXIDE, COAT, IRON, COAT, OXIDE, GRAPHITE]
	var depth := Vector3.FORWARD * 0.0056
	for j in floori(length / 0.0104):
		var z := 0.082 - j * 0.0104
		if not sniper and (absf(z) < 0.037 or z < -0.267):
			continue
		var points := PackedVector3Array()
		for v in section:
			points.append(Vector3(v.x * 0.001, v.y * 0.001, z))
		for i in points.size():
			var a := points[i]
			var b := points[(i + 1) % points.size()]
			m.quad(a, a + depth, b + depth, b, finishes[i])
		for i in range(1, points.size() - 1):
			m.triangle(points[0], points[i], points[i+1], GRAPHITE)
			m.triangle(points[0]+depth, points[i+1]+depth, points[i]+depth, OXIDE)
		if j % 6 == 2:
			m.face(Vector3(0, -0.03042, z - 0.0028), Vector3.RIGHT * 0.0038,
				Vector3.FORWARD * 0.00032, PEWTER)


# A low protected post remains below the optical axis in the raised pose.
func _front_sight(m: Kit) -> void:
	var at := Vector3(0, 0, -0.285)
	m.casework(at + Vector3.DOWN * 0.032, Vector3(0.030, 0.010, 0.029), 0.003, OXIDE)
	m.casework(at + Vector3.DOWN * 0.026, Vector3(0.024, 0.008, 0.018), 0.002, IRON)
	for side: float in [-1, 1]:
		var offset := side * 0.010
		m.loft(at, [
			Vector4(-0.027, 0.0085, 0.0036, offset * 0.88),
			Vector4(-0.021, 0.0060, 0.0023, offset),
			Vector4(-0.017, 0.0053, 0.0016, offset * 1.04),
			Vector4(-0.012, 0.0040, 0.0011, offset * 1.23),
			Vector4(-0.011, 0.0037, 0.0009, offset * 1.25)
		], GRAPHITE, 8, Basis(Vector3.UP, PI * 0.5), 0.0, 0.46)
		_stud(m, at + Vector3(0.014 * side, -0.029, 0.003), Vector3.RIGHT * side, 0.0038)
	m.column(at + Vector3.DOWN * 0.0208, 0.0038, 0.0052, 0.0045, COAT, 12)
	m.column(at + Vector3.DOWN * 0.0144, 0.010, 0.0016, 0.0011, SEAL, 8)
	m.face(at + Vector3(0, -0.0113, 0.00135), Vector3.RIGHT * 0.00067, Vector3.UP * 0.0012, GOLD)


func long_arm(sniper: bool) -> Kit:
	var m := Kit.new()
	var coat := DESERT if sniper else IRON
	var tint := PEWTER if sniper else GRAPHITE
	# Cheek rest, wrist, trigger guard and the raised spine of the upper.
	_axial(m, -0.067, 0.143, 0.121, 0.0145, OXIDE)
	var stock := Basis(Vector3.RIGHT, PI * 0.5)
	m.loft(Vector3(0, -0.084, 0), [
		Vector4(0.111, 0.014, 0.014, -0.005), Vector4(0.123, 0.018, 0.018, -0.004),
		Vector4(0.169, 0.018, 0.023, -0.004), Vector4(0.182, 0.019, 0.025, 0.001),
		Vector4(0.196, 0.022, 0.033, 0.007), Vector4(0.204, 0.024, 0.037, 0.012)
	], GRAPHITE, 12, stock, 0, 0.62)
	m.loft(Vector3(0, -0.069, 0), [
		Vector4(0.116, 0.018, 0.011, 0), Vector4(0.134, 0.026, 0.016, 0),
		Vector4(0.201, 0.026, 0.016, 0), Vector4(0.207, 0.022, 0.014, 0)
	], coat, 12, stock, 0, 0.67)
	m.casework(Vector3(0, -0.097, 0.211), Vector3(0.050, 0.081, 0.014), 0.006, GRIP)
	for s: float in [-1, 1]:
		m.face(Vector3(s * 0.0242, -0.102, 0.191), Vector3.FORWARD * s * 0.008, Vector3.UP * 0.004, SEAL)
	_backstrap(m, FieldHand.LONG_GRIP, false)
	# Cut back the lower receiver for the web of the firing hand. The
	# trigger sits inside a closed guard with space for the gloved index.
	m.casework(Vector3(0, -0.136, 0.002), Vector3(0.014, 0.006, 0.063), 0.002, OXIDE)
	m.casework(Vector3(0, -0.121, -0.024), Vector3(0.014, 0.034, 0.007), 0.002, OXIDE,
		Basis(Vector3.RIGHT, 0.12))
	_trigger(m, Vector3(0, -0.102, 0.010))
	m.casework(Vector3(0, -0.085, -0.039), Vector3(0.051, 0.041, 0.112), 0.006, tint)
	m.loft(Vector3(0, -0.084, 0), [
		Vector4(0.012, 0.022, 0.021, 0.0), Vector4(0.025, 0.017, 0.021, 0.0),
		Vector4(0.044, 0.015, 0.019, 0.0), Vector4(0.057, 0.014, 0.012, -0.007),
		Vector4(0.065, 0.012, 0.008, -0.012)
	], tint, 12, stock, 0.0, 0.49)
	m.casework(Vector3(0, -0.104, -0.058), Vector3(0.049, 0.035, 0.082), 0.004, coat, Basis(Vector3.RIGHT, 0.095))
	m.casework(Vector3(0, -0.119, -0.058), Vector3(0.053, 0.008, 0.085), 0.002, OXIDE)
	m.casework(Vector3(0, -0.062, -0.014), Vector3(0.049, 0.040, 0.207), 0.007, coat)
	_axial(m, -0.058, -0.018, 0.226, 0.018, GRAPHITE)
	m.casework(Vector3(0, -0.044, -0.010), Vector3(0.033, 0.011, 0.209), 0.003, GRIP)
	m.casework(Vector3(0, -0.060, 0.089), Vector3(0.047, 0.036, 0.023), 0.005, OXIDE)
	for s: float in [-1, 1]:
		var x := Vector3.RIGHT * s
		m.casework(Vector3(s * 0.024, -0.065, -0.045), Vector3(0.008, 0.025, 0.106), 0.003, tint)
		m.casework(Vector3(s * 0.028, -0.061, -0.035), Vector3(0.003, 0.017, 0.073), 0.001, SEAL)
		m.casework(Vector3(s * 0.024, -0.062, 0.049), Vector3(0.005, 0.022, 0.061), 0.002, coat)
		m.label(Vector3(s * 0.0266, -0.062, 0.050), Vector3.FORWARD * s * 0.022, Vector3.UP * 0.006, TAG)
		m.label(Vector3(s * 0.0251, -0.100, -0.057), Vector3.FORWARD * s * 0.026, Vector3.UP * 0.006, BARCODE)
		for z: float in [-0.087, -0.011]:
			_stud(m, Vector3(s * 0.025, -0.081, z), x, 0.0038)
		m.casework(Vector3(s * 0.027, -0.091, -0.004), Vector3(0.005, 0.007, 0.022), 0.002, GRIP, Basis(Vector3.RIGHT, 0.32))
		_stud(m, Vector3(s * 0.027, -0.088, 0.005), x, 0.005)
		m.box(Vector3(s * 0.0256, -0.086, -0.016), Vector3(0.001, 0.002, 0.002), GOLD)
		for j in 4:
			m.casework(Vector3(0.023 * s, -0.059, -0.003 + j * 0.0056), Vector3(0.006, 0.020, 0.003), 0.001, GRAPHITE, Basis(Vector3.RIGHT, -0.30))
	# Recessed vents, facets and interrupted rail silhouettes.
	var guard := 0.237 if sniper else 0.201
	var fore := -0.109 - guard * 0.5
	_axial(m, -0.068, fore, guard, 0.032, coat, 12)
	_axial(m, -0.068, -0.111, 0.022, 0.033, OXIDE, 16)
	_axial(m, -0.068, -0.118, 0.008, 0.034, STEEL if sniper else GRAPHITE, 16)
	for s: float in [-1, 1]:
		var flank := Vector3.RIGHT * s
		var upper := (flank + Vector3.UP).normalized()
		m.casework(Vector3(s * 0.027, -0.069, fore), Vector3(0.010, 0.034, guard - 0.016), 0.004, tint)
		# Leave a solid bearing surface below the slots. The longer, sand
		# coloured fore-end has a closed rear section under the scope.
		var slots := 5 if sniper else 4
		for j in slots:
			var z := -0.151 - j * (guard - 0.080) / (slots - 1)
			_vent(m, Vector3(s * 0.0322, -0.062, z), flank, 0.0166, 0.0048)
			if not sniper or j > 1:
				_vent(m, Vector3(0, -0.068, z - 0.004) + upper * 0.0312, upper, 0.0112, 0.0035)
		for z: float in [-0.130, fore, -0.094 - guard]:
			_stud(m, Vector3(0.0321 * s, -0.079, z), Vector3.RIGHT * s, 0.0027)
		m.face(Vector3(0.03216 * s, -0.072, fore), Vector3.FORWARD * s * (guard * 0.5 - 0.020),
			Vector3.UP * 0.00056, GRAPHITE)
	_rail(m, sniper, -0.103 - guard)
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
		_front_sight(m)
	return m


func casing() -> Kit:
	var m := Kit.new()
	# Single low-poly surface. A spent case has an open neck and a recessed rim.
	m.loft(Vector3.ZERO, [
		Vector4(-0.026, 0.0061, 0.0061, 0), Vector4(-0.024, 0.0061, 0.0061, 0),
		Vector4(-0.0237, 0.0050, 0.0050, 0), Vector4(-0.022, 0.0050, 0.0050, 0),
		Vector4(-0.021, 0.0061, 0.0061, 0), Vector4(0.014, 0.0059, 0.0059, 0),
		Vector4(0.018, 0.0043, 0.0043, 0), Vector4(0.026, 0.0043, 0.0043, 0)
	], Color("daa052", Kit.ENAMEL), 10)
	m.column(Vector3(0, 0.026, 0), 0.0003, 0.0038, 0.0038, OXIDE, 10)
	m.column(Vector3(0, -0.026, 0), 0.0003, 0.0024, 0.0024, BRASS, 10)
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
		m.oval(Vector3(0.066, -0.085, 0.064), Vector3(0.013, 0.014, 0.015), GRIP)
	else:
		m.casework(Vector3(0, -0.052, 0.085), Vector3(0.067, 0.016, 0.020), 0.003, OXIDE)
		for side: float in [-1, 1]:
			var lug := Vector3(-0.0465, -0.052, 0.084) if side < 0 else Vector3(0.035, -0.052, 0.084)
			var span := 0.031 if side < 0 else 0.014
			m.casework(lug, Vector3(span, 0.023, 0.024), 0.003, GRAPHITE)
			for i in 4:
				m.box(lug + Vector3(0, (i - 1.5) * 0.0038, 0.012), Vector3(span - 0.006, 0.0013, 0.0012), STEEL)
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
	if pistol:
		# Only the rubber floorplate projects from the grip at insertion.
		var foot := at - b.y * 0.100
		m.casework(foot, Vector3(0.037, 0.020, 0.048), 0.003, GRIP, b)
		m.casework(foot - b.y * 0.006, Vector3(0.038, 0.004, 0.049), 0.001, IRON, b)
	else:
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
		[0.1293, 0.001, 0.0267, Color(0.150, 0.228, 0.239, Kit.GLASS)]]:
		_axial(m, 0, ring[0], ring[1], ring[2], ring[3], 36)
	for i in 52:
		var b := Basis(Vector3.BACK, i * TAU / 52)
		m.box(b * Vector3(0, 0.031, 0.079), Vector3(0.002, 0.002, 0.012), STEEL if i % 13 == 0 else GRAPHITE, b)
		m.box(b * Vector3(0, 0.032, 0.114), Vector3(0.002, 0.002, 0.011), IRON, b)
		if i % 2 == 0:
			m.box(b * Vector3(0, 0.0307, 0.095), Vector3(0.0008, 0.001, 0.003 if i % 4 else 0.008), PEWTER, b)
	# Shallow convex glass. The coating picks up the light as the rifle
	# turns, without a painted glare spot or a second scene render.
	m.loft(Vector3.ZERO, [
		Vector4(0.1294, 0.0262, 0.0262, 0), Vector4(0.1311, 0.021, 0.021, 0),
		Vector4(0.1327, 0.014, 0.014, 0), Vector4(0.1337, 0.007, 0.007, 0),
		Vector4(0.134, 0.001, 0.001, 0)
	], Color(0.028, 0.072, 0.094, Kit.GLASS), 32, Basis(Vector3.RIGHT, PI * 0.5))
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
	var hand := FieldHand.SIDEARM_GRIP
	_backstrap(m, hand, true)
	m.casework(Vector3(0, -0.103, -0.010), Vector3(0.014, 0.006, 0.064), 0.002, OXIDE)
	m.casework(Vector3(0, -0.082, -0.039), Vector3(0.014, 0.044, 0.008), 0.003, OXIDE)
	_trigger(m, Vector3(0, -0.068, 0.005))
	for s: float in [-1, 1]:
		var x := Vector3.RIGHT * s
		m.casework(x * 0.0175 + hand - tilt.y * 0.010, Vector3(0.005, 0.072, 0.032), 0.002, OXIDE, tilt)
		for j in 10:
			m.box(hand + x * 0.020 + tilt.y * (j - 6) * 0.0065, Vector3(0.001, 0.002, 0.026), GRAPHITE, tilt)
		_stud(m, hand + x * 0.018 + tilt.y * 0.034, x, 0.004)
		m.casework(Vector3(0.020 * s, -0.048, 0.019), Vector3(0.007, 0.008, 0.027), 0.002, STEEL)
	return m


func _slide(m: Kit) -> void:
	m.casework(Vector3(0, -0.027, -0.034), Vector3(0.039, 0.036, 0.202), 0.005, IRON)
	# Radiused rear plate, anti-glare ribs and a recessed striker indicator.
	m.casework(Vector3(0, -0.027, 0.067), Vector3(0.026, 0.030, 0.003), 0.0013, SEAL)
	m.loft(Vector3(0, 0, 0.0675), [
		Vector4(-0.042, 0.010, 0.002, 0), Vector4(-0.038, 0.012, 0.0025, 0),
		Vector4(-0.022, 0.011, 0.0025, 0), Vector4(-0.016, 0.009, 0.002, 0),
		Vector4(-0.014, 0.006, 0.002, 0)
	], GRAPHITE, 12, Basis.IDENTITY, 0, 0.48)
	for i in 4:
		m.box(Vector3(0, -0.038 + 0.0024 * i, 0.070), Vector3(0.016, 0.0011, 0.001), GRIP)
	_axial(m, -0.022, 0.070, 0.0018, 0.004, SEAL, 16)
	_axial(m, -0.022, 0.071, 0.0014, 0.0024, STEEL, 12)
	_axial(m, -0.022, 0.0718, 0.0006, 0.0013, GOLD, 10)
	m.casework(Vector3(0, -0.010, -0.034), Vector3(0.029, 0.005, 0.054), 0.0018, OXIDE)
	m.casework(Vector3(0, -0.009, -0.036), Vector3(0.025, 0.004, 0.046), 0.0015, STEEL)
	for i in 7:
		m.face(Vector3((i - 3) * 0.0035, -0.0088, -0.095), Vector3.RIGHT * 0.0005, Vector3.FORWARD * 0.029, OXIDE)
	for s: float in [-1, 1]:
		for j in 15:
			var z := (0.058 - j * 0.005) if j < 8 else (-0.084 - (j - 8) * 0.005)
			m.box(Vector3(0.020 * s, -0.027, z), Vector3(0.0022, 0.026, 0.0026), OXIDE, Basis(Vector3.RIGHT, 0.21))
		m.label(Vector3(0.0197 * s, -0.027, -0.030), Vector3.FORWARD * s * 0.030, Vector3.UP * 0.009, TAG)
		m.casework(Vector3(s * 0.011, -0.005, 0.051), Vector3(0.013, 0.011, 0.019), 0.002, OXIDE)
		_axial(m, -0.0045, 0.0606, 0.001, 0.0035, SEAL, 12, s * 0.010)
		_axial(m, -0.0045, 0.061, 0.002, 0.0024, LED, 12, s * 0.010)
	m.casework(Vector3(0, -0.005, -0.125), Vector3(0.005, 0.009, 0.012), 0.001, OXIDE)
	_axial(m, -0.003, -0.118, 0.002, 0.0017, GOLD, 12)


func blade() -> Kit:
	var m := Kit.new()
	var x := 0.008
	var z := 0.029
	# Tapered wrap, recessed pommel and flared guard. The fingers cover
	# the centre shank, so only the two end bands need separate geometry.
	var handle := Vector3(x, 0, z)
	m.loft(handle, [
		Vector4(-0.189, 0.019, 0.020, 0), Vector4(-0.185, 0.023, 0.023, 0),
		Vector4(-0.176, 0.022, 0.022, 0), Vector4(-0.166, 0.021, 0.022, 0),
		Vector4(-0.140, 0.022, 0.023, 0), Vector4(-0.118, 0.022, 0.023, 0),
		Vector4(-0.096, 0.021, 0.021, 0), Vector4(-0.087, 0.022, 0.023, 0),
		Vector4(-0.076, 0.021, 0.022, 0)
	], GRIP, 16, Basis.IDENTITY, 0.0, 0.79)
	for y: float in [-0.177, -0.087]:
		m.column(handle + Vector3.UP * y, 0.005, 0.023, 0.023, OXIDE, 16)
		m.column(handle + Vector3.UP * (y - 0.002), 0.001, 0.0234, 0.0234, HIDE, 16)
	m.column(handle + Vector3.DOWN * 0.190, 0.011, 0.020, 0.023, OXIDE, 16)
	m.column(handle + Vector3.DOWN * 0.196, 0.003, 0.015, 0.016, IRON, 16)
	m.casework(Vector3(x - 0.003, -0.074, z), Vector3(0.077, 0.011, 0.035), 0.004, GRAPHITE)
	m.casework(Vector3(x, -0.063, z), Vector3(0.047, 0.014, 0.021), 0.003, IRON)
	m.casework(Vector3(x, -0.059, z), Vector3(0.046, 0.003, 0.019), 0.001, DESERT)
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
			# Taper the hood toward the crown and pitch it forward, leaving
			# the optical centre and the sight plane at the original origin.
			var h := y + radius * sin(angle)
			var taper := 1.0 - 0.132 * smoothstep(-0.014, 0.025, h)
			points.append(Vector3((x + radius * cos(angle)) * taper, h, z - 0.18 * h))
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
	var tone := Color(Color("394852") if side == Tuning.CT else Color("756953"), Kit.CANVAS)
	var b := Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN)
	var sides: int = [12, 18, 24][quality]
	# Supple palm heel, stitched tab and a gathered combat sleeve.
	m.loft(Vector3.ZERO, [
		Vector4(-0.012, 0.011, 0.011, 0), Vector4(-0.007, 0.018, 0.016, 0),
		Vector4(-0.003, 0.024, 0.020, 0), Vector4(0.005, 0.032, 0.029, 0),
		Vector4(0.020, 0.033, 0.029, 0), Vector4(0.049, 0.038, 0.035, 0)
	], PALM, sides, b, 0.0006)
	m.loft(Vector3.ZERO, [
		Vector4(-0.001, 0.034, 0.030, 0), Vector4(0.002, 0.037, 0.033, 0),
		Vector4(0.006, 0.037, 0.034, 0), Vector4(0.014, 0.036, 0.033, 0),
		Vector4(0.026, 0.038, 0.034, 0), Vector4(0.030, 0.037, 0.033, 0)
	], GRIP, sides, b, 0.0004)
	var cloth: Array[Vector4] = [
		Vector4(0.028, 0.036, 0.034, 0), Vector4(0.032, 0.041, 0.038, 0),
		Vector4(0.036, 0.044, 0.040, 0), Vector4(0.043, 0.043, 0.039, 0),
		Vector4(0.052, 0.042, 0.038, 0), Vector4(0.056, 0.044, 0.039, -0.001),
		Vector4(0.061, 0.042, 0.038, 0), Vector4(0.073, 0.052, 0.048, -0.002),
		Vector4(0.079, 0.050, 0.046, 0), Vector4(0.092, 0.056, 0.052, 0.001),
		Vector4(0.101, 0.053, 0.051, 0), Vector4(0.117, 0.060, 0.057, -0.002),
		Vector4(0.136, 0.058, 0.059, 0), Vector4(0.153, 0.063, 0.064, 0.001),
		Vector4(0.163, 0.060, 0.061, 0), Vector4(0.187, 0.068, 0.068, 0.002),
		Vector4(0.218, 0.065, 0.066, 0), Vector4(0.255, 0.075, 0.072, 0.002),
		Vector4(0.288, 0.069, 0.071, 0), Vector4(0.351, 0.081, 0.079, 0),
		Vector4(0.460, 0.085, 0.085, 0)
	]
	m.loft(Vector3.ZERO, cloth, tone, sides, b, 0.0032)
	# The flexible closure overlaps the band, with a small inset pull.
	m.casework(Vector3(0, 0.032, 0.017), Vector3(0.040, 0.007, 0.022), 0.003, PALM)
	m.casework(Vector3(0, 0.035, 0.017), Vector3(0.033, 0.003, 0.016), 0.001, GRIP)
	for j in 4:
		m.box(Vector3((j-1.5) * 0.005, 0.0365, 0.017), Vector3(0.0014, 0.001, 0.011),
			PALM, Basis(Vector3.UP, -0.32))
	if quality > 0:
		# Stitch loops have their own radius so the seam follows the strap.
		var count := 20 if quality == 1 else 36
		for i in count:
			var angle := (i + 0.5) * TAU / count
			var at := Vector3(-0.037 * sin(angle), 0.034 * cos(angle), 0.005)
			m.box(at, Vector3(0.0031, 0.001, 0.00086), Color("6e6454", Kit.LEATHER),
				Basis(Vector3.BACK, angle))
	if quality == 2:
		for j in 10:
			m.box(Vector3((j - 4.5) * 0.0035, 0.0353, 0.026), Vector3(0.0025, 0.00085, 0.0008), KEY)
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
	var grip := OperatorRig.GRIP
	var x := grip.x
	var muzzle: Vector3 = OperatorRig.MUZZLE[kind]
	if kind == Weapons.Kind.KNIFE:
		m.column(grip, 0.126, 0.020, 0.018, GRIP, 10)
		m.casework(grip + Vector3.UP * 0.058, Vector3(0.072, 0.010, 0.027), 0.003, OXIDE)
		for s: float in [-1, 1]:
			var tip := muzzle + Vector3.RIGHT * 0.016
			var ridge := grip + Vector3(0.002, 0.200, s * 0.003)
			var edge := grip + Vector3(-0.018 * s, 0.062, 0)
			var back := grip + Vector3(0.018 * s, 0.062, 0)
			var middle := grip + Vector3(0, 0.062, s * 0.004)
			var front := edge + Vector3.UP * (0.114 if s > 0 else 0.141)
			var spine := back + Vector3.UP * (0.141 if s > 0 else 0.114)
			m.quad(edge, middle, ridge, front, STEEL)
			m.quad(middle, back, spine, ridge, IRON)
			m.triangle(front, ridge, tip, STEEL)
			m.triangle(ridge, spine, tip, IRON)
		return m
	m.casework(grip, Vector3(0.038, 0.120, 0.043), 0.007, GRIP, Basis(Vector3.RIGHT, -0.26))
	if kind == Weapons.Kind.PISTOL:
		m.casework(grip + Vector3(0, 0.053, -0.057), Vector3(0.036, 0.034, 0.187), 0.005, GRIP)
		m.casework(Vector3(x, 0.077, -0.389), Vector3(0.039, 0.036, 0.203), 0.005, GRAPHITE)
		m.box(OperatorRig.REAR_SIGHT, Vector3(0.030, 0.014, 0.015), OXIDE)
		m.box(grip + Vector3(0, 0.029, -0.040), Vector3(0.014, 0.009, 0.054), OXIDE)
		_axial(m, muzzle.y, muzzle.z + 0.008, 0.016, 0.011, OXIDE, 10, x)
		_carried_magazine(m, kind)
		return m

	var sniper := kind == Weapons.Kind.SNIPER
	var coat := DESERT if sniper else GRAPHITE
	# The comb runs back to the shoulder. The grip and the sling end
	# overlap it, so there is no daylight between stock and receiver.
	m.link(Vector3(x, 0.052, -0.262), Vector3(x + 0.019, 0.042, -0.111), 0.021, 0.030, GRIP, 10)
	m.casework(Vector3(x + 0.016, 0.044, -0.167), Vector3(0.056, 0.060, 0.131), 0.011, coat)
	m.casework(Vector3(x + 0.022, 0.010, -0.115), Vector3(0.056, 0.124, 0.037), 0.012, GRIP)
	m.casework(Vector3(x, 0.051, -0.377), Vector3(0.056, 0.068, 0.207), 0.009, coat)
	m.casework(Vector3(x, 0.016, -0.422), Vector3(0.055, 0.059, 0.093), 0.008, GRAPHITE)
	m.box(grip + Vector3(0, 0.008, -0.042), Vector3(0.016, 0.009, 0.068), GRIP)
	var end := -0.746 if sniper else -0.687
	var mid := (end - 0.463) * 0.5
	var length := -end - 0.463
	_axial(m, muzzle.y, mid, length, 0.032, coat, 12, x)
	_axial(m, muzzle.y, (end + muzzle.z) * 0.5, end - muzzle.z, 0.013, OXIDE, 10, x)
	_axial(m, muzzle.y, muzzle.z + 0.027, 0.054, 0.018, GRAPHITE, 10, x)
	_axial(m, muzzle.y, muzzle.z, 0.002, 0.011, SEAL, 10, x)
	m.box(Vector3(x, 0.080, mid), Vector3(0.024, 0.010, length), OXIDE)
	for i in 10:
		m.box(Vector3(x, 0.086, -0.470 - i * 0.021), Vector3(0.029, 0.005, 0.011), GRAPHITE)
	for s: float in [-1, 1]:
		m.box(Vector3(x + s * 0.030, 0.045, mid), Vector3(0.005, 0.026, length - 0.020), GRAPHITE)
		for i in 6:
			m.face(Vector3(x + s * 0.0328, 0.045, -0.493 - i * 0.031),
				Vector3.FORWARD * s * 0.010, Vector3.UP * 0.006, SEAL)
		m.box(Vector3(x + s * 0.028, 0.052, -0.385), Vector3(0.003, 0.016, 0.085), SEAL)
	var optic := OperatorRig.OPTIC
	if sniper:
		optic.z -= 0.096
		_axial(m, optic.y, optic.z, 0.272, 0.021, OXIDE, 16, x)
		for s: float in [-1, 1]:
			var at := optic + Vector3.BACK * s * 0.065
			m.box(at + Vector3.DOWN * 0.026, Vector3(0.032, 0.052, 0.021), GRIP)
			_axial(m, optic.y, at.z, 0.019, 0.026, GRAPHITE, 12, x)
			_axial(m, optic.y, optic.z + s * 0.137, 0.060, 0.032, GRAPHITE, 16, x)
			_axial(m, optic.y, optic.z + s * 0.167, 0.002, 0.026, SEAL, 16, x)
		m.column(optic + Vector3.UP * 0.025, 0.027, 0.016, 0.016, GRIP, 12)
		# The handle occupies a separate UV2 channel of the same surface.
		m.bolt_start = m.vertices.size()
		var knob := OperatorRig.BOLT_KNOB
		m.link(OperatorRig.BOLT_PIVOT, knob, 0.008, 0.005, PEWTER, 8)
		m.link(knob + Vector3.LEFT * 0.011, knob + Vector3.RIGHT * 0.011, 0.013, 0.015, OXIDE, 10)
	else:
		for s: float in [-1, 1]:
			m.box(optic + Vector3.RIGHT * s * 0.030, Vector3(0.008, 0.055, 0.033), OXIDE,
				Basis(Vector3.BACK, 0.082 * s))
			m.box(Vector3(x + s * 0.011, 0.094, -0.652), Vector3(0.004, 0.020, 0.010), GRIP)
		m.casework(optic + Vector3.UP * 0.026, Vector3(0.061, 0.009, 0.036), 0.003, GRAPHITE)
		m.casework(optic + Vector3.DOWN * 0.031, Vector3(0.072, 0.025, 0.045), 0.004, OXIDE)
	_carried_magazine(m, kind)
	return m


# Keep the magazine vertices together at the end of the same LOD mesh.
func _carried_magazine(m: Kit, kind: int) -> void:
	m.magazine_start = m.vertices.size()
	var pistol := kind == Weapons.Kind.PISTOL
	var foot: Vector3 = OperatorRig.FLOORPLATE[kind]
	var axis := Basis(Vector3.RIGHT, -0.26 if pistol else 0.125)
	var length: float = [0.147, 0.088, 0.103][kind]
	var width := 0.023 if pistol else 0.037
	var depth := 0.032 if pistol else 0.063
	m.casework(foot + axis.y * length * 0.5, Vector3(width, length, depth), 0.003, OXIDE, axis)
	m.box(foot, Vector3(0.037 if pistol else 0.041, 0.011, depth + 0.006), GRAPHITE, axis)
