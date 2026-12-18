class_name FieldView
extends Node3D

# All parts are camera children, scaled together to fit inside the player's
# collision radius. One set of nodes is shared by the entire loadout.
const FILES := ["unit", "sniper", "pistol", "blade"]
const HIP := [
	Vector3(0.116, -0.081, -0.232), Vector3(0.120, -0.088, -0.310),
	Vector3(0.115, -0.102, -0.339), Vector3(0.126, -0.059, -0.379)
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
const BUTTONS := [3, 2, 0, 4, 1, 5, 0, 3, 1]
var lens := MeshInstance3D.new()
var emitter := Marker3D.new()
var support := FieldHand.new()
var magazine := MeshInstance3D.new()
var action := MeshInstance3D.new()
var primary := FieldHand.new()
var terminal := MeshInstance3D.new()
var flash := MeshInstance3D.new()
var kick := 0.0
var _bodies: Array[Mesh] = []
var _mags: Array[Mesh] = []
var _slides: Array[Mesh] = []
var _key: String
var _quality := -1
var _task := 0.0
var _entry := 0.0
var _stride := 0.0
var _motion := 0.0
var _kind := -1
var _life := -1


func build(team: int, quality := 0) -> void:
	scale = Vector3.ONE * SCALE
	_key = Tuning.TEAM_CODES[team].to_lower()
	# Load at round entry so a first switch never reads the disk in combat.
	for label: String in FILES:
		_bodies.append(load("res://assets/kit/" + label + ".res"))
		if label != "blade":
			_mags.append(load("res://assets/kit/" + label + "_mag.res"))
			_slides.append(load("res://assets/kit/" + label + "_action.res"))
	terminal.mesh = load("res://assets/kit/terminal.res")
	terminal.hide()
	_attach(terminal, self, "Terminal")
	_attach(lens, self, "Sight")
	_attach(support, self, "Support")
	_attach(primary, self, "Primary")
	_attach(support.sleeve, self, "LeftSleeve")
	_attach(primary.sleeve, self, "RightSleeve")
	apply_quality(quality)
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


func apply_quality(quality: int) -> void:
	if quality != _quality:
		_quality = quality
		primary.fit(true, _key, quality)
		support.fit(false, _key, quality)
		if WorldLight.front_to_back():
			# Draw the opaque kit before the walls. Never reorder the additive flash.
			for part: Mesh in _bodies + _mags + _slides + [terminal.mesh, primary.mesh,
					support.mesh, primary.sleeve.mesh, support.sleeve.mesh]:
				part.surface_get_material(0).render_priority = -2


func _equip(kind: int) -> void:
	_kind = kind
	kick = 0.0
	lens.mesh = _bodies[kind]
	emitter.position = MUZZLE[kind]
	_task = 0.0
	_entry = 0.0
	magazine.visible = kind != Weapons.Kind.KNIFE
	action.visible = magazine.visible
	if magazine.visible:
		magazine.mesh = _mags[kind]
		action.mesh = _slides[kind]


func update_view(actor: SaltActor, aim: float, dt: float, progress := 0.0) -> void:
	var gear := actor.weapon
	if _life != actor.life or _kind != gear.kind:
		_life = actor.life
		_equip(gear.kind)
	var speed := Vector2(actor.velocity.x, actor.velocity.z).length()
	_motion = move_toward(_motion, clampf(speed / Tuning.SPEED, 0.0, 1.0), dt * 7.0)
	# Smooth the same heel-strike phase as the world model across render frames.
	_stride = wrapf(lerp_angle(_stride, actor.step_cycle * PI, minf(1.0, dt * 39.0)), 0.0, TAU)
	var blade := _kind == Weapons.Kind.KNIFE
	var sniper := _kind == Weapons.Kind.SNIPER
	var pistol := _kind == Weapons.Kind.PISTOL
	var raised := 0.0 if blade else aim
	var sway := _motion * (1.0 - raised)
	var step := Vector3(sin(_stride) * 0.006, sin(_stride * 2.0) * 0.0034, 0.0) * sway
	# The terminal swaps below the bottom edge of the view. Releasing
	# interact never delays a shot, sprint or ADS in the simulation.
	if progress > 0:
		_task = clampf(progress / 0.083, 0.0, 1.0)
		_entry = progress
	elif kick > 0.0 or raised > 0.0 or gear.busy() or dt == 0.0:
		_task = 0.0
	else:
		_task = move_toward(_task, 0, dt * 5.6)
	var scoped := sniper and aim >= 0.85
	terminal.visible = _task >= 0.5 and not scoped
	lens.visible = not scoped and not terminal.visible
	primary.show_arm(not scoped)
	support.show_arm(not scoped)
	var draw: float = float(gear.draw_left) / Weapons.DRAW[_kind]
	var lower := maxf(smoothstep(0.0, 1.0, draw), smoothstep(0.0, 0.5, _task))
	var angle: Vector3 = ANGLE[_kind]
	var held: Vector3 = HIP[_kind]
	lens.position = held.lerp(RAISED[_kind], raised) + step
	lens.rotation = angle * (1.0 - raised) + Vector3(0, 0, -sin(_stride) * 0.029 * sway)
	lens.position += Vector3(0.018, -0.238, 0.037) * lower
	lens.rotation += Vector3(-0.47, -0.12, -0.22) * lower
	if terminal.visible:
		_use_device(_entry)
		return
	if blade:
		_swing(gear)
		flash.hide()
		primary.pose(lens.transform * Transform3D(Basis(Vector3.UP, 1.62), Vector3(0.008, -0.124, 0.029)), FieldHand.HANDLE)
		var guard := Vector3(-0.169, -0.184 - 0.19 * lower, -0.298) + step
		guard.y -= 0.069 * sin(PI * gear.cooldown / Weapons.INTERVAL[_kind])
		support.pose(Transform3D(Basis.from_euler(Vector3(0.19, -0.57, -0.18)), guard), FieldHand.RELAX * 0.55)
		return
	var power := kick * (1.34 if sniper else 1.0)
	lens.position += Vector3(0, 0.004 * (1.0 - raised), 0.016) * power
	lens.rotation += Vector3(0.090 * power * (1.0 - 0.87 * raised), 0, -0.019 * power)
	flash.visible = kick >= 0.94
	if flash.visible:
		flash.rotation.z += 1.47
		flash.scale = Vector3.ONE * (0.69 if pistol else 1.0)
	# Looking through the scope hides both hands and the bolt. The muzzle still follows
	# the interpolated lens, and drawing the hands again uses the live cooldown.
	if scoped and gear.reload_left == 0:
		kick = move_toward(kick, 0.0, dt * 11.0)
		return
	var t := 0.0
	if gear.reload_left > 0:
		t = 1.0 - float(gear.reload_left) / Weapons.RELOAD[_kind]
	var rack := smoothstep(0.73, 0.81, t) - smoothstep(0.81, 0.87, t)
	var cycle := kick
	var bolt_hand := 0.0
	if sniper:
		var elapsed: int = Weapons.INTERVAL[_kind] - gear.cooldown
		cycle = smoothstep(13, 26, elapsed) - smoothstep(34, 47, elapsed)
		bolt_hand = smoothstep(5, 14, elapsed) - smoothstep(47, 57, elapsed)
		if gear.reload_left > 0:
			cycle = 0.0
			bolt_hand = smoothstep(0.65, 0.74, t) - smoothstep(0.87, 0.95, t)
	elif pistol and gear.ammo == 0 and t < 0.82:
		cycle = 1.0
	action.position = Vector3.BACK * maxf(rack, cycle) * (0.054 if sniper else 0.031)
	action.rotation.z = 0.57 * maxf(rack, cycle) if sniper else 0.0
	_reload_pose(t, pistol, sniper)
	_firing_hand(pistol, bolt_hand)
	# Present the impulse once even when several physics ticks share a frame.
	kick = move_toward(kick, 0.0, dt * 11.0)


func _firing_hand(pistol: bool, bolt_hand: float) -> void:
	var grip := Vector3(0, -0.117, 0.043) if pistol else Vector3(0, -0.145, 0.048)
	var hold := Transform3D(Basis(Vector3.RIGHT, -0.26), grip)
	var shape := FieldHand.SQUEEZE * kick
	if bolt_hand > 0:
		var bolt := action.transform * Vector3(0.066, -0.085, 0.064)
		hold = hold.interpolate_with(Transform3D(Basis(Vector3.BACK, -0.41), bolt), bolt_hand)
		hold.origin.x += sin(PI * bolt_hand) * 0.032
		shape = shape.lerp(FieldHand.HANDLE, bolt_hand)
	primary.pose(lens.transform * hold, shape)


func _reload_pose(t: float, pistol: bool, sniper: bool) -> void:
	var rest := Transform3D(Basis(Vector3.UP, Vector3.FORWARD, Vector3.LEFT), Vector3(0, -0.068, -0.210))
	if pistol:
		# Wrap the support palm over the curled fingers of the firing hand.
		rest = Transform3D(Basis.from_euler(Vector3(-0.20, -0.15, 0.13)), Vector3(0, -0.126, 0.035))
	var neutral := FieldHand.BRACE if pistol else Vector4.ZERO
	if t == 0.0:
		# Also restore a magazine left partway out by an interrupted reload.
		if magazine.position != Vector3.ZERO:
			magazine.position = Vector3.ZERO
		support.pose(lens.transform * rest, neutral)
		return
	var tilt := smoothstep(0, 0.21, t) - smoothstep(0.81, 1, t)
	var exchange := smoothstep(0.22, 0.43, t) - smoothstep(0.46, 0.64, t)
	lens.position += Vector3(-0.007, 0.059, -0.039) * tilt
	lens.rotation += Vector3(0.185, 0.29, -0.73) * tilt
	# Extend both arms as the support hand reaches the charging handle.
	# Keeping the wrists clear of the eye avoids near-field foreshortening.
	if not sniper:
		var reach_back := smoothstep(0.58, 0.74, t) - smoothstep(0.84, 0.97, t)
		lens.position.z -= (0.032 if pistol else 0.076) * reach_back
	var out := smoothstep(0.42, 1.0, exchange)
	# Pull straight down before sweeping the old magazine out of frame.
	var pull := Vector3(0, -0.175, 0.044 if pistol else -0.021)
	magazine.position = pull * exchange + Vector3(-0.094, -0.171, 0.148) * out
	var bottom := Vector3(0, -0.163 if sniper else -0.191, -0.078 if sniper else -0.067)
	var grab := Transform3D(Basis(Vector3.RIGHT, -0.26 if pistol else 0.115),
		(Vector3(0, -0.213, 0.069) if pistol else bottom) + magazine.position)
	var reach := smoothstep(0.04, 0.21, t)
	var pose := rest.interpolate_with(grab, reach)
	var shape := neutral.lerp(FieldHand.MAGAZINE, reach)
	var arc := sin(PI * reach)
	if t > 0.64:
		if sniper:
			var back := smoothstep(0.64, 0.78, t)
			pose = grab.interpolate_with(rest, back)
			shape = FieldHand.MAGAZINE.lerp(neutral, back)
			arc = sin(PI * back)
		else:
			var take := smoothstep(0.64, 0.76, t)
			var back := smoothstep(0.85, 0.98, t)
			var thumb := Vector3(-0.016, -0.030, 0.044) if pistol else Vector3(-0.029, -0.051, 0.090)
			var lever := Transform3D(Basis(Vector3.BACK, -0.19), thumb + action.position)
			pose = grab.interpolate_with(lever, take).interpolate_with(rest, back)
			shape = FieldHand.MAGAZINE.lerp(neutral, back)
			var lift := sin(PI * take)
			arc = lift + sin(PI * back)
			if not pistol:
				# Clear the trigger hand before reaching back for the handle.
				pose.origin.z -= lift * 0.068
	pose.origin += Vector3(-0.084 if pistol else -0.068, -0.019, 0.035) * arc
	shape = shape.lerp(FieldHand.RELAX, 0.93 * arc)
	support.pose(lens.transform * pose, shape)


func _use_device(progress: float) -> void:
	var travel := 1.0 - smoothstep(0.5, 1.0, _task)
	var at := Vector3(-0.041, -0.136 - 0.30 * travel, -0.342)
	var entry := clampf((progress - 0.08) / 0.92, 0.0, 1.0) * BUTTONS.size()
	var current := mini(floori(entry), BUTTONS.size() - 1)
	var tap := entry - current
	terminal.transform = Transform3D(Basis.from_euler(Vector3(-0.42, 0.26, -0.12)), at)
	support.pose(terminal.transform.translated_local(Vector3(-0.009, -0.019, 0)), FieldHand.DEVICE)
	# Move between keys with a lifted finger, then bring the pad into contact.
	var finger := Basis.from_euler(Vector3(0.50, 0.94, -0.24))
	var from := _key_center(BUTTONS[maxi(0, current - 1)])
	var key := from.lerp(_key_center(BUTTONS[current]), smoothstep(0.0, 0.45, tap))
	key.z += 0.030 * (1.0 - smoothstep(0.37, 0.64, tap) + smoothstep(0.72, 1.0, tap))
	var wrist := Transform3D(finger, key - finger * FieldHand.TIP)
	primary.pose(terminal.transform * wrist, FieldHand.POINT)


func _key_center(index: int) -> Vector3:
	return Vector3((index % 3 - 1) * 0.018, -0.012 if index < 3 else -0.032, 0.026)


func _swing(gear: Loadout) -> void:
	if gear.cooldown == 0:
		return
	var frame: int = Weapons.INTERVAL[_kind] - gear.cooldown
	var windup := smoothstep(0, 5, frame) - smoothstep(5, 9, frame)
	var cut := smoothstep(5, 12, frame) - smoothstep(12, 30, frame)
	lens.position += Vector3(0.059, 0.045, 0.033) * windup + Vector3(-0.233, -0.042, -0.076) * cut
	lens.rotation += Vector3(0.29, -0.34, -0.43) * windup + Vector3(-0.36, 0.23, 0.54) * cut
