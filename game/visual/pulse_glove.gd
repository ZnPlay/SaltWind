class_name PulseGlove
extends Node3D

# Everything stays within the player capsule even up against a wall.
var crystal: MeshInstance3D
var cuff: MeshInstance3D
var core_material := StandardMaterial3D.new()
var field: Color
var spin := 0.0
var kick := 0.0
var focus := 0.0


func build(team: int) -> void:
	var ink := Color("152d3a")
	var leather := Color("5b4136")
	var copper := Color("b16a39")
	var gold := Color("ffbf62")
	var accent := Color("198da4") if team == Tuning.CT else Color("d25228")
	field = Color("4cf9fd") if team == Tuning.CT else Color("ffb03f")
	var arm := MeshBatch.new()
	var axis := Basis(Vector3.RIGHT, -0.65) * Basis(Vector3.BACK, 0.29)
	arm.column(Vector3(0, -0.104, 0), 0.154, 0.066, 0.045, accent, 10)
	arm.column(Vector3(0, -0.052, 0), 0.017, 0.057, 0.055, leather, 10)
	arm.column(Vector3(0, -0.022, 0), 0.056, 0.052, 0.045, copper, 10)
	for y: float in [-0.048, -0.033, -0.007]:
		arm.column(Vector3(0, y, 0), 0.005, 0.056, 0.056, gold, 10)
	arm.column(Vector3(0, 0.007, 0), 0.04, 0.044, 0.05, ink, 10)
	arm.column(Vector3(0, 0.026, 0), 0.009, 0.052, 0.054, gold, 10)
	arm.box(Vector3(0, 0.033, -0.012), Vector3(0.081, 0.039, 0.067), ink, Basis(Vector3.RIGHT, -0.28))
	for i in 5:
		var a := deg_to_rad([-104, -44, -14, 15, 45][i])
		var pivot := Basis(Vector3.UP, a)
		arm.box(pivot * Vector3(0, 0.044, -0.042), Vector3(0.018, 0.047, 0.021),
			ink, pivot * Basis(Vector3.RIGHT, -0.35))
		arm.box(pivot * Vector3(0, 0.064, -0.049), Vector3(0.017, 0.018, 0.021),
			copper, pivot * Basis(Vector3.RIGHT, 0.21))
		arm.box(pivot * Vector3(0, 0.072, -0.049), Vector3(0.017, 0.005, 0.021),
			gold, pivot)
	var plaque := Basis(Vector3.UP, -0.53)
	arm.box(plaque * Vector3(0, -0.019, 0.05), Vector3(0.056, 0.057, 0.013), gold, plaque)
	arm.box(plaque * Vector3(0, -0.019, 0.058), Vector3(0.048, 0.049, 0.005), ink, plaque)
	arm.box(plaque * Vector3(0, -0.019, 0.062), Vector3(0.025, 0.025, 0.004), field,
		plaque * Basis(Vector3.BACK, PI * 0.25))
	cuff = arm.attach(self, "Cuff")
	cuff.basis = axis
	cuff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var spark := MeshBatch.new()
	spark.column(Vector3(0, -0.021, 0), 0.033, 0.0, 0.028, field.darkened(0.28), 6)
	spark.column(Vector3(0, 0.0, 0), 0.009, 0.028, 0.028, Color.WHITE, 6)
	spark.column(Vector3(0, 0.023, 0), 0.037, 0.028, 0.0, field.lightened(0.32), 6)
	for i in 6:
		var pivot := Basis(Vector3.UP, TAU * i / 6.0)
		spark.box(pivot * Vector3(0, 0, 0.039), Vector3(0.005, 0.005, 0.005), Color.WHITE, pivot)
	core_material.vertex_color_use_as_albedo = true
	core_material.vertex_color_is_srgb = true
	core_material.emission_enabled = true
	core_material.emission = field
	crystal = spark.attach(self, "Pulse", core_material)
	crystal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func update_view(actor: SaltActor, focused: bool, dt: float) -> void:
	spin = fmod(spin + dt * 1.8, TAU)
	kick = move_toward(kick, 0.0, dt * 8.0)
	focus = move_toward(focus, 1.0 if focused else 0.0, dt * 6.5)
	var charge := sin(PI * actor.charging / Tuning.CHARGE)
	position = Vector3(0.166, -0.153, -0.222) + Vector3(-0.036, -0.025, -0.021) * focus
	position += Vector3(0.0, 0.012, 0.024) * kick + Vector3(-0.029, -0.052, 0.021) * charge
	rotation.z = charge * 0.55
	crystal.position = Vector3(-0.031, 0.085 + 0.003 * sin(spin * 2.0), -0.056)
	crystal.rotation.y = spin
	crystal.scale = Vector3.ONE * (0.76 + 0.24 * actor.energy / Tuning.CAPACITY + 0.15 * kick)
	core_material.emission_energy_multiplier = 0.25 + kick * 2.0 + charge * 0.9
