class_name FieldView
extends Node3D

# Scale after positioning to keep the entire visible model inside the player's
# collision radius. A single camera projects both the view model and the world.
const HIP := Vector3(0.106, -0.076, -0.194)
const RAISED := Vector3(0, 0, -0.202)
const SCALE := 0.48
var lens := MeshInstance3D.new()
var emitter := Marker3D.new()
var support := MeshInstance3D.new()
var kick := 0.0
var _cell_material: ShaderMaterial
var _lit_cells := -1
var _stride := 0.0
var _motion := 0.0


func build(team: int) -> void:
	scale = Vector3.ONE * SCALE
	var key: String = Tuning.TEAM_CODES[team].to_lower()
	_attach(lens, self, "unit")
	_cell_material = lens.get_active_material(0).duplicate() as ShaderMaterial
	lens.material_override = _cell_material
	_attach(support, lens, key + "_support")
	_attach(MeshInstance3D.new(), lens, key + "_primary")
	lens.add_child(emitter)
	emitter.position = Vector3(0, -0.067, -0.315)
	lens.position = HIP


func _attach(part: MeshInstance3D, parent: Node3D, label: String) -> void:
	part.mesh = load("res://assets/kit/" + label + ".res")
	part.name = label
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	parent.add_child(part)


func update_view(actor: SaltActor, aim: float, dt: float, progress := 0.0) -> void:
	var cells := ceili(4.0 * actor.weapon.ammo / maxi(Weapons.CAPACITY[actor.weapon.kind], 1))
	if cells != _lit_cells:
		_lit_cells = cells
		_cell_material.set_shader_parameter("cell_limit", (cells - 2) * 0.0068)
	var speed := Vector2(actor.velocity.x, actor.velocity.z).length()
	_motion = move_toward(_motion, clampf(speed / Tuning.SPEED, 0.0, 1.0), dt * 7.0)
	_stride = fmod(_stride + speed * dt * 2.87, TAU)
	# Only the equipment sways. Camera pose and hit tests never follow its motion.
	var sway := _motion * (1.0 - aim)
	var step := Vector3(sin(_stride) * 0.005, sin(_stride * 2.0) * 0.0027, 0.0) * sway
	var charge := sin(PI * actor.weapon.reload_left / maxi(Weapons.RELOAD[actor.weapon.kind], 1))
	var task := smoothstep(0.0, 0.095, progress)
	lens.position = HIP.lerp(RAISED, aim) + step + Vector3(0.028, -0.011, -0.002) * charge
	lens.position += Vector3(0.016, -0.084, 0.026) * task + Vector3(0, 0.003 * (1.0 - aim), 0.007) * kick
	lens.rotation = Vector3(0.117, 0.272, -0.059) * (1.0 - aim)
	lens.rotation += Vector3(0.038 * kick - 0.027 * aim, 0.0, -sin(_stride) * 0.028 * sway)
	lens.rotation += Vector3(0.134, -0.13, 0.52) * charge + Vector3(-0.28, -0.03, -0.10) * task
	support.position = Vector3(-0.021, -0.017, 0.125) * charge + Vector3(-0.107, 0.109, -0.044) * task
	support.rotation = Vector3(-0.106, -0.104, 0.246) * charge + Vector3(0.214, 0.16, -0.51) * task
	# Draw the first impulse before decaying, even after a long GPU frame.
	kick = move_toward(kick, 0.0, dt * 8.0)
