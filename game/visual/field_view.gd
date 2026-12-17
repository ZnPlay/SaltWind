class_name FieldView
extends Node3D

# All parts are camera children, scaled together to fit inside the player's
# collision radius. One set of nodes is shared by the entire loadout.
const FILES := ["unit", "sniper", "pistol", "blade"]
const HIP := [
	Vector3(0.116, -0.081, -0.232), Vector3(0.120, -0.088, -0.310),
	Vector3(0.115, -0.102, -0.339), Vector3(0.135, -0.080, -0.363)
]
const ANGLE := [
	Vector3(0.142, 0.255, -0.051), Vector3(0.148, 0.266, -0.042),
	Vector3(0.156, 0.242, -0.045), Vector3(-0.47, -0.10, 0.73)
]
const RAISED := [Vector3(0, 0, -0.221), Vector3(0, 0, -0.248), Vector3(0, 0, -0.348), Vector3.ZERO]
const MUZZLE := [
	Vector3(0, -0.068, -0.442), Vector3(0, -0.068, -0.537),
	Vector3(0, -0.030, -0.149), Vector3(0, 0.168, 0.029)
]
const SCALE := 0.416
var lens := MeshInstance3D.new()
var emitter := Marker3D.new()
var support := MeshInstance3D.new()
var magazine := MeshInstance3D.new()
var action := MeshInstance3D.new()
var primary := MeshInstance3D.new()
var flash := MeshInstance3D.new()
var kick := 0.0
var _bodies: Array[Mesh] = []
var _mags: Array[Mesh] = []
var _slides: Array[Mesh] = []
var _glove: Mesh
var _grip: Mesh
var _stride := 0.0
var _motion := 0.0
var _kind := -1
var _life := -1


func build(team: int) -> void:
	scale = Vector3.ONE * SCALE
	var key: String = Tuning.TEAM_CODES[team].to_lower()
	# Load at round entry so a first switch never reads the disk in combat.
	for label: String in FILES:
		_bodies.append(load("res://assets/kit/" + label + ".res"))
		if label != "blade":
			_mags.append(load("res://assets/kit/" + label + "_mag.res"))
			_slides.append(load("res://assets/kit/" + label + "_action.res"))
	support.mesh = load("res://assets/kit/" + key + "_support.res")
	_glove = load("res://assets/kit/" + key + "_primary.res")
	_grip = load("res://assets/kit/" + key + "_grip.res")
	_attach(lens, self, "Sight")
	_attach(support, lens, "Support")
	_attach(primary, lens, "Primary")
	_attach(magazine, lens, "Magazine")
	_attach(action, lens, "Action")
	lens.add_child(emitter)
	var plane := QuadMesh.new()
	var light := ShaderMaterial.new()
	light.shader = preload("res://game/visual/flash.gdshader")
	plane.size = Vector2.ONE * 0.129
	plane.material = light
	flash.mesh = plane
	_attach(flash, emitter, "Flash")
	flash.hide()
	_equip(Weapons.Kind.RIFLE)
	lens.position = HIP[0]


func _attach(part: MeshInstance3D, parent: Node3D, label: String) -> void:
	part.name = label
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	parent.add_child(part)


func _equip(kind: int) -> void:
	_kind = kind
	kick = 0.0
	lens.mesh = _bodies[kind]
	emitter.position = MUZZLE[kind]
	primary.mesh = _grip if kind == Weapons.Kind.KNIFE else _glove
	primary.position = Vector3.ZERO
	primary.rotation = Vector3.ZERO
	support.visible = kind != Weapons.Kind.KNIFE
	magazine.visible = support.visible
	action.visible = support.visible
	if support.visible:
		magazine.mesh = _mags[kind]
		action.mesh = _slides[kind]



func update_view(actor: SaltActor, aim: float, dt: float, progress := 0.0) -> void:
	var gear := actor.weapon
	if _life != actor.life or _kind != gear.kind:
		_life = actor.life
		_equip(gear.kind)
	var speed := Vector2(actor.velocity.x, actor.velocity.z).length()
	_motion = move_toward(_motion, clampf(speed / Tuning.SPEED, 0.0, 1.0), dt * 7.0)
	_stride = fmod(_stride + speed * dt * 2.87, TAU)
	var blade := _kind == Weapons.Kind.KNIFE
	var sniper := _kind == Weapons.Kind.SNIPER
	var pistol := _kind == Weapons.Kind.PISTOL
	lens.visible = not (sniper and aim >= 0.85)
	var raised := 0.0 if blade else aim
	var sway := _motion * (1.0 - raised)
	var step := Vector3(sin(_stride) * 0.006, sin(_stride * 2.0) * 0.0034, 0.0) * sway
	var task := smoothstep(0.0, 0.095, progress)
	var draw: float = float(gear.draw_left) / Weapons.DRAW[_kind]
	var lower := smoothstep(0.0, 1.0, draw)
	var angle: Vector3 = ANGLE[_kind]
	var held: Vector3 = HIP[_kind]
	lens.position = held.lerp(RAISED[_kind], raised) + step
	lens.rotation = angle * (1.0 - raised) + Vector3(0, 0, -sin(_stride) * 0.029 * sway)
	lens.position += Vector3(0.018, -0.145, 0.037) * maxf(task, lower)
	lens.rotation += Vector3(-0.38, -0.12, -0.22) * maxf(task, lower)
	if blade:
		_swing(gear)
		flash.hide()
		return
	var power := kick * (1.34 if sniper else 1.0)
	lens.position += Vector3(0, 0.004 * (1.0 - raised), 0.016) * power
	lens.rotation += Vector3(0.090 * power * (1.0 - 0.87 * raised), 0, -0.019 * power)
	flash.visible = kick >= 0.94
	if flash.visible:
		flash.rotation.z += 1.47
		flash.scale = Vector3.ONE * (0.69 if pistol else 1.0)
	var t := 0.0
	if gear.reload_left > 0:
		t = 1.0 - float(gear.reload_left) / Weapons.RELOAD[_kind]
	var rack := smoothstep(0.72, 0.82, t) - smoothstep(0.82, 0.87, t)
	# Keep the pistol slide open on the last round. Bolt travel follows
	# simulation time even when a low frame rate skips intermediate poses.
	var cycle := kick
	if sniper:
		var elapsed: int = Weapons.INTERVAL[_kind] - gear.cooldown
		cycle = smoothstep(13, 26, elapsed) - smoothstep(34, 47, elapsed)
		primary.position = Vector3(0.008, 0.020, 0.048) * cycle
	elif pistol and gear.ammo == 0 and t < 0.82:
		cycle = 1.0
	action.position = Vector3.BACK * maxf(rack, cycle) * (0.054 if sniper else 0.031)
	action.rotation.z = 0.57 * maxf(rack, cycle) if sniper else 0.0
	_reload_pose(t, task, rack, pistol)
	# Present the impulse once even when several physics ticks share a frame.
	kick = move_toward(kick, 0.0, dt * 11.0)


func _reload_pose(t: float, task: float, rack: float, pistol: bool) -> void:
	var tilt := smoothstep(0, 0.21, t) - smoothstep(0.81, 1, t)
	var reach := smoothstep(0.06, 0.21, t) - smoothstep(0.63, 0.76, t)
	var exchange := smoothstep(0.22, 0.43, t) - smoothstep(0.46, 0.64, t)
	var tap := smoothstep(0.68, 0.78, t) - smoothstep(0.85, 0.97, t)
	lens.position += Vector3(-0.007, 0.049, -0.017) * tilt
	lens.rotation += Vector3(0.185, 0.29, -0.78) * tilt
	var withdrawal := Vector3(0.0, -0.177, 0.035 if pistol else -0.016)
	magazine.visible = exchange < 0.99
	magazine.position = withdrawal * exchange
	var rest := Vector3(0.019, -0.012, 0.181) if pistol else Vector3(0.011, 0.004, -0.059)
	var grab := Vector3(0.012, -0.080, 0.196) if pistol else Vector3(0.009, -0.066, 0.087)
	support.position = rest.lerp(grab, reach) + withdrawal * exchange
	support.position += Vector3(-0.052, -0.026, 0.085) * sin(PI * reach)
	support.position = support.position.lerp(Vector3(0.008, 0.047, 0.222 + rack * 0.031), tap)
	support.position += Vector3(-0.095, 0.126, -0.010) * task
	support.rotation = Vector3(-0.026, -0.052, 0.125) * reach + Vector3(0.183, 0.13, -0.47) * task


func _swing(gear: Loadout) -> void:
	if gear.cooldown == 0:
		return
	var frame: int = Weapons.INTERVAL[_kind] - gear.cooldown
	var windup := smoothstep(0, 5, frame) - smoothstep(5, 9, frame)
	var cut := smoothstep(5, 12, frame) - smoothstep(12, 30, frame)
	lens.position += Vector3(0.059, 0.045, 0.033) * windup + Vector3(-0.233, -0.042, -0.076) * cut
	lens.rotation += Vector3(0.29, -0.34, -0.43) * windup + Vector3(-0.36, 0.23, 0.54) * cut
