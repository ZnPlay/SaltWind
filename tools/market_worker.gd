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


static func pose(carried: bool) -> Kit:
	var m := Kit.new()
	var hip := Vector3(0, 0.86, 0.327) if carried else Vector3(0, 0.32, 0.142)
	var lean := Basis(Vector3.RIGHT, -0.28 if carried else -0.16)
	var head := hip + lean * Vector3(-0.105 if carried else 0.0, 0.746, -0.035)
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
		var shoulder := hip + lean * Vector3(0.17 * s, 0.492, 0)
		var elbow := hip + Vector3(0.225 * s, 0.21, -0.13)
		var wrist := hip + Vector3(0.043 * s, 0.14, -0.329)
		if carried:
			elbow = hip + Vector3(0.266 * s, 0.55, -0.396)
			wrist = hip + Vector3(0.123 * s, 0.423, -0.57)
		m.link(shoulder, elbow, 0.083, 0.063, CLOTH, 12, 0.003)
		m.link(shoulder.lerp(elbow, 0.36), shoulder.lerp(elbow, 0.46), 0.081, 0.079, BAND)
		m.link(elbow, wrist, 0.069, 0.042, CLOTH, 12, 0.004)
		var hand := wrist + Vector3(-s * 0.024, -0.035, -0.028)
		m.oval(hand, Vector3(0.039, 0.043, 0.041), SKIN)
		for j in 4:
			m.link(hand + Vector3((j - 1.5) * 0.016, 0, -0.021),
				hand + Vector3((j - 1.5) * 0.014, -0.046, -0.019), 0.012, 0.009, SKIN, 6)
		m.link(hand + Vector3(-s * 0.029, 0.012, 0), hand + Vector3(-s * 0.031, -0.013, -0.03), 0.016, 0.011, SKIN)
		var knee := Vector3(0.154 * s, 0.103, -0.194)
		var ankle := Vector3(0.135 * s, 0.098, 0.198)
		if carried:
			knee = Vector3(0.289 * s, 0.758, 0.016)
			ankle = Vector3(0.256 * s, 0.562, 0.334)
		m.link(hip + Vector3.RIGHT * s * 0.098, knee, 0.108, 0.093, CLOTH, 14, 0.004)
		m.link(knee, ankle, 0.092, 0.061, CLOTH, 12, 0.005)
		var shoe := ankle + Vector3(0, -0.026, -0.056 if carried else 0.07)
		m.oval(shoe, Vector3(0.082, 0.071, 0.137), BOOT)
		m.casework(shoe - Vector3.UP * 0.056, Vector3(0.151, 0.03, 0.26), 0.012, Color("292722"))
	return m
