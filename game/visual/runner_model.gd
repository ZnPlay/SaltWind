class_name RunnerModel
extends Skeleton3D

# The entire uniform shares one continuous skinned surface per team. Character
# hit detection and locomotion are independent of visible geometry.
const J := OperatorRig.Joint
const HIP := OperatorRig.HIP
const SEGMENT := OperatorRig.SEGMENT
const EXIT_TIME := 0.61
# Pivot under the skull in head-local space. Neck weights bridge this
# point to the jacket, so it must stay at the same point on the spine.
const NECK := Vector3(0, -0.105, 0.012)
var body := MeshInstance3D.new()
var carried := MeshInstance3D.new()
var hand := Marker3D.new()
var shield_marker: MeshInstance3D
var shade: MeshInstance3D
var _shade_material := ShaderMaterial.new()
var _equipment: Dictionary[int, Mesh] = {}
var _outfit: String
var _quality := -1
var _flash := MeshInstance3D.new()
var _kind := -1
var gait := OperatorGait.new()
var timer := 0.0
var _pose_height := HIP
var _flinch := 0.0
var _breath := 0.0
var _carry := 0.0
var _magazine_shift := Vector3.ZERO
var _cycle := RifleBolt.new()
var _bolt_pose := Transform3D.IDENTITY
var _trigger_pose := Transform3D(Basis.IDENTITY, OperatorRig.RIGHT_ELBOW)
var _trigger_dirty := false
var _spine := Vector3.ZERO
var _aim := Vector3.ZERO
var _walker: CharacterBody3D
# Keep the firing origin and planted feet current at 60 Hz. In a rendered
# match only the final pose of a catch-up batch needs a skin upload.
var batch_skin := false
var _pending_skin := false
var _floor := Vector3.UP
var _head_pose := Transform3D.IDENTITY
var _support_pose := Transform3D.IDENTITY
var _arm_pose := Transform3D.IDENTITY
var _pelvis_pose := Transform3D.IDENTITY
var _spine_pose := Transform3D.IDENTITY
var _falling := false
var _exit_height := HIP
var _exit_angle := 0.0
var _exit_tilt := 0.0


func build(team: int, quality := 0) -> void:
	_walker = get_parent() as CharacterBody3D
	_outfit = "res://assets/kit/" + Tuning.TEAM_CODES[team].to_lower() + "_operator_"
	body.name = "Uniform"
	body.skin = OperatorRig.bind(self)
	body.skeleton = NodePath("..")
	body.custom_aabb = AABB(Vector3(-0.59, -0.29, -0.96), Vector3(1.18, 2.24, 1.67))
	body.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(body)
	for kind in Weapons.Kind.size():
		_equipment[kind] = load("res://assets/kit/carried_%d.res" % kind)
	carried.name = "Equipment"
	# Cover the vertex displacement while a magazine is in the hand.
	carried.extra_cull_margin = 0.2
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
	apply_quality(quality)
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


func apply_quality(quality: int) -> void:
	if quality == _quality:
		return
	# Keep the active pose and skin. Only this team's selected mesh is
	# referenced, so dropping a tier also releases its larger buffers.
	body.mesh = load(_outfit + str(quality) + ".res")
	set_full_shadows(quality > 0)
	_quality = quality


func set_full_shadows(enabled: bool) -> void:
	_shade_material.set_shader_parameter("projection", 0.0 if enabled else 1.0)
	var mode := (GeometryInstance3D.SHADOW_CASTING_SETTING_ON if enabled
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	body.cast_shadow = mode
	carried.cast_shadow = mode


func respawn(facing: float) -> void:
	set_physics_process(false)
	_falling = false
	timer = 0.0
	gait.reset(facing)
	_flinch = 0.0
	_carry = 0.0
	_breath = fmod(position.x + position.z + float(get_index()), TAU)
	visible = true
	pose(0, false, facing, 0, false)
	_apply_skin()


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
	kind := Weapons.Kind.RIFLE,
	step_cycle := -1.0,
	focused := false,
	stance := -1.0,
	bolt_tick := -1,
	lean := 0.0
) -> void:
	rotation = Vector3(0, yaw, 0)
	var normal := Vector3.UP
	if not airborne and _walker and _walker.is_on_floor():
		var floor_normal := _walker.get_floor_normal()
		if floor_normal.y > 0.7 and floor_normal.y < 0.999:
			normal = floor_normal.rotated(Vector3.UP, -yaw)
	gait.update(distance, low, yaw, travel, normal, airborne, step_cycle, stance)
	_pose_height = gait.hips.y
	var sweep := gait.twist
	var drop := gait.drop
	_breath = fmod(_breath + 0.033, TAU)
	_spine = Vector3(-0.168 - 0.24 * drop - 0.052 * gait.motion,
		-0.252 - 0.084 * sweep, -0.036 * sweep)
	# The pelvis follows the travelling feet, while the jacket and stock
	# lag a turn. The gaze and sight constraints below stay independent.
	_spine.x += 0.106 * _flinch + 0.007 * sin(_breath) - gait.lean.y - gait.landing * 0.058
	_spine.y -= 0.115 * gait.turn
	_spine.z -= 0.071 * _flinch + gait.lean.x
	_flinch = maxf(0.0, _flinch - 0.086)
	var impulse := clampf(1.0 - (Weapons.INTERVAL[kind] - cooldown) / 8.0, 0, 1)
	var reload_t := 0.0
	if reload_left > 0 and kind != Weapons.Kind.KNIFE:
		reload_t = 1.0 - float(reload_left) / Weapons.RELOAD[kind]
	var reload_pose := sin(PI * reload_t) if reload_left > 0 else 0.0
	var blade := kind == Weapons.Kind.KNIFE
	var slash := sin(PI * clampf((32 - cooldown) / 19.0, 0.0, 1.0)) if blade else 0.0
	# The support shoulder leads. Keep the visual aim independent of torso
	# twist, and lower the stock slightly between bursts.
	var moving := gait.motion * (1.0 - drop * 0.56)
	var ready := 0.0 if focused else 0.30 + 0.70 * moving
	_carry = 0.0 if impulse > 0 else move_toward(_carry, ready, 0.134)
	var eye := Vector3(pitch * 0.74 - 0.137 - 0.195 * reload_pose, -0.031, -0.206 + 0.136 * _carry)
	var kick := 0.069 if kind == Weapons.Kind.RIFLE or kind == Weapons.Kind.SNIPER else 0.060
	if not blade:
		kick *= Weapons.RISE_SCALE[kind]
	_aim = Vector3(clampf(pitch, -0.76, 0.57) + kick * impulse - 0.34 * reload_pose,
		0.022 * sweep + 0.60 * slash, 0.36 * reload_pose - 0.024)
	_aim += Vector3(-0.302 + 0.058 * sweep, 0.089 + 0.046 * sweep, 0.122 * sweep) * _carry
	_aim += Vector3(-0.074 * gait.landing, -0.065 * gait.turn, -0.48 * gait.lean.x) * _carry
	if bolt_tick >= 0 or (kind == Weapons.Kind.SNIPER and reload_t > 0) or _cycle.hand > 0 or _cycle.cant > 0:
		_cycle.sample(bolt_tick, reload_t if kind == Weapons.Kind.SNIPER else 0.0)
		_aim += Vector3(-0.126, -0.048, 0.19) * _cycle.cant
		eye.x -= 0.061 * _cycle.cant
		_pose_trigger()
	eye.z -= lean * HitZones.LEAN_ROLL
	_aim.z -= lean * HitZones.LEAN_ROLL
	_pose_upper(eye, maxf(reload_pose, _cycle.cant * 0.62), kind, reload_t, lean)
	_flash.visible = impulse > 0.77 and not blade
	_floor = normal
	_pending_skin = true
	if not batch_skin:
		_apply_skin()
	shield_marker.visible = shield
	shade.visible = not airborne
	var cast := Basis(Quaternion(Vector3.UP, normal)) * Basis(Vector3.UP, deg_to_rad(144.0) - yaw)
	shade.basis = cast.scaled_local(Vector3(1, 1, 1.0 - drop * 0.34))
	shade.position.y = 0.013 - Tuning.RADIUS * (1.0 / normal.y - 1.0)


func present(view: Transform3D, half_view := Vector2.INF) -> void:
	if not _pending_skin or not visible:
		return
	# Conservative sphere around the uniform with interpolation margin.
	# Off-camera models still cast visible shadows on Medium and High.
	if _quality == Preferences.Quality.LOW:
		var offset := global_position + Vector3.UP - view.origin
		var far_edge := 2.5 - view.basis.z.dot(offset)
		if far_edge <= 0.0 or absf(view.basis.x.dot(offset)) > 2.5 + half_view.x * far_edge \
				or absf(view.basis.y.dot(offset)) > 2.5 + half_view.y * far_edge:
			return
	_apply_skin()


func _apply_skin() -> void:
	if not _pending_skin:
		return
	_pending_skin = false
	_apply_upper()
	var pelvis := gait.pelvis.transposed()
	for i in 2:
		var foot := gait.feet[i]
		var target: Vector3 = pelvis * (foot.ankle - gait.hips) - OperatorRig.REST[J.THIGH_L + i]
		_leg(i, target, pelvis * foot.basis, pelvis * _floor)


func _apply_upper() -> void:
	set_bone_pose(J.PELVIS, _pelvis_pose)
	set_bone_pose(J.SPINE, _spine_pose)
	set_bone_pose(J.HEAD, _head_pose)
	set_bone_pose(J.ARMS, _arm_pose)
	set_bone_pose(J.SUPPORT, _support_pose)
	if _trigger_dirty:
		set_bone_pose(J.FIRING, _trigger_pose)
		_trigger_dirty = false


func _pose_upper(eye: Vector3, reach: float, kind: int, reload_t := 0.0, lean := 0.0) -> void:
	var at := gait.hips
	at.y = _pose_height
	_pelvis_pose = Transform3D(gait.pelvis, at)
	# Compress the jacket at the waist with translation. Nonuniform scaling
	# here would shear the child bones and pull a crouching hand off the gun.
	var sink := 0.094 * gait.drop
	if not _falling:
		sink -= clampf((HIP - OperatorGait.LOWER * gait.drop - at.y) * 0.455, 0.0, 0.043)
	var upper := Basis.from_euler(_spine)
	# Let the eyes track the remaining angle at the pitch stops.
	eye.x = clampf(eye.x, -0.76, 0.57)
	var look := Basis.from_euler(eye)
	var settle := (1.0 - _carry) * (1.0 - reach)
	var shift := -upper.y * sink
	var collar: Vector3 = OperatorRig.REST[J.HEAD] + NECK
	if _falling:
		look = upper * look
	else:
		# Fit the jacket to the neck, preserving a small amount of stride
		# motion inside the head hit zone. Turn the spine about the waist
		# first, then absorb the remaining vertical travel at the belt.
		var target := HitZones.center(gait.drop) - at + look * NECK
		if lean != 0.0:
			target += HitZones.lean_offset(gait.drop, lean)
		var relaxed := upper * collar + shift
		var stride := (relaxed - target) * Vector3(0.22, 0.56, 0.22)
		stride += Vector3(0.018, -0.014, -0.003) * settle
		target += stride.limit_length(0.043)
		upper = Basis(Quaternion(relaxed.normalized(), target.normalized())) * upper
		shift = target - upper * collar
		# Limit extension to the same travel as the crouching jacket.
		shift.y = minf(shift.y, 0.094)
	var to_spine := upper.transposed()
	var to_hips := gait.pelvis.transposed()
	_spine_pose = Transform3D(to_hips * upper, to_hips * shift)
	at += shift
	var skull := upper * collar - look * NECK
	var axis := Basis.from_euler(_aim)
	var pivot: Vector3 = upper * OperatorRig.REST[J.ARMS]
	if not _falling:
		if kind == Weapons.Kind.PISTOL:
			pivot += axis * Vector3(0, 0.013, -0.104)
		if kind != Weapons.Kind.KNIFE and settle > 0:
			# Project the dominant eye onto the sight plane. Keep some
			# shoulder travel available for aiming uphill or over a ledge.
			var sight := OperatorRig.REAR_SIGHT if kind == Weapons.Kind.PISTOL else OperatorRig.OPTIC
			var offset := axis.transposed() * (skull + look * OperatorRig.EYE - pivot) - sight
			# Leave room behind the magnified eyepiece when looking up.
			offset.z = minf(0.0, offset.z - 0.154) if kind == Weapons.Kind.SNIPER else 0.0
			pivot += axis * offset.limit_length(0.101) * settle
	_head_pose = Transform3D(to_spine * look, to_spine * skull)
	_arm_pose = Transform3D(to_spine * axis, to_spine * pivot)
	if kind != _kind:
		_kind = kind
		carried.mesh = _equipment[kind]
		hand.position = OperatorRig.MUZZLE[kind]
	carried.transform = Transform3D(axis, at + pivot)
	_pose_support(kind, reload_t)


func _pose_support(kind: int, reload_t: float) -> void:
	var grasp := 0.0
	var shift := Vector3.ZERO
	if reload_t > 0.0:
		grasp = smoothstep(0.025, 0.214, reload_t) - smoothstep(0.64, 0.89, reload_t)
		shift = OperatorRig.MAGAZINE_PULL[kind] * FieldHand.exchange(reload_t)
	if shift != _magazine_shift:
		_magazine_shift = shift
		carried.set_instance_shader_parameter(&"magazine_shift", shift)
	_support_pose = _fold_arm(kind, grasp)


# The bolt and right forearm use the same local contact on the carried
# rifle. Move the glove clear of the trigger guard before approaching it.
func _pose_trigger() -> void:
	var motion := _cycle.motion(OperatorRig.BOLT_PIVOT)
	if motion != _bolt_pose:
		_bolt_pose = motion
		carried.set_instance_shader_parameter(&"bolt_turn", Vector2(motion.basis.x.x, motion.basis.x.y))
		carried.set_instance_shader_parameter(&"bolt_shift", motion.origin)
	var grip := OperatorRig.GRIP
	var pivot := OperatorRig.RIGHT_ELBOW
	var contact := grip.lerp(motion * OperatorRig.BOLT_KNOB, _cycle.hand)
	contact.x += sin(_cycle.hand * PI) * 0.039
	var turn := Basis(Quaternion(pivot.direction_to(grip), pivot.direction_to(contact)))
	_trigger_pose = Transform3D(turn, contact - turn * (grip - pivot))
	_trigger_dirty = true


func _fold_arm(kind: int, reach: float) -> Transform3D:
	if reach <= 0 and (kind == Weapons.Kind.RIFLE or kind == Weapons.Kind.SNIPER):
		return Transform3D(Basis.IDENTITY, OperatorRig.ELBOW)
	# Pivot the supporting glove around its contact on the gun. The
	# weighted sleeve absorbs the change of reach on the way to the mag.
	var angle := Vector3.ZERO
	var contact := OperatorRig.FOREND
	if kind == Weapons.Kind.PISTOL:
		angle = Vector3(1.36, 0.066, -0.71)
		contact = OperatorRig.GRIP + Vector3(-0.015, -0.010, -0.008)
	elif kind == Weapons.Kind.KNIFE:
		angle = Vector3(1.04, 0.54, -0.81)
		contact = Vector3(-0.117, -0.057, -0.537)
	if reach > 0:
		var foot: Vector3 = OperatorRig.FLOORPLATE[kind]
		angle = angle.lerp(OperatorRig.MAGAZINE_TURN[kind], reach)
		contact = contact.lerp(foot + OperatorRig.MAGAZINE_GRIP[kind], reach) + _magazine_shift
		contact.y -= 0.057 * sin(reach * PI)
	var turn := Basis.from_euler(angle)
	return Transform3D(turn, contact - turn * (OperatorRig.FOREND - OperatorRig.ELBOW))


# Analytic two-link IK. The middle joint shares half the bend, retaining
# volume through a deep crouch. The foot compensates for both leg rotations.
func _leg(i: int, target: Vector3, boot_basis: Basis, normal := Vector3.UP) -> void:
	var axis := target.normalized()
	var side := i * 2.0 - 1.0
	var outward := 0.053 + 0.34 * gait.drop
	var pole := Vector3(side * outward, 0, -1).slide(axis).normalized()
	var bend := acos(clampf(target.length() / (2.0 * SEGMENT), 0.0, 1.0))
	# The knee traces a circle around the hip-to-ankle axis. On grade or in
	# a deep squat rotate that circle outward enough to clear the kneepad.
	var hip_point := gait.pelvis.transposed() * gait.hips + Vector3.RIGHT * side * OperatorRig.HALF_WIDTH
	var center := normal.dot(hip_point + target * 0.5) + Tuning.RADIUS * (1.0 - normal.y)
	var radius := SEGMENT * sin(bend)
	if center + normal.dot(pole) * radius < 0.151 and not _falling:
		var projected := normal.slide(axis)
		var up := projected.normalized()
		var out := axis.cross(up)
		if out.x * side < 0:
			out = -out
		var k := clampf((0.151 - center) / maxf(0.001, radius * projected.length()), -1.0, 1.0)
		pole = up * k + out * sqrt(1.0 - k*k)
	var right := axis.cross(pole).normalized()
	var y := -(target * 0.5 + pole * radius).normalized()
	var thigh := Basis(right, y, right.cross(y))
	var boot := Basis(Vector3.RIGHT, 2.0 * bend) * thigh.transposed() * boot_basis
	set_bone_pose(J.THIGH_L + i, Transform3D(thigh, OperatorRig.REST[J.THIGH_L + i]))
	set_bone_pose_rotation(J.KNEE_L + i, Quaternion(Vector3.RIGHT, -bend))
	set_bone_pose_rotation(J.SHIN_L + i, Quaternion(Vector3.RIGHT, -2.0 * bend))
	set_bone_pose_rotation(J.FOOT_L + i, boot.get_rotation_quaternion())


func retire() -> void:
	_apply_skin()
	_falling = true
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
	_aim.x = lerpf(_exit_tilt, -0.57, fold)
	_pose_upper(Vector3(-0.25 * fold, 0, 0), 0.0, _kind)
	_apply_upper()
	for i in 2:
		_leg(i, Vector3(-0.07 if i == 0 else 0.12, OperatorGait.ANKLE - _pose_height,
			0.125 if i == 0 else 0.28), Basis.IDENTITY)
	if t >= 1.0:
		visible = false
		set_physics_process(false)
