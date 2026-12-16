extends Node3D

# A folding astronomical dial carried by the courier. The open centre is the
# camera's optical axis when fully raised. There is no second camera or viewport.
const DARK := Color("102836")
const EDGE := Color("503525")
const METAL := Color("c88943")
const GOLD := Color("ffdc87")
const IVORY := Color("fff5cc")
const N := 72
var shell := MeshBatch.new()
var light := MeshBatch.new()


func build(tint: Color) -> void:
	_band(0.047, 0.058, -0.004, 0.000, DARK)
	_band(0.0465, 0.048, 0.000, 0.0012, EDGE)
	_band(0.048, 0.049, 0.0012, 0.0018, GOLD)
	_band(0.049, 0.054, 0.0018, 0.0018, DARK)
	_band(0.054, 0.0556, 0.0018, 0.0022, GOLD)
	_band(0.0556, 0.058, 0.0022, 0.000, METAL)
	_band(0.058, 0.058, 0.000, -0.004, EDGE)
	_band(0.047, 0.0465, -0.004, 0.0, DARK)
	for i in N:
		var axis := Basis(Vector3.BACK, TAU * i / N)
		var r := axis.y
		var strong := i % 6 == 0
		var ink := IVORY if strong else METAL
		var height := 0.0038 if strong else 0.00155
		shell.box(r * (0.05375 - height * 0.5) + Vector3.BACK * 0.0021,
			Vector3(0.0009 if strong else 0.00047, height, 0.0004), ink, axis)
		if i % 9 == 0:
			var blade := r * 0.058 + Vector3.BACK * 0.0024
			_leaf(blade, axis, 0.005, 0.008, DARK, shell)
			_leaf(blade + Vector3.BACK * 0.0003, axis, 0.0041, 0.0068, GOLD, shell)
			_leaf(blade + Vector3.BACK * 0.0006, axis, 0.0028, 0.0048, EDGE, shell)
			_leaf(blade + Vector3.BACK * 0.0009, axis, 0.00135, 0.0031, tint, light)
		if i % 18 < 4 or i % 18 > 14:
			_strip(light, i, 0.0459, 0.04665, 0.0001, 0.0001, tint)
	for side: float in [-1.0, 1.0]:
		var axis := Basis(Vector3.BACK, -side * 0.47)
		var place := Vector3(0.028 * side, -0.055, -0.0025)
		shell.box(place, Vector3(0.010, 0.034, 0.009), DARK, axis)
		shell.box(place + Vector3.BACK * 0.005, Vector3(0.006, 0.032, 0.002), METAL, axis)
		light.box(place + Vector3.BACK * 0.0065, Vector3(0.001, 0.021, 0.0005), tint, axis)
	shell.box(Vector3(0, -0.073, -0.002), Vector3(0.046, 0.009, 0.013), EDGE)
	shell.box(Vector3(0, -0.071, 0.005), Vector3(0.048, 0.002, 0.001), GOLD)
	var metal := StandardMaterial3D.new()
	metal.vertex_color_use_as_albedo = true
	metal.vertex_color_is_srgb = true
	metal.metallic = 0.18
	metal.roughness = 0.45
	metal.cull_mode = BaseMaterial3D.CULL_DISABLED
	metal.emission_enabled = true
	metal.emission = Color("4e4942")
	metal.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	metal.emission_energy_multiplier = 2.5
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.vertex_color_use_as_albedo = true
	glow.vertex_color_is_srgb = true
	glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	shell.attach(self, "Enamel", metal).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	light.attach(self, "Inlay", glow).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shell = null
	light = null
	visible = false


func _leaf(p: Vector3, axes: Basis, w: float, h: float, color: Color, target: MeshBatch) -> void:
	target.quad(p - axes.y * h, p + axes.x * w, p + axes.y * h, p - axes.x * w, color)


func _band(inner: float, outer: float, near_z: float, far_z: float, tint: Color) -> void:
	for i in N:
		_strip(shell, i, inner, outer, near_z, far_z, tint)


func _strip(mesh: MeshBatch, i: int, inner: float, outer: float, a: float, b: float, tint: Color) -> void:
	var u := Vector3.UP.rotated(Vector3.BACK, TAU * i / N)
	var v := Vector3.UP.rotated(Vector3.BACK, TAU * (i + 1) / N)
	mesh.quad(u * inner + Vector3.BACK * a, u * outer + Vector3.BACK * b,
		v * outer + Vector3.BACK * b, v * inner + Vector3.BACK * a, tint)


func pose(aim: float) -> void:
	visible = aim > 0.01
	if not visible:
		return
	position = Vector3(0.15, -0.125, -0.242).lerp(Vector3(0, 0, -0.275), aim)
	rotation = Vector3(-0.99, -0.45, -0.63) * (1.0 - aim)
	scale = Vector3.ONE * lerpf(0.24, 1.0, aim)
