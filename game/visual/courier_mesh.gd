extends RefCounted

# All nine actors share two sets of immutable meshes. Each part has a local
# joint origin. Facing is -Z. The trim and the eyes remain opaque in shadow.
const INK := Color("132331")
const LEATHER := Color("4e3331")
const HONEY := Color("c07739")
const GOLD := Color("ffca6b")
const BONE := Color("fff1c9")
const WHITE := Color(1, 1, 0.96, 0.32)
static var suits: Array[Dictionary] = [{}, {}]
var coast: bool
var dye: Color
var dark: Color
var border: Color
var enamel: Color
var spark: Color


func outfit(team: int) -> Dictionary:
	if not suits[team].is_empty():
		return suits[team]
	coast = team == Tuning.CT
	dye = Color("117ae3") if coast else Color("e54021")
	dark = Color("143d70") if coast else Color("862734")
	border = Color("6aebff") if coast else Color("ffb42d")
	enamel = Color("1b9bca") if coast else Color("ff7451")
	spark = Color(border, 0.24)
	var parts := {
		"torso": _coat(), "head": _head(), "sleeve": _sleeve(), "hand": _gauntlet(),
		"thigh": _leg(), "shin": _shin(), "foot": _foot(), "scarf": _streamer(),
		"protection": _ring(), "motes": _fragments()
	}
	var silk := ShaderMaterial.new()
	silk.shader = preload("res://game/visual/brocade.gdshader")
	for id: String in parts:
		var piece: MeshBatch = parts[id]
		suits[team][id] = piece.mesh(silk)
	return suits[team]


func _band(m: MeshBatch, y: float, height: float, low: float, high: float,
		ratio: float, tint: Color, z := 0.0, tilt := 0.0) -> void:
	var shape := Basis(Vector3.BACK, tilt) * Basis.from_scale(Vector3(1, 1, ratio))
	m.column(Vector3(0, y, z), height, low, high, tint, 12, shape)


func _coat() -> MeshBatch:
	var m := MeshBatch.new()
	_band(m, -0.026, 0.215, 0.263, 0.194, 0.79, dye)
	_band(m, -0.127, 0.041, 0.27, 0.261, 0.79, dark)
	_band(m, -0.108, 0.012, 0.268, 0.268, 0.79, GOLD)
	_band(m, 0.233, 0.392, 0.194, 0.256, 0.77, dark)
	_band(m, 0.076, 0.081, 0.226, 0.228, 0.811, LEATHER)
	_band(m, 0.037, 0.019, 0.227, 0.227, 0.82, HONEY)
	m.box(Vector3(0, 0.078, -0.186), Vector3(0.099, 0.069, 0.021), GOLD)
	m.box(Vector3(0, 0.078, -0.20), Vector3(0.061, 0.042, 0.016), INK)
	for side: float in [-1, 1]:
		var slant := Basis(Vector3.UP, -side * 0.59)
		var pouch := slant * Vector3(0, 0.058, -0.179)
		m.box(pouch, Vector3(0.102, 0.135, 0.062), LEATHER, slant)
		m.box(pouch + Vector3.UP * 0.031, Vector3(0.112, 0.062, 0.078), HONEY, slant)
		m.box(pouch - slant.z * 0.044 + Vector3.UP * 0.021, Vector3(0.027, 0.022, 0.012), GOLD, slant)
	_band(m, 0.295, 0.313, 0.224, 0.289, 0.738, dye)
	_band(m, 0.442, 0.11, 0.29, 0.222, 0.78, enamel)
	_band(m, 0.487, 0.109, 0.261, 0.18, 0.91, border)
	_band(m, 0.542, 0.073, 0.212, 0.19, 0.93, BONE if coast else GOLD, -0.01, 0.115)
	_band(m, 0.523, 0.056, 0.218, 0.221, 0.96, border, -0.008, -0.14)
	# Split lapels, a shoulder sling and a large emblem on the back.
	for side: float in [-1.0, 1.0]:
		var slope := Basis(Vector3.FORWARD, side * 0.765)
		var front := Vector3(side * 0.083, 0.374, -0.198)
		m.box(front, Vector3(0.214, 0.049, 0.023), dark, slope)
		m.box(front + Vector3(0, 0.029, -0.009), Vector3(0.19, 0.026, 0.016), BONE, slope)
		var angle := side * (0.64 if coast else -0.64)
		var back := Basis(Vector3.BACK, angle)
		m.box(Vector3(side * 0.088, 0.334, 0.2), Vector3(0.218, 0.086, 0.03), dark, back)
		m.box(Vector3(side * 0.088, 0.337, 0.222), Vector3(0.214, 0.048, 0.022), BONE, back)
		m.box(Vector3(side * 0.068, 0.232, 0.181), Vector3(0.166, 0.031, 0.03), spark, back)
	var badge := Basis(Vector3.BACK, PI / 4)
	m.box(Vector3(0.0, 0.321, -0.221), Vector3(0.09, 0.09, 0.023), GOLD, badge)
	m.box(Vector3(0.0, 0.321, -0.24), Vector3(0.062, 0.062, 0.019), spark, badge)
	return m


func _head() -> MeshBatch:
	var m := MeshBatch.new()
	_band(m, -0.052, 0.203, 0.122, 0.178, 0.99, INK)
	_band(m, 0.069, 0.097, 0.18, 0.133, 1.0, dark)
	_band(m, -0.092, 0.052, 0.165, 0.162, 1.13, dark, -0.01, -0.075)
	_band(m, -0.067, 0.026, 0.166, 0.172, 1.13, enamel, -0.01, 0.136)
	for side: float in [-1, 1]:
		var look := Basis(Vector3.UP, -side * 0.246) * Basis(Vector3.BACK, side * 0.071)
		var eye := Vector3(side * 0.067, 0.006, -0.156)
		m.box(eye, Vector3(0.16, 0.075, 0.042), INK, look)
		m.box(eye - look.z * 0.021, Vector3(0.116, 0.033, 0.016), spark, look)
		m.box(eye - look.z * 0.031, Vector3(0.066, 0.016, 0.008), WHITE, look)
		var facing := Basis(Vector3.BACK, -side * PI / 2)
		m.column(Vector3(0.174 * side, 0, 0.005), 0.044, 0.082, 0.076, HONEY, 10, facing)
		m.column(Vector3(0.198 * side, 0, 0.005), 0.013, 0.061, 0.057, dark, 10, facing)
		m.column(Vector3(0.207 * side, 0, 0.005), 0.015, 0.029, 0.021, border, 8, facing)
	if coast:
		_band(m, 0.109, 0.118, 0.209, 0.171, 1.0, dye)
		_band(m, 0.173, 0.041, 0.176, 0.116, 1.08, enamel)
		_band(m, 0.063, 0.024, 0.212, 0.216, 1.012, BONE)
		m.box(Vector3(0, 0.051, -0.161), Vector3(0.317, 0.035, 0.166), dark,
			Basis(Vector3.RIGHT, -0.058))
		m.box(Vector3(0, 0.194, 0.032), Vector3(0.062, 0.082, 0.29), dark)
		m.box(Vector3(0, 0.222, 0.037), Vector3(0.034, 0.045, 0.312), border)
		for side: float in [-1.0, 1.0]:
			var fold := Basis(Vector3.BACK, side * 0.594)
			m.box(Vector3(side * 0.039, 0.123, -0.198), Vector3(0.114, 0.022, 0.027), WHITE, fold)
	else:
		_band(m, 0.079, 0.119, 0.213, 0.239, 1.011, dye, 0.017)
		_band(m, 0.157, 0.126, 0.235, 0.127, 0.98, enamel, 0.016)
		_band(m, 0.187, 0.073, 0.188, 0.097, 1.006, dye, 0.017, -0.068)
		_band(m, 0.112, 0.064, 0.24, 0.245, 1.008, border, 0.019, -0.171)
		_band(m, 0.096, 0.056, 0.238, 0.24, 1.029, dye, 0.011, 0.186)
		_band(m, 0.064, 0.021, 0.229, 0.23, 1.024, BONE, 0.01, 0.13)
		var twist := Basis(Vector3.BACK, PI * 0.25)
		m.box(Vector3(-0.019, 0.112, -0.235), Vector3(0.086, 0.086, 0.023), GOLD, twist)
		m.box(Vector3(-0.019, 0.112, -0.253), Vector3(0.053, 0.053, 0.021), dark, twist)
	return m


func _sleeve() -> MeshBatch:
	var m := MeshBatch.new()
	m.column(Vector3(0, -0.133, 0), 0.278, 0.08, 0.102, dark, 8)
	m.column(Vector3(0, -0.015, 0), 0.181, 0.122, 0.096, dye, 8)
	m.column(Vector3(0, -0.077, 0), 0.031, 0.129, 0.125, border, 8)
	m.column(Vector3(0, 0.064, 0), 0.062, 0.119, 0.071, BONE if coast else HONEY, 8)
	m.column(Vector3(0, -0.197, 0), 0.032, 0.091, 0.094, HONEY, 8)
	return m


func _gauntlet() -> MeshBatch:
	var m := MeshBatch.new()
	var axis := Basis(Vector3.RIGHT, -PI / 2.0)
	m.column(Vector3(0, 0, -0.14), 0.3, 0.081, 0.061, LEATHER, 9, axis)
	m.column(Vector3(0, 0, -0.142), 0.122, 0.109, 0.087, dye, 9, axis)
	for z in [-0.083, -0.205]:
		m.column(Vector3(0, 0, z), 0.036, 0.107, 0.109, GOLD, 9, axis)
	m.column(Vector3(0, 0, -0.266), 0.119, 0.087, 0.058, INK, 8, axis)
	m.column(Vector3(0, 0.056, -0.29), 0.094, 0.057, 0.002, spark, 6)
	return m


func _leg() -> MeshBatch:
	var m := MeshBatch.new()
	m.column(Vector3(0, -0.174, 0), 0.402, 0.095, 0.119, dark, 9)
	m.column(Vector3(0, -0.261, 0), 0.049, 0.109, 0.11, LEATHER, 9)
	m.column(Vector3(0, -0.298, 0), 0.022, 0.108, 0.105, HONEY, 9)
	return m


func _shin() -> MeshBatch:
	var m := MeshBatch.new()
	m.column(Vector3(0, -0.158, 0), 0.418, 0.066, 0.099, INK, 9)
	m.column(Vector3(0, -0.107, 0), 0.119, 0.094, 0.102, LEATHER, 9)
	m.column(Vector3(0, -0.271, 0), 0.046, 0.084, 0.087, GOLD, 9)
	m.box(Vector3(0, -0.024, -0.079), Vector3(0.139, 0.147, 0.058), dye, Basis(Vector3.RIGHT, -0.138))
	m.box(Vector3(0, -0.014, -0.109), Vector3(0.069, 0.069, 0.018), border, Basis(Vector3.BACK, PI / 4))
	return m


func _foot() -> MeshBatch:
	var m := MeshBatch.new()
	_band(m, -0.019, 0.122, 0.101, 0.077, 1.45, INK, -0.045)
	_band(m, -0.077, 0.043, 0.105, 0.102, 1.50, LEATHER, -0.045)
	_band(m, -0.043, 0.025, 0.101, 0.101, 1.52, HONEY, -0.045)
	return m


func _streamer() -> MeshBatch:
	var m := MeshBatch.new()
	var axis := Basis(Vector3.RIGHT, -0.2)
	var width := 0.113 if coast else 0.154
	var length := 0.34 if coast else 0.571
	m.box(axis * Vector3(0, -length * 0.5, 0), Vector3(width, length, 0.022), border, axis)
	for offset in [0.038, 0.079]:
		m.box(axis * Vector3(0, offset - length, 0), Vector3(width + 0.004, 0.019, 0.026), dark, axis)
	return m


func _ring() -> MeshBatch:
	var m := MeshBatch.new()
	for i in 24:
		var axis := Basis(Vector3.UP, TAU * i / 24.0)
		m.box(axis.z * 0.467 + Vector3.UP * 0.065, Vector3(0.104, 0.048, 0.031), spark, axis)
	return m


func _fragments() -> MeshBatch:
	var m := MeshBatch.new()
	for i in 14:
		var p := Vector3(0.3 * sin(i * 2.4), sin(i * 1.19) * 0.37, 0.27 * cos(i * 2.4))
		m.column(p + Vector3.UP * 0.034, 0.071, 0.041, 0, spark, 4)
		m.column(p - Vector3.UP * 0.024, 0.051, 0, 0.041, GOLD, 4)
	return m
