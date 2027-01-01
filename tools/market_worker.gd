extends RefCounted

# An unarmed market worker. Bake both poses with the same tailoring and
# lighting as the operators. Neither mesh participates in hit detection.
const Kit = preload("res://tools/kit_geometry.gd")
const Uniform = preload("res://tools/field_uniform.gd")
const JACKET := Color("d99030", Kit.CANVAS)
const CLOTH := Color("465361", Kit.CANVAS)
const BAND := Color("e4e4c4", Kit.CANVAS)
const SKIN := Color("96694f", Kit.LEATHER)
const BOOT := Color("463630", Kit.LEATHER)
const HAIR := Color("352720", Kit.CANVAS)
const WRAP := Color("293441", Kit.CANVAS)


# A folded strip over the eyes, gathered at the nape. Bake it into the same
# surface as the face so the two poses share the exact fit and head tilt.
static func _blindfold(m: Kit) -> void:
	var first := m.vertices.size()
	m.loft(Vector3.ZERO, [
		Vector4(-0.014, 0.091, 0.119, -0.009), Vector4(-0.011, 0.101, 0.131, -0.011),
		Vector4(-0.004, 0.103, 0.132, -0.011), Vector4(0.001, 0.101, 0.129, -0.010),
		Vector4(0.015, 0.102, 0.132, -0.010), Vector4(0.024, 0.099, 0.128, -0.009),
		Vector4(0.038, 0.101, 0.131, -0.009), Vector4(0.045, 0.098, 0.129, -0.009),
		Vector4(0.048, 0.090, 0.117, -0.009)
	], WRAP, 28, Basis.IDENTITY, 0.0012, 0.91)
	for i in range(first, m.vertices.size()):
		var p := m.vertices[i]
		var back := smoothstep(0.03, 0.12, p.z)
		var bridge := smoothstep(0.09, 0.13, -p.z) * (1.0 - smoothstep(0.0, 0.04, absf(p.x)))
		p.y = lerpf(p.y, 0.022, back * 0.46) + p.x * (0.045 + p.y * 1.6)
		p.y += bridge * (0.012 - 0.18 * p.y)
		m.vertices[i] = p
	var knot := Vector3(0.022, 0.024, 0.12)
	m.oval(knot, Vector3(0.027, 0.02, 0.019), WRAP, Basis(Vector3.BACK, 0.5), 10)
	for sign_x: float in [-1, 1]:
		var tip := knot + Vector3(sign_x * 0.034, -0.069 + sign_x * 0.017, 0.013)
		m.link(knot, tip, 0.012, 0.016, WRAP, 8, 0.0015, 0.28)


static func pose(carried: bool) -> Kit:
	var m := Kit.new()
	var pose_data := HostageZones.Pose.new(carried)
	var hip := pose_data.hip
	var lean := pose_data.lean
	var head := pose_data.head
	var tilt := lean * Basis(Vector3.UP, 0.75 if carried else 0.26) * Basis(Vector3.RIGHT, -0.17)
	var face := Uniform.new(Tuning.T, 1)
	face._face(m)
	m.loft(Vector3.ZERO, [
		Vector4(-0.117, 0.048, 0.055, -0.046), Vector4(-0.102, 0.065, 0.074, -0.037),
		Vector4(-0.066, 0.077, 0.093, -0.022), Vector4(-0.028, 0.080, 0.099, -0.014),
		Vector4(0.032, 0.084, 0.098, -0.008), Vector4(0.082, 0.075, 0.089, -0.009)
	], SKIN, 18)
	m.oval(Vector3(0, -0.019, -0.121), Vector3(0.014, 0.021, 0.019), SKIN, Basis.IDENTITY, 10)
	m.oval(Vector3(0, -0.066, -0.115), Vector3(0.031, 0.004, 0.004), Color("58352c"))
	m.loft(Vector3.ZERO, [
		Vector4(-0.119, 0.045, 0.057, -0.047), Vector4(-0.107, 0.067, 0.082, -0.034),
		Vector4(-0.081, 0.073, 0.085, -0.028)
	], HAIR, 16, Basis.IDENTITY, 0.0018)
	m.oval(Vector3(0, 0.032, 0.024), Vector3(0.091, 0.109, 0.092), HAIR)
	m.loft(Vector3.ZERO, [
		Vector4(0.058, 0.092, 0.112, -0.01), Vector4(0.069, 0.094, 0.113, -0.01),
		Vector4(0.11, 0.082, 0.105, 0), Vector4(0.138, 0.063, 0.076, 0.008),
		Vector4(0.15, 0.015, 0.035, 0.008)
	], HAIR, 18, Basis.IDENTITY, 0.003)
	for s in [-1, 1]:
		m.oval(Vector3(s * 0.086, -0.018, -0.012), Vector3(0.014, 0.033, 0.021), SKIN)
		m.link(Vector3(s * 0.08, 0.069, -0.046), Vector3(s * 0.077, -0.025, -0.063),
			0.021, 0.009, HAIR)
	_blindfold(m)
	for i in m.vertices.size():
		m.vertices[i] = head + tilt * m.vertices[i]
		m.normals[i] = tilt * m.normals[i]
	m.link(hip + lean * Vector3.UP * 0.54, head + tilt * Vector3.DOWN * 0.066, 0.078, 0.066, SKIN)
	m.oval(hip, Vector3(0.187, 0.117, 0.153), CLOTH, lean)
	m.loft(hip, [
		Vector4(0.0, 0.176, 0.143, 0.0), Vector4(0.044, 0.194, 0.141, 0.0),
		Vector4(0.092, 0.185, 0.127, 0.0), Vector4(0.119, 0.192, 0.125, 0.0),
		Vector4(0.205, 0.17, 0.127, 0.0), Vector4(0.34, 0.192, 0.131, 0.0),
		Vector4(0.465, 0.2, 0.126, 0.0), Vector4(0.532, 0.205, 0.105, 0.0),
		Vector4(0.579, 0.161, 0.091, 0.0), Vector4(0.593, 0.091, 0.086, 0.0)
	], JACKET, 18, lean, 0.005, 0.89)
	m.loft(hip, [
		Vector4(0.199, 0.182, 0.137, 0.0), Vector4(0.24, 0.189, 0.142, 0.0)
	], BAND, 18, lean, 0.002, 0.89)
	m.loft(hip, [Vector4(0.562, 0.123, 0.102, 0), Vector4(0.625, 0.098, 0.096, 0)], CLOTH, 16, lean)
	m.link(hip + lean * Vector3(0, 0.04, -0.144), hip + lean * Vector3(0, 0.547, -0.126), 0.009, 0.008, BOOT, 6)
	for s: float in [-1, 1]:
		for z: float in [-1, 1]:
			m.link(hip + lean * Vector3(s * 0.111, 0.224, z * 0.116),
				hip + lean * Vector3(s * 0.121, 0.556, z * 0.092), 0.025, 0.024, BAND, 8, 0.001, 0.46)
		var shoulder := pose_data.shoulder(s)
		var elbow := pose_data.elbow(s)
		var wrist := pose_data.wrist(s)
		m.link(shoulder, elbow, 0.083, 0.063, CLOTH, 12, 0.003)
		m.link(shoulder.lerp(elbow, 0.36), shoulder.lerp(elbow, 0.46), 0.081, 0.079, BAND)
		m.link(elbow, wrist, 0.069, 0.042, CLOTH, 12, 0.004)
		var hand := wrist + Vector3(-s * 0.024, -0.035, -0.028)
		m.oval(hand, Vector3(0.039, 0.043, 0.041), SKIN)
		for j in 4:
			m.link(hand + Vector3((j - 1.5) * 0.016, 0, -0.021),
				hand + Vector3((j - 1.5) * 0.014, -0.046, -0.019), 0.012, 0.009, SKIN, 6)
		m.link(hand + Vector3(-s * 0.029, 0.012, 0), hand + Vector3(-s * 0.031, -0.013, -0.03), 0.016, 0.011, SKIN)
		var knee := pose_data.knee(s)
		var ankle := pose_data.ankle(s)
		m.link(hip + Vector3.RIGHT * s * 0.098, knee, 0.108, 0.093, CLOTH, 14, 0.004)
		m.link(knee, ankle, 0.092, 0.061, CLOTH, 12, 0.005)
		var shoe := ankle + Vector3(0, -0.026, -0.056 if carried else 0.07)
		m.oval(shoe, Vector3(0.082, 0.071, 0.137), BOOT)
		m.casework(shoe - Vector3.UP * 0.056, Vector3(0.151, 0.03, 0.26), 0.012, Color("292722"))
	return m
