class_name RunnerModel
extends Node3D

# Clockwork couriers share immutable outfits. Animation is local to the body,
# independently from the one capsule that decides every movement and contact.
const Wardrobe = preload("res://game/visual/courier_mesh.gd")
const SEGMENT := 0.373
const EXIT_TIME := 0.59
var torso: MeshInstance3D
var head: MeshInstance3D
var hand: Marker3D
var scarf: MeshInstance3D
var halo: MeshInstance3D
var motes: MeshInstance3D
var shade: MeshInstance3D
var thighs: Array[MeshInstance3D] = []
var shins: Array[MeshInstance3D] = []
var feet: Array[MeshInstance3D] = []
var arms: Array[MeshInstance3D] = []
var sleeves: Array[MeshInstance3D] = []
var stride := 0.0
var swing := 0.0
var drop := 0.0
var timer := 0.0
var _pose_height := 0.0


func _piece(parent: Node3D, label: String, mesh: ArrayMesh, at := Vector3.ZERO) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = mesh
	part.position = at
	part.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(part)
	return part


func build(team: int) -> void:
	set_physics_process(false)
	var outfit := Wardrobe.new().outfit(team)
	torso = _piece(self, "Coat", outfit.torso)
	head = _piece(torso, "Head", outfit.head, Vector3(0, 0.74, -0.018))
	scarf = _piece(torso, "Sash", outfit.scarf, Vector3(-0.126, 0.509, 0.189))
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var thigh := _piece(self, "Thigh%d" % i, outfit.thigh)
		thigh.position.x = side * 0.128
		var shin := _piece(thigh, "Shin", outfit.shin, Vector3.DOWN * SEGMENT)
		thighs.append(thigh)
		shins.append(shin)
		feet.append(_piece(shin, "Boot", outfit.foot, Vector3.DOWN * SEGMENT))
		var sleeve := _piece(torso, "UpperArm%d" % i, outfit.sleeve, Vector3(side * 0.274, 0.439, 0))
		sleeves.append(sleeve)
		arms.append(_piece(sleeve, "Glove", outfit.hand, Vector3(0, -0.252, 0)))
	hand = Marker3D.new()
	arms[1].add_child(hand)
	hand.position = Vector3(0, 0.072, -0.289)
	motes = _piece(self, "Salt", outfit.motes)
	halo = _piece(self, "Protection", outfit.protection)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shadow := MeshBatch.new()
	for i in 16:
		var a := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 16.0)
		var b := Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + 1) / 16.0)
		shadow.triangle(Vector3.ZERO, a * 0.372, b * 0.372, Color.WHITE)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color("47253051")
	shade = _piece(self, "Contact", shadow.mesh(material), Vector3.UP * 0.012)
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shade.scale.z = 0.75
	respawn(0.0)


func set_full_shadows(enabled: bool) -> void:
	# The low preset only draws the foot contact. Keep the same body meshes
	# and animation on both presets, independent of the shadow pass.
	var mode := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if enabled else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for part: MeshInstance3D in [torso, head, scarf] + thighs + shins + feet + sleeves + arms:
		part.cast_shadow = mode


func respawn(facing: float) -> void:
	set_physics_process(false)
	timer = 0.0
	stride = 0.0
	swing = 0.0
	drop = 0.0
	scale = Vector3.ONE
	visible = true
	motes.visible = false
	pose(0, false, facing, 0, false)


func pose(distance: float, low: bool, yaw: float, cooldown: int, shield: bool,
		pitch := 0.0, recharge := 0, airborne := false) -> void:
	rotation = Vector3(0, yaw, 0)
	stride = fmod(stride + distance * 2.87, TAU)
	swing = move_toward(swing, clampf(distance * 12.0, 0.0, 1.0), 0.116)
	drop = move_toward(drop, 1.0 if low else 0.0, 0.24)
	var travel := sin(stride) * swing
	var lift := absf(cos(stride)) * swing
	_pose_height = 0.805 - 0.40 * drop + lift * 0.028
	torso.position = Vector3(0, _pose_height, 0)
	torso.scale.y = 1.0 - 0.195 * drop
	torso.rotation = Vector3(-0.092 * drop - 0.058 * swing, travel * 0.092, -0.039 * travel)
	head.rotation.x = pitch * 0.64 - torso.rotation.x
	scarf.rotation = Vector3(-0.14 - swing * 0.68 - 0.12 * travel, 0, -0.23 * travel - 0.1)
	var pulse := 1.0 * cooldown / Tuning.INTERVAL
	var wind := sin(PI * recharge / Tuning.CHARGE)
	for i in 2:
		var signum := -1.0 if i == 0 else 1.0
		var move := signum * travel
		var y := maxf(0.0, signum * cos(stride)) * swing * 0.197
		_leg(i, (0.06 + 0.072 * drop) * signum + move * (0.262 - 0.125 * drop), y, airborne)
		sleeves[i].rotation = Vector3(0.576 - 0.364 * move - 0.164 * pulse, 0.0, signum * 0.072)
		arms[i].rotation.x = pitch * 0.483 - 0.415 + 0.23 * move + wind * 0.554
		arms[i].rotation.y = signum * (0.223 + 0.162 * wind)
	halo.visible = shield
	shade.visible = not airborne


# Solve a two-link leg against the ankle path, keeping each planted sole flat.
func _leg(i: int, reach: float, rise: float, airborne: bool) -> void:
	var down := _pose_height - 0.098 - rise
	if airborne:
		down -= 0.14 if i == 0 else 0.04
	var angle := atan2(-reach, down)
	var bend := acos(clampf(Vector2(reach, down).length() / (SEGMENT * 2.0), 0.0, 1.0))
	thighs[i].position.y = _pose_height
	thighs[i].rotation.x = angle + bend
	shins[i].rotation.x = -2.0 * bend
	feet[i].rotation.x = bend - angle + rise * 0.68


func retire() -> void:
	timer = 0.0
	halo.visible = false
	motes.visible = true
	motes.position = Vector3.UP * 0.82
	motes.scale = Vector3.ONE * 0.01
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	timer += delta
	var t := minf(timer / EXIT_TIME, 1.0)
	var fold := smoothstep(0.0, 0.72, t)
	_pose_height = lerpf(_pose_height, 0.30, fold)
	torso.position.y = _pose_height
	torso.rotation.x = -fold * 1.144
	head.rotation.x = -0.283 * fold
	for i in 2:
		_leg(i, 0.036 if i == 0 else 0.18, 0.0, false)
		sleeves[i].rotation.x = 0.426 * (1.0 - fold)
	_dissolve(t)
	if t >= 1.0:
		visible = false
		set_physics_process(false)


func _dissolve(t: float) -> void:
	# The last third collapses into a handful of salt motes without an alpha pass.
	var size := 1.0 - smoothstep(0.45, 1.0, t)
	scale = Vector3.ONE * maxf(0.004, size)
	motes.scale = Vector3.ONE * (0.025 + sin(t * PI) * 1.61)
	motes.position.y = 0.74 + t * 0.53
	motes.rotation.y = t * 2.51
