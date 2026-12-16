class_name PulseGlove
extends Node3D

# The courier's open palm carries a hovering sunstone. The entire view model
# fits inside the capsule. Only the camera rotation determines the center ray.
const INK := Color("172b35")
const LINING := Color("254552")
const LEATHER := Color("653936")
const COPPER := Color("a65b35")
const GOLD := Color("ffbd61")
const LIGHT := Color("ffdf98")
var crystal: MeshInstance3D
var cuff: MeshInstance3D
var other: MeshInstance3D
var orbit: MeshInstance3D
var core_material := StandardMaterial3D.new()
var field: Color
var spin := 0.0
var kick := 0.0
var dial := preload("res://game/visual/sun_dial.gd").new()


func build(team: int) -> void:
	var accent := Color("167d9b") if team == Tuning.CT else Color("bd4326")
	field = Color("4cf9fd") if team == Tuning.CT else Color("ffb03f")
	add_child(dial)
	dial.build(field)
	var arm := MeshBatch.new()
	var axis := Basis(Quaternion(Vector3.UP, Vector3(-0.43, 0.735, -0.524).normalized()))
	arm.column(axis.y * -0.107, 0.152, 0.073, 0.041, accent, 14, axis)
	arm.column(axis.y * -0.061, 0.085, 0.062, 0.042, LEATHER, 14, axis)
	arm.column(axis.y * -0.058, 0.054, 0.066, 0.053, COPPER, 14, axis)
	arm.column(axis.y * -0.091, 0.029, 0.068, 0.066, INK, 14, axis)
	arm.column(axis.y * -0.028, 0.022, 0.057, 0.049, INK, 14, axis)
	for i in 14:
		var local := axis * Basis(Vector3.UP, (i + 0.5) * TAU / 14.0)
		var plate := local * Vector3(0, -0.056, 0.061)
		var facing := local * Basis(Vector3.RIGHT, -0.216)
		arm.box(plate, Vector3(0.024, 0.048, 0.006), GOLD, facing)
		arm.box(plate + local.z * 0.0027, Vector3(0.02, 0.038, 0.005), accent, facing)
		arm.box(plate + local.z * 0.007, Vector3(0.011, 0.011, 0.003), LIGHT,
			facing * Basis(Vector3.BACK, PI * 0.25))
	for y: float in [-0.103, -0.084, -0.032, -0.018]:
		var r := 0.069 if y < -0.06 else 0.055
		arm.column(axis.y * y, 0.005, r, r, GOLD, 16, axis)
	arm.column(axis.y * -0.006, 0.054, 0.039, 0.043, INK, 12, axis)
	var palm := Basis(Vector3.UP, 0.42) * Basis(Vector3.RIGHT, 0.23)
	var heel := Vector3(-0.006, 0.016, -0.016)
	var pad := palm * Basis.from_scale(Vector3(1.0, 1.0, 1.17))
	arm.column(heel, 0.034, 0.043, 0.047, INK, 12, pad)
	arm.column(heel + palm.y * 0.019, 0.011, 0.047, 0.039, LINING, 12, pad)
	arm.column(heel + palm.y * 0.025, 0.003, 0.029, 0.025, GOLD, 12, palm)
	arm.column(heel + palm.y * 0.027, 0.003, 0.022, 0.021, accent, 12, palm)
	arm.column(heel + palm.y * 0.029, 0.003, 0.011, 0.011, field, 8, palm)
	for i in 4:
		var x := (i - 1.5) * 0.0205
		var length := 0.84 + 0.162 * sin(PI * i / 3.6)
		var base := heel + palm * Vector3(x, 0.0, -0.019 - length * 0.012)
		var finger := palm * Basis(Vector3.UP, -x * 9.8)
		_finger(arm, base, finger, length, i)
	var thumb := heel + palm * Vector3(0.031, 0.006, 0.017)
	_finger(arm, thumb, palm * Basis(Vector3.UP, -1.08), 1.1, 4)
	var silk := ShaderMaterial.new()
	silk.shader = preload("res://game/visual/brocade.gdshader")
	cuff = arm.attach(self, "Gauntlet", silk)
	cuff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	other = MeshInstance3D.new()
	other.name = "Channeling"
	other.mesh = cuff.mesh
	other.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	other.visible = false
	add_child(other)
	_gem()


func _finger(batch: MeshBatch, origin: Vector3, axis: Basis, length: float, index: int) -> void:
	var radius := 0.0104 if index != 4 else 0.0132
	var last := origin
	for joint in 3:
		var bend := [0.24, 0.766, 1.371][joint] as float
		var span := [0.037, 0.027, 0.021][joint] as float
		var direction := axis * Basis(Vector3.RIGHT, bend + 0.057 * index) * Vector3.FORWARD
		var next := last + direction * length * span
		var normal := Basis(Quaternion(Vector3.UP, direction.normalized()))
		var center := last.lerp(next, 0.5)
		batch.column(center, last.distance_to(next) + 0.006, radius, radius * 0.943,
			INK if joint != 1 else LINING, 8, normal)
		if joint > 0:
			batch.column(last, 0.005, radius * 1.05, radius * 1.07,
				GOLD if index % 2 else COPPER, 8, normal)
		if joint == 2:
			batch.column(next, 0.008, radius * 0.98, radius * 0.76, COPPER, 8, normal)
			batch.column(next + direction * 0.005, 0.003, radius * 0.8, radius * 0.56, LIGHT, 8, normal)
		radius *= 0.934
		last = next


func _gem() -> void:
	var spark := MeshBatch.new()
	for i in 8:
		var a := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 8.0) * 0.025
		var b := Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + 1) / 8.0) * 0.025
		var tint := field if i % 2 == 0 else field.darkened(0.38)
		spark.triangle(b, Vector3.UP * 0.038, a, tint)
		spark.triangle(a, Vector3.DOWN * 0.034, b, tint.darkened(0.27))
	spark.column(Vector3.ZERO, 0.0041, 0.0251, 0.0251, Color.WHITE, 8)
	var arcs := MeshBatch.new()
	for i in 24:
		var axis := Basis(Vector3.UP, TAU * i / 24.0)
		var point := axis.z * 0.036
		if i % 6 == 0:
			arcs.column(point, 0.011, 0.001, 0.0038, LIGHT, 5)
			arcs.column(point + Vector3.UP * 0.01, 0.009, 0.0038, 0.0, Color.WHITE, 5)
		elif i % 6 != 1:
			arcs.box(point, Vector3(0.0089, 0.0016, 0.0016), GOLD, axis)
	core_material.vertex_color_use_as_albedo = true
	core_material.vertex_color_is_srgb = true
	core_material.emission_enabled = true
	core_material.emission = field
	crystal = spark.attach(self, "Pulse", core_material)
	crystal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	orbit = arcs.attach(self, "Orbit")
	orbit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func update_view(actor: SaltActor, aim: float, dt: float, progress := 0.0) -> void:
	spin = fmod(spin + dt * 1.8, TAU)
	kick = move_toward(kick, 0.0, dt * 8.0)
	var charge := sin(PI * actor.charging / Tuning.CHARGE)
	var gesture := maxf(charge, smoothstep(0.0, 0.09, progress))
	var base := Vector3(0.162, -0.149, -0.201).lerp(Vector3(0.036, -0.151, -0.194), aim)
	cuff.position = base + Vector3(0, 0.009, 0.019) * kick + Vector3(-0.039, -0.009, 0.0) * gesture
	cuff.rotation = Vector3(0.056 + 0.19 * kick, 0, -0.076 + gesture * 0.412)
	cuff.scale = Vector3.ONE * (1.0 - aim * 0.34)
	other.visible = gesture > 0.006
	if other.visible:
		other.position = Vector3(-0.32, -0.247, -0.225).lerp(Vector3(-0.127, -0.137, -0.212), gesture)
		other.basis = Basis(Vector3.BACK, -0.534) * Basis(Vector3.UP, -0.26) * Basis.from_scale(Vector3(-1, 1, 1))
	dial.pose(aim)
	crystal.position = cuff.position + Vector3(-0.039, 0.104 + 0.0026 * sin(spin * 2.0), -0.063)
	crystal.position = crystal.position.lerp(Vector3(0, -0.082 + 0.002 * kick, -0.253), aim)
	crystal.rotation.y = spin
	crystal.scale = Vector3.ONE * (0.79 + 0.21 * actor.energy / Tuning.CAPACITY + 0.13 * kick) * (1.0 - 0.72 * aim)
	orbit.position = crystal.position
	orbit.rotation = Vector3(0.33 + sin(spin) * 0.16, -spin, -0.16)
	orbit.scale = crystal.scale * (1.0 + gesture * 0.46)
	core_material.emission_energy_multiplier = 0.25 + kick * 1.75 + gesture * 0.87
