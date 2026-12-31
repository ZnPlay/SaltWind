class_name RescueView
extends Node3D

var _waiting := load("res://assets/kit/worker_seated.res")
var _carried := load("res://assets/kit/worker_carried.res")
var _worker := MeshInstance3D.new()
var _shadow: MeshInstance3D
var _carrier := -1


func build(exit: Vector3) -> void:
	name = "Rescue"
	_worker.name = "MarketWorker"
	_worker.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(_worker)
	var patch := MeshBatch.new()
	patch.face(Vector3.UP * 0.017, Vector3.RIGHT * 0.45, Vector3.FORWARD * 0.45, Color.WHITE)
	var contact := ShaderMaterial.new()
	contact.shader = preload("res://game/visual/contact.gdshader")
	contact.set_shader_parameter("district", preload("res://assets/materials/district.res"))
	contact.set_shader_parameter("projection", 0.0)
	_shadow = patch.attach(self, "Contact", contact)
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ring := MeshBatch.new()
	var center := exit + Vector3.UP * 0.024
	var radius := Tuning.EXTRACTION_RADIUS
	var paint := Color("5ae1be")
	for i in 72:
		var a := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 72)
		var b := Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + 1) / 72)
		ring.quad(center + a * (radius - 0.19), center + a * radius,
			center + b * radius, center + b * (radius - 0.19), paint)
		if i % 3 == 0:
			ring.quad(center + a * (radius - 0.47), center + a * (radius - 0.3),
				center + b * (radius - 0.3), center + b * (radius - 0.47), Color.WHITE)
	ring.face(center, Vector3.RIGHT * 1.16, Vector3.FORWARD * 0.33, paint)
	for s in [-1, 1]:
		ring.face(center + Vector3.BACK * s * 0.745, Vector3.RIGHT * 0.33, Vector3.FORWARD * 0.415, paint)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var zone := ring.attach(self, "Extraction", mat)
	zone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func place(rules: HostageRules) -> void:
	_carrier = -1
	_worker.mesh = _waiting
	_worker.position = rules.captive
	_worker.visible = true
	_worker.look_at(rules.captive + rules.shelter.along)
	_shadow.position = _worker.position
	_shadow.show()
	_worker.reset_physics_interpolation()
	_shadow.reset_physics_interpolation()


func follow(actor: SaltActor, viewer: SaltActor) -> void:
	var change := _carrier != actor.actor_id
	if change:
		_carrier = actor.actor_id
		_worker.mesh = _carried
		_shadow.hide()
	_worker.visible = actor != viewer
	_worker.rotation.y = actor.yaw
	# The carried pose is modelled relative to the carrier's standing pelvis.
	# Use the same gait for turns, crouch and landing. Keep both feet clear.
	var offset := Vector3.DOWN * OperatorGait.LOWER * actor.zones.stance
	if actor.model:
		offset = actor.model.gait.hips - Vector3(0, OperatorRig.HIP, 0.054)
		offset.y = maxf(offset.y, -0.455)
	_worker.position = actor.position + _worker.basis * offset
	if change:
		_worker.reset_physics_interpolation()
