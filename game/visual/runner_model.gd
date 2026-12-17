class_name RunnerModel
extends Skeleton3D

# The entire uniform shares one continuous skinned surface per team. Character
# collision and hit detection always use the same gameplay capsule.
const J := OperatorRig.Joint
const HIP := OperatorRig.HIP
const SEGMENT := OperatorRig.SEGMENT
const ANKLE_HEIGHT := 0.098
const EXIT_TIME := 0.61
var body := MeshInstance3D.new()
var carried := MeshInstance3D.new()
var hand := Marker3D.new()
var shield_marker: MeshInstance3D
var shade: MeshInstance3D
var _shade_material := ShaderMaterial.new()
var _equipment: Dictionary[int, Mesh] = {}
var _flash := MeshInstance3D.new()
var _kind := -1
var stride := 0.0
var swing := 0.0
var drop := 0.0
var timer := 0.0
var _pose_height := HIP
var _direction := Vector3.FORWARD
var _flinch := 0.0
var _breath := 0.0
var _spine := Vector3.ZERO
var _aim := Vector3.ZERO
var _walker: CharacterBody3D
var _feet: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _exit_height := HIP
var _exit_angle := 0.0
var _exit_tilt := 0.0


func build(team: int) -> void:
	_walker = get_parent() as CharacterBody3D
	var suffix: String = Tuning.TEAM_CODES[team].to_lower()
	body.name = "Uniform"
	body.skin = OperatorRig.bind(self)
	body.mesh = load("res://assets/kit/" + suffix + "_operator.res")
	body.skeleton = NodePath("..")
	body.custom_aabb = AABB(Vector3(-0.59, -0.29, -0.96), Vector3(1.18, 2.24, 1.67))
	body.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(body)
	for kind in [Weapons.Kind.RIFLE, Weapons.Kind.PISTOL, Weapons.Kind.KNIFE]:
		_equipment[kind] = load("res://assets/kit/carried_%d.res" % kind)
	carried.name = "Equipment"
	carried.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(carried)
	carried.add_child(hand)
	var glow := QuadMesh.new()
	var light := ShaderMaterial.new()
	light.shader = preload("res://game/visual/flash.gdshader")
	glow.size = Vector2.ONE * 0.215
	glow.material = light
	_flash.mesh = glow
	_flash.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hand.add_child(_flash)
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
	var mode := (GeometryInstance3D.SHADOW_CASTING_SETTING_ON if enabled
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	body.cast_shadow = mode
	carried.cast_shadow = mode


func respawn(facing: float) -> void:
	set_physics_process(false)
	timer = 0.0
	stride = 0.0
	swing = 0.0
	drop = 0.0
	_flinch = 0.0
	_breath = fmod(position.x + position.z + float(get_index()), TAU)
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
	reload_left := 0,
	airborne := false,
	travel := Vector3.FORWARD,
	kind := Weapons.Kind.RIFLE
) -> void:
	rotation = Vector3(0, yaw, 0)
	stride = fmod(stride + distance * 2.87, TAU)
	swing = move_toward(swing, clampf(distance * 12.0, 0.0, 1.0), 0.116)
	drop = move_toward(drop, 1.0 if low else 0.0, 0.24)
	_breath = fmod(_breath + 0.033, TAU)
	if distance > 0.0001:
		var heading := Vector3(travel.x, 0, travel.z).normalized().rotated(Vector3.UP, -yaw)
		_direction = _direction.lerp(heading, 0.37)
	var sweep := sin(stride) * swing
	var lift := absf(cos(stride)) * swing
	_pose_height = HIP - 0.453 * drop - 0.043 * swing + lift * 0.037
	_spine = Vector3(-0.163 - 0.241 * drop - 0.064 * swing, 0.164 + 0.080 * sweep, -0.036 * sweep)
	_spine.x += 0.106 * _flinch + 0.007 * sin(_breath)
	_spine.z -= 0.071 * _flinch
	_flinch = maxf(0.0, _flinch - 0.086)
	var impulse := clampf(1.0 - (Weapons.INTERVAL[kind] - cooldown) / 8.0, 0, 1)
	var reload_pose := sin(PI * reload_left / maxi(Weapons.RELOAD[kind], 1))
	var blade := kind == Weapons.Kind.KNIFE
	var slash := sin(PI * clampf((32 - cooldown) / 19.0, 0.0, 1.0)) if blade else 0.0
	var eye := Vector3(pitch * 0.67 - _spine.x - 0.161 - 0.14 * reload_pose, -_spine.y, -0.138)
	_aim = Vector3(clampf(pitch, -0.76, 0.57) - _spine.x + 0.060 * impulse - 0.32 * reload_pose,
		-_spine.y + 0.022 * sweep + 0.60 * slash, 0.36 * reload_pose - 0.041)
	var normal := Vector3.UP
	if not airborne and _walker and _walker.is_on_floor():
		var floor_normal := _walker.get_floor_normal()
		if floor_normal.y > 0.7 and floor_normal.y < 0.999:
			normal = floor_normal.rotated(Vector3.UP, -yaw)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var step := _direction * side * sweep * (0.248 - 0.115 * drop)
		var rise := maxf(0.0, side * cos(stride)) * swing * 0.192
		var foot := Vector3(step.x * 0.78 + side * (0.087 + 0.061 * drop - 0.042 * swing),
			rise, step.z + side * (0.104 + 0.078 * drop - 0.054 * swing))
		if normal.y < 0.999:
			foot = _on_grade(foot, side, normal)
		_feet[i] = foot
	_pose_upper(eye, reload_pose, kind)
	_flash.visible = impulse > 0.77 and not blade
	for i in 2:
		var foot := _feet[i]
		_leg(i, foot.x, foot.z, foot.y, airborne, normal)
	shield_marker.visible = shield
	shade.visible = not airborne
	var cast := Basis(Quaternion(Vector3.UP, normal)) * Basis(Vector3.UP, deg_to_rad(144.0) - yaw)
	shade.basis = cast.scaled_local(Vector3(1, 1, 1.0 - drop * 0.34))
	shade.position.y = 0.013 - Tuning.RADIUS * (1.0 / normal.y - 1.0)


# Project each ankle onto the contact plane already found by move_and_slide.
# A capsule rides a slope slightly above the surface at its centre. Account
# for that lift, then lower the hips only enough for the downhill leg to reach.
func _on_grade(foot: Vector3, side: float, normal: Vector3) -> Vector3:
	var x := foot.x + side * OperatorRig.HALF_WIDTH
	var z := foot.z + 0.054 + 0.074 * drop
	foot.y -= (x * normal.x + z * normal.z + (Tuning.RADIUS - ANKLE_HEIGHT) * (1.0 - normal.y)) / normal.y
	var down := sqrt(maxf(0.0, 4.0 * SEGMENT * SEGMENT - foot.x * foot.x - foot.z * foot.z))
	_pose_height = minf(_pose_height, foot.y + ANKLE_HEIGHT + down)
	return foot


func _pose_upper(eye: Vector3, reach: float, kind: int) -> void:
	var pelvis := Transform3D(Basis.IDENTITY, Vector3(0, _pose_height, 0.054 + 0.074 * drop))
	var spine := Transform3D(Basis.from_euler(_spine).scaled_local(Vector3(1, 1.0 - 0.16 * drop, 1)), Vector3.ZERO)
	var arms := Transform3D(Basis.from_euler(_aim), OperatorRig.REST[J.ARMS])
	set_bone_pose(J.PELVIS, pelvis)
	set_bone_pose(J.SPINE, spine)
	set_bone_pose(J.HEAD, Transform3D(Basis.from_euler(eye), OperatorRig.REST[J.HEAD]))
	set_bone_pose(J.ARMS, arms)
	var fold := Vector3(-0.48, -0.54, 0.46) * reach
	if kind == Weapons.Kind.PISTOL:
		fold += Vector3(0.02, -0.64, 0.0)
	elif kind == Weapons.Kind.KNIFE:
		fold += Vector3(-1.33, 0.37, -0.056)
	set_bone_pose(J.SUPPORT, Transform3D(Basis.from_euler(fold), OperatorRig.ELBOW))
	if kind != _kind:
		_kind = kind
		carried.mesh = _equipment.get(kind, _equipment[Weapons.Kind.RIFLE])
		hand.position = Vector3(0.067, -0.036, -0.700 if kind == Weapons.Kind.RIFLE else -0.357)
	carried.transform = pelvis * spine * arms


# Analytic two-link gait. The middle joint shares half the bend, retaining
# volume through a deep crouch while the boot stays parallel to the ground.
func _leg(i: int, lateral: float, reach: float, rise: float, airborne: bool, normal := Vector3.UP) -> void:
	var down := _pose_height - ANKLE_HEIGHT - rise
	if airborne:
		down -= 0.14 if i == 0 else 0.04
	# A distant foot target should shorten the stride, not lift the planted
	# boot or stretch the leg once both segments are fully extended.
	var stride_target := Vector2(lateral, reach)
	var max_stride := sqrt(maxf(0.0, 4.0 * SEGMENT * SEGMENT - down * down))
	stride_target = stride_target.limit_length(max_stride)
	lateral = stride_target.x
	reach = stride_target.y
	var plane := sqrt(down * down + lateral * lateral)
	var lean := atan2(lateral, down)
	var angle := atan2(-reach, plane)
	var bend := acos(clampf(Vector2(reach, plane).length() / (2.0 * SEGMENT), 0.0, 1.0))
	var thigh := Basis(Vector3.BACK, lean) * Basis(Vector3.RIGHT, angle + bend)
	var toe := rise * 0.51 if normal.y > 0.999 else 0.0
	var boot := Basis(Vector3.RIGHT, bend - angle + toe) * Basis(Vector3.BACK, -lean)
	if normal.y < 0.999:
		boot *= Basis(Quaternion(Vector3.UP, normal))
	set_bone_pose(J.THIGH_L + i, Transform3D(thigh, OperatorRig.REST[J.THIGH_L + i]))
	set_bone_pose_rotation(J.KNEE_L + i, Quaternion(Vector3.RIGHT, -bend))
	set_bone_pose_rotation(J.SHIN_L + i, Quaternion(Vector3.RIGHT, -2.0 * bend))
	set_bone_pose_rotation(J.FOOT_L + i, boot.get_rotation_quaternion())


func retire() -> void:
	timer = 0.0
	shield_marker.visible = false
	_flash.hide()
	_exit_height = _pose_height
	_exit_angle = _spine.x
	_exit_tilt = _aim.x
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	timer += delta
	var t := minf(timer / EXIT_TIME, 1.0)
	var fold := smoothstep(0.0, 0.86, t)
	_pose_height = lerpf(_exit_height, 0.213, fold)
	shade.scale.z = 1.0 - fold * 0.68
	_spine.x = lerpf(_exit_angle, -1.21, fold)
	_spine.z = -0.32 * fold
	_aim.x = lerpf(_exit_tilt, 0.64, fold)
	_pose_upper(Vector3(-0.25 * fold, 0, 0), 0.0, _kind)
	for i in 2:
		_leg(i, -0.07 if i == 0 else 0.12, 0.125 if i == 0 else 0.28, 0.0, false)
	if t >= 1.0:
		visible = false
		set_physics_process(false)
