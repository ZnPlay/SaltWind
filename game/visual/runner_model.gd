class_name RunnerModel
extends Node3D

# Animation is cosmetic. All players and bots retain one identical capsule.
# Load immutable resources once per team via Godot's shared resource cache.
const SEGMENT := 0.391
const HIP := 0.842
const EXIT_TIME := 0.61
var torso: MeshInstance3D
var head: MeshInstance3D
var upper: MeshInstance3D
var hand: Marker3D
var shield_marker: MeshInstance3D
var shade: MeshInstance3D
var _shade_material := ShaderMaterial.new()
var thighs: Array[MeshInstance3D] = []
var shins: Array[MeshInstance3D] = []
var feet: Array[MeshInstance3D] = []
var stride := 0.0
var swing := 0.0
var drop := 0.0
var timer := 0.0
var _pose_height := HIP
var _team_path: String
var _direction := Vector3.FORWARD
var _exit_height := HIP
var _exit_angle := 0.0
var _exit_tilt := 0.0
var _flinch := 0.0


func _piece(parent: Node3D, label: String, at := Vector3.ZERO) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = load(_team_path + label + ".res")
	part.position = at
	part.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	parent.add_child(part)
	return part


func build(team: int) -> void:
	_team_path = "res://assets/kit/" + Tuning.TEAM_CODES[team].to_lower() + "_"
	torso = _piece(self, "torso")
	head = _piece(torso, "head", Vector3(0, 0.747, -0.081))
	upper = _piece(torso, "upper", Vector3(0, 0.539, 0))
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var thigh := _piece(self, "left" if i == 0 else "right")
		thigh.position.x = side * 0.105
		var shin := _piece(thigh, "shin", Vector3.DOWN * SEGMENT)
		thighs.append(thigh)
		shins.append(shin)
		feet.append(_piece(shin, "boot", Vector3.DOWN * SEGMENT))
	hand = Marker3D.new()
	upper.add_child(hand)
	hand.position = Vector3(0.082, 0.003, -0.602)
	_ground_markers(team)
	respawn(0.0)


func _ground_markers(team: int) -> void:
	var contact := MeshBatch.new()
	var protection := MeshBatch.new()
	contact.face(Vector3(0, 0, 0.589), Vector3.RIGHT * 0.417, Vector3.FORWARD * 1.213, Color.WHITE)
	var sign_color := Color("93c8d5") if team == Tuning.CT else Color("e1bc8a")
	for i in 20:
		var a := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 20.0)
		var b := Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + 1) / 20.0)
		var k := a.lerp(b, 0.68)
		protection.quad(a * 0.41, a * 0.453, k * 0.453, k * 0.41, sign_color)
	_shade_material.shader = preload("res://game/visual/contact.gdshader")
	_shade_material.set_shader_parameter("district", load("res://assets/materials/district.res"))
	shade = MeshInstance3D.new()
	shade.mesh = contact.mesh(_shade_material)
	shade.position.y = 0.013
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shade)
	shield_marker = MeshInstance3D.new()
	shield_marker.mesh = protection.mesh()
	shield_marker.position.y = 0.016
	shield_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shield_marker)


func set_full_shadows(enabled: bool) -> void:
	_shade_material.set_shader_parameter("projection", 0.0 if enabled else 1.0)
	var mode := (
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if enabled
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)
	for part: MeshInstance3D in [torso, head, upper] + thighs + shins + feet:
		part.cast_shadow = mode


func respawn(facing: float) -> void:
	set_physics_process(false)
	timer = 0.0
	stride = 0.0
	swing = 0.0
	drop = 0.0
	_flinch = 0.0
	_direction = Vector3.FORWARD
	visible = true
	pose(0, false, facing, 0, false)


func react() -> void:
	_flinch = 1.0


func pose(
	distance: float,
	low: bool,
	yaw: float,
	cooldown: int,
	shield: bool,
	pitch := 0.0,
	recharge := 0,
	airborne := false,
	travel := Vector3.FORWARD,
	kind := Weapons.Kind.RIFLE
) -> void:
	rotation = Vector3(0, yaw, 0)
	stride = fmod(stride + distance * 2.87, TAU)
	swing = move_toward(swing, clampf(distance * 12.0, 0.0, 1.0), 0.116)
	drop = move_toward(drop, 1.0 if low else 0.0, 0.24)
	if distance > 0.0001:
		var heading := Vector3(travel.x, 0, travel.z).normalized().rotated(Vector3.UP, -yaw)
		_direction = _direction.lerp(heading, 0.37)
	var sweep := sin(stride) * swing
	var lift := absf(cos(stride)) * swing
	_pose_height = HIP - 0.441 * drop + lift * 0.021
	torso.position = Vector3(0, _pose_height, 0.042 + 0.066 * drop)
	torso.scale.y = 1.0 - 0.16 * drop
	torso.rotation = Vector3(-0.108 - 0.23 * drop - 0.056 * swing, 0.049 * sweep, -0.032 * sweep)
	torso.rotation.x += 0.105 * _flinch
	torso.rotation.z -= 0.061 * _flinch
	_flinch = maxf(0.0, _flinch - 0.086)
	var pulse := clampf(1.0 - (Weapons.INTERVAL[kind] - cooldown) / 8.0, 0, 1)
	var charge := sin(PI * recharge / maxi(Weapons.RELOAD[kind], 1))
	head.rotation = Vector3(pitch * 0.68 - torso.rotation.x - 0.092 - 0.082 * charge, -0.062, -0.027)
	upper.rotation = Vector3(
		clampf(pitch, -0.76, 0.57) - torso.rotation.x + 0.052 * pulse - 0.36 * charge,
		-0.021,
		0.29 * charge - 0.045
	)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var step := _direction * side * sweep * (0.236 - 0.111 * drop)
		var rise := maxf(0.0, side * cos(stride)) * swing * 0.194
		_leg(
			i,
			step.x * 0.78 + side * (0.046 + 0.047 * drop),
			step.z + side * (0.071 + 0.09 * drop),
			rise,
			airborne
		)
	shield_marker.visible = shield
	shade.visible = not airborne
	shade.rotation.y = deg_to_rad(144.0) - yaw
	shade.scale.z = 1.0 - drop * 0.34


# Analytic two-link leg. Project the lateral reach onto the bending plane,
# then solve the knee and remove the accumulated tilt at the planted boot.
func _leg(i: int, lateral: float, reach: float, rise: float, airborne: bool) -> void:
	var down := _pose_height - 0.098 - rise
	if airborne:
		down -= 0.14 if i == 0 else 0.04
	var plane := sqrt(down * down + lateral * lateral)
	var lean := atan2(lateral, down)
	var angle := atan2(-reach, plane)
	var bend := acos(clampf(Vector2(reach, plane).length() / (2.0 * SEGMENT), 0.0, 1.0))
	thighs[i].position.y = _pose_height
	thighs[i].basis = Basis(Vector3.BACK, lean) * Basis(Vector3.RIGHT, angle + bend)
	shins[i].rotation.x = -2.0 * bend
	feet[i].basis = Basis(Vector3.RIGHT, bend - angle + rise * 0.61) * Basis(Vector3.BACK, -lean)


func retire() -> void:
	timer = 0.0
	shield_marker.visible = false
	_exit_height = _pose_height
	_exit_angle = torso.rotation.x
	_exit_tilt = upper.rotation.x
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	timer += delta
	var t := minf(timer / EXIT_TIME, 1.0)
	var fold := smoothstep(0.0, 0.86, t)
	_pose_height = lerpf(_exit_height, 0.213, fold)
	torso.position.y = _pose_height
	shade.scale.z = 1.0 - fold * 0.68
	torso.rotation.x = lerpf(_exit_angle, -1.21, fold)
	torso.rotation.z = -0.32 * fold
	head.rotation.x = -0.25 * fold
	upper.rotation.x = lerpf(_exit_tilt, 0.64, fold)
	for i in 2:
		_leg(i, -0.07 if i == 0 else 0.12, 0.125 if i == 0 else 0.28, 0.0, false)
	if t >= 1.0:
		visible = false
		set_physics_process(false)
