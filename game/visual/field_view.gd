class_name FieldView
extends Node3D

# All parts are camera children, scaled together to fit inside the player's
# collision radius. One set of nodes is shared by the entire loadout.
const FILES := ["unit", "sniper", "pistol", "blade"]
const HIP := [
	Vector3(0.124, -0.101, -0.222), Vector3(0.137, -0.108, -0.280),
	Vector3(0.101, -0.075, -0.364), Vector3(0.176, -0.105, -0.427)
]
const ANGLE := [
	Vector3(0.127, 0.224, -0.022), Vector3(0.137, 0.232, -0.020),
	Vector3(0.112, 0.204, -0.036), Vector3(-0.35, -0.155, 0.404)
]
const RAISED := [Vector3(0, 0, -0.221), Vector3(0, 0, -0.248), Vector3(0, 0, -0.348), Vector3.ZERO]
const MUZZLE := [
	Vector3(0, -0.068, -0.442), Vector3(0, -0.068, -0.537),
	Vector3(0, -0.030, -0.149), Vector3(0, 0.168, 0.029)
]
const SCALE := 0.416
# Preserve the stock's rearward travel and roll independently of muzzle rise.
const KICK_BACK := [1.25, 1.2, 1.125, 0.0]
const BUTTONS := [3, 2, 0, 4, 1, 5, 0, 3, 1]
var lens := MeshInstance3D.new()
var glass := MeshInstance3D.new()
var emitter := Marker3D.new()
var support := FieldHand.new()
var magazine := MeshInstance3D.new()
var action := MeshInstance3D.new()
var casing := MeshInstance3D.new()
var _cycle := RifleBolt.new()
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
var _run := 0.0
var _retrieve := 0.0
var _kind := -1
var _life := -1
var _selection := 0.0
var _knife_stowed := false
var _lean := 0.0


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
	var pane := QuadMesh.new()
	var coating := ShaderMaterial.new()
	coating.shader = preload("res://game/visual/reflex.gdshader")
	pane.size = Vector2(0.061, 0.047)
	pane.material = coating
	glass.mesh = pane
	glass.position.z = -0.009
	_attach(glass, lens, "ReflexGlass")
	_attach(support, self, "Support")
	_attach(primary, self, "Primary")
	_attach(support.sleeve, self, "LeftSleeve")
	_attach(primary.sleeve, self, "RightSleeve")
	apply_quality(quality)
	_attach(magazine, lens, "Magazine")
	_attach(action, lens, "Action")
	casing.mesh = preload("res://assets/kit/casing.res")
	casing.hide()
	_attach(casing, lens, "SpentCase")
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
		glass.visible = quality > 0 and _kind == Weapons.Kind.RIFLE
		primary.fit(true, _key, quality)
		support.fit(false, _key, quality)
		if WorldLight.front_to_back():
			# Draw the opaque kit before the walls. Never reorder the additive flash.
			for part: Mesh in _bodies + _mags + _slides + [terminal.mesh, primary.mesh,
					support.mesh, primary.sleeve.mesh, support.sleeve.mesh]:
				part.surface_get_material(0).render_priority = -2


func _equip(kind: int) -> void:
	_kind = kind
	glass.visible = _quality > 0 and kind == Weapons.Kind.RIFLE
	kick = 0.0
	lens.mesh = _bodies[kind]
	emitter.position = MUZZLE[kind]
	_task = 0.0
	_entry = 0.0
	_run = 0.0
	_retrieve = 0.0
	casing.hide()
	magazine.visible = kind != Weapons.Kind.KNIFE
	action.visible = magazine.visible
	if magazine.visible:
		magazine.mesh = _mags[kind]
		action.mesh = _slides[kind]
		action.transform = Transform3D.IDENTITY


# Ready-room selection commits immediately in the simulation. Lower the
# outgoing model with both hands, change it below frame, then raise the new
# one. Re-selecting mid-motion simply reverses the current travel.
func _select_primary(actor: SaltActor, dt: float, choosing: bool) -> void:
	var kind := actor.weapon.kind
	if not choosing or _life != actor.life:
		_selection = 1.0 if choosing else 0.0
		if _life != actor.life or _kind != kind:
			_life = actor.life
			_equip(kind)
	elif _kind != kind:
		_selection = move_toward(_selection, 1.0, dt / 0.16)
		if _selection == 1.0:
			_equip(kind)
	else:
		_selection = move_toward(_selection, 0.0, dt / 0.22)


func update_view(actor: SaltActor, aim: float, dt: float, progress := 0.0, collecting := false,
		choosing := false) -> void:
	var gear := actor.weapon
	# Cant the rig around the sight. Uniform scaling about the camera keeps
	# its projection unchanged as the clearance shrinks near the edge of cover.
	var tilt := actor.rendered_lean()
	if tilt != _lean:
		_lean = tilt
		var clearance := maxf(SaltActor.PEEK_RADIUS, Tuning.RADIUS - absf(tilt) * HitZones.REACH)
		basis = Basis(Vector3.BACK, -tilt * deg_to_rad(5.0)).scaled(Vector3.ONE * SCALE * clearance / Tuning.RADIUS)
	if _life != actor.life or dt == 0.0:
		_motion = 0.0
		_stride = actor.step_cycle * PI
		_run = 0.0
		_retrieve = 0.0
	_select_primary(actor, dt, choosing)
	var speed := Vector2(actor.velocity.x, actor.velocity.z).length()
	_motion = move_toward(_motion, clampf(speed / Tuning.SPEED, 0.0, 1.0), dt * 7.0)
	# Smooth the same heel-strike phase as the world model across render frames.
	_stride = wrapf(lerp_angle(_stride, actor.step_cycle * PI, minf(1.0, dt * 39.0)), 0.0, TAU)
	var blade := _kind == Weapons.Kind.KNIFE
	if blade:
		# A slash uses the melee clock. Discard the shared contact impulse
		# so it cannot suppress sprint and retrieval after the strike.
		kick = 0.0
		# A cancelled slash still has a cooldown. Drawing the knife again
		# must not replay its follow-through.
		if gear.cooldown == 0 or gear.slash_left > 0:
			_knife_stowed = false
		elif gear.draw_left > 0:
			_knife_stowed = true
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
	var scoped := sniper and aim >= Weapons.SCOPE_ENTER
	terminal.visible = _task >= 0.5 and not scoped
	lens.visible = not scoped and not terminal.visible
	primary.show_arm(not scoped)
	support.show_arm(not scoped)
	var draw: float = float(gear.draw_left) / Weapons.DRAW[_kind]
	# Catch the gun before presenting a shot. ADS, a reload or a stop
	# otherwise blend out of the carry while the simulation stays responsive.
	var running := actor.sprinting and not (kick > 0.0 or collecting or progress > 0.0 or gear.busy())
	_run = move_toward(_run, float(running), dt * (5.5 if running else 9.5))
	_retrieve = move_toward(_retrieve, float(collecting), dt * 6.0)
	if kick > 0.0:
		_run = 0.0
		_retrieve = 0.0
	var carry := smoothstep(0.0, 1.0, _run) * (1.0 - raised)
	draw = maxf(draw, _selection)
	draw = maxf(draw, _retrieve * 0.4 * (1.0 - raised))
	var lower := maxf(smoothstep(0.0, 1.0, draw), smoothstep(0.0, 0.5, _task))
	var angle: Vector3 = ANGLE[_kind]
	var held: Vector3 = HIP[_kind]
	lens.position = held.lerp(RAISED[_kind], raised) + step
	lens.rotation = angle * (1.0 - raised) + Vector3(0, 0, -sin(_stride) * 0.029 * sway)
	if carry > 0.0:
		_carry(carry, blade, pistol)
	lens.position += Vector3(0.018, -0.238, 0.037) * lower
	lens.rotation += Vector3(-0.47, -0.12, -0.22) * lower
	if _selection > 0.0:
		# Keep the longer barrel and scope out of sight at the exchange.
		lens.position += Vector3(-0.054, -0.21, 0.025) * lower
		lens.rotation.x -= 0.24 * lower
	if terminal.visible:
		_use_device(_entry)
		return
	if blade:
		flash.hide()
		_knife_pose(gear, step, carry, lower)
		return
	var power := kick * (1.53 if sniper else (1.0 if pistol else 1.15))
	var rise: float = power * Weapons.RISE_SCALE[_kind]
	var back: float = power * KICK_BACK[_kind]
	lens.position += Vector3(0, 0.004 * rise * (1.0 - raised), 0.016 * back)
	lens.rotation += Vector3(0.090 * rise * (1.0 - 0.87 * raised), 0, -0.019 * back)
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
	var rack := smoothstep(0.749, 0.81, t) - smoothstep(0.81, 0.87, t)
	var bolt_hand := 0.0
	if sniper:
		bolt_hand = _bolt(gear, t)
	else:
		var slide := 1.0 if pistol and gear.ammo == 0 and t < 0.82 else maxf(rack, kick)
		if slide > 0.0 or action.position != Vector3.ZERO:
			action.position = Vector3.BACK * slide * 0.031
	_reload_pose(t, pistol, sniper)
	_firing_hand(pistol, bolt_hand, t, carry)
	# Present the impulse once even when several physics ticks share a frame.
	kick = move_toward(kick, 0.0, dt * 11.0)


# Unlock around the bore, pull straight back, chamber, then lock. The hand
# tracks the knob in receiver space even while the rifle rolls on the shoulder.
func _bolt(gear: Loadout, t: float) -> float:
	var tick := gear.bolt_tick()
	_cycle.sample(tick, t)
	if _cycle.cant > 0:
		lens.position += Vector3(-0.140, 0.047, -0.062 + _cycle.pull * 0.012) * _cycle.cant
		lens.rotation += Vector3(-0.118 + _cycle.pull * 0.029, -0.350, 0.30) * _cycle.cant
	# One pooled case, ejected only on extraction after a shot. The clock
	# is the same as the bolt's, so it stops on pause and never spawns twice.
	casing.visible = tick >= 23 and tick < 41
	if casing.visible:
		var age := (tick - 23) / float(Tuning.HZ)
		casing.position = Vector3(0.037, -0.061, -0.035) + Vector3(2.48, 1.04, 0.30) * age
		casing.position.y -= 4.9 * age * age
		casing.rotation = Vector3(-1.51 + 31.0 * age, 20.0 * age, -5.0 * age)
	if _cycle.lift > 0.0 or action.transform != Transform3D.IDENTITY:
		action.transform = _cycle.motion(Vector3(0, -0.062, 0))
	return _cycle.hand


func _carry(weight: float, blade: bool, pistol: bool) -> void:
	# Rotate the whole assembly around the shoulder. The elbow follows
	# each wrist, so the front hand never drifts independently of the rail.
	var swing := cos(_stride)
	var settle := -cos(_stride * 2.0 - 0.55)
	var chest := sin(_stride - 0.37)
	if blade:
		lens.position += Vector3(0.006, -0.013 - 0.026 * swing, 0.052 * swing) * weight
		lens.rotation += Vector3(-0.12 * swing, -0.17, 0.12 * chest) * weight
		return
	var tuck := Vector3(0.037, -0.041, -0.054)
	var turn := Vector3(-0.20, 0.62, -0.37)
	if pistol:
		tuck = Vector3(0.014, -0.063, 0.055)
		turn = Vector3(-0.28, 0.32, -0.27)
	lens.position += (tuck + Vector3(0.012 * chest, 0.011 * settle, 0.014 * swing)) * weight
	lens.rotation += (turn + Vector3(0.035 * settle, -0.061 * swing, 0.048 * chest)) * weight


func _firing_hand(pistol: bool, bolt_hand: float, t: float, carry: float) -> void:
	var grip := FieldHand.SIDEARM_GRIP if pistol else FieldHand.LONG_GRIP
	var hold := Transform3D(Basis(Vector3.RIGHT, -0.26), grip)
	var shape := FieldHand.SQUEEZE * kick + FieldHand.POINT * carry
	# Keep the index on the frame while changing magazines. This leaves
	# clearance for the support thumb even on the sniper's short well.
	if t > 0.0:
		var lift := smoothstep(0.02, 0.17, t) - smoothstep(0.82, 0.985, t)
		shape = shape.lerp(FieldHand.POINT, lift)
	if bolt_hand > 0:
		var knob := action.transform * Vector3(0.066, -0.085, 0.064)
		var turn := Basis.from_euler(Vector3(0.24, 0.18, -0.42 + action.basis.x.y * 0.54))
		var pinch := Transform3D(turn, knob - turn * FieldHand.BOLT_CENTER)
		hold = hold.interpolate_with(pinch, bolt_hand)
		hold.origin.x += sin(PI * bolt_hand) * 0.040
		shape = shape.lerp(FieldHand.CYCLE, bolt_hand)
	primary.pose(lens.transform * hold, shape)


func _rest(pistol: bool, sniper: bool) -> Transform3D:
	if pistol:
		# Wrap the support palm over the curled fingers of the firing hand.
		return Transform3D(Basis.from_euler(Vector3(-0.20, -0.15, 0.13)), Vector3(-0.0015, -0.139, 0.0359))
	# Roll the support wrist out, keeping the thumb on the near flat.
	var wrap := Basis(Vector3.UP, Vector3.FORWARD, Vector3.LEFT)
	var roll := Basis(Vector3.BACK, -0.405)
	return Transform3D(roll * wrap, Vector3(0, -0.068, -0.176 if sniper else -0.161))


func _reload_pose(t: float, pistol: bool, sniper: bool) -> void:
	if t == 0.0:
		# Also restore a magazine left partway out by an interrupted reload.
		if magazine.position != Vector3.ZERO:
			magazine.position = Vector3.ZERO
		support.pose(lens.transform * _rest(pistol, sniper), FieldHand.BRACE if pistol else Vector4.ZERO)
		return
	var settle := smoothstep(0.64, 0.92, t) if sniper else smoothstep(0.81, 1.0, t)
	var tilt := smoothstep(0.0, 0.21, t) - settle
	var exchange := FieldHand.exchange(t)
	lens.position += Vector3(-0.007, 0.054, -0.051) * tilt
	lens.rotation += Vector3(0.125, 0.20, -0.57) * tilt
	# Extend the rifle to reach its rear handle. Draw the shorter pistol
	# in and roll its slide into the support palm, keeping both elbows down.
	if not sniper:
		var reach_back := smoothstep(0.58, 0.74, t) - smoothstep(0.84, 0.97, t)
		lens.position.z += (0.022 if pistol else -0.117) * reach_back
		if pistol:
			lens.rotation.z += 1.32 * reach_back
	var out := smoothstep(0.42, 1.0, exchange)
	# Pull straight down before sweeping the old magazine out of frame.
	var pull := Vector3(0, -0.175, 0.044 if pistol else -0.021)
	magazine.position = pull * exchange + Vector3(-0.094, -0.171, 0.148) * out
	var rest := _rest(pistol, sniper)
	var neutral := FieldHand.BRACE if pistol else Vector4.ZERO
	# Grasp the exposed section of each magazine. The short pistol base
	# sits between thumb and forefinger, not in a full-width rifle grip.
	var grip := FieldHand.MAGAZINE
	var grab := Transform3D(Basis(Vector3.RIGHT, 0.115), Vector3(0, -0.191, -0.067))
	if pistol:
		grip = FieldHand.FLOORPLATE
		grab = Transform3D(Basis(Vector3.RIGHT, 0.095), Vector3(0.001, -0.234, 0.0575))
	elif sniper:
		grab.origin = Vector3(0, -0.180, -0.0669)
	grab.origin += magazine.position
	var reach := smoothstep(0.025, 0.214, t)
	var pose := rest.interpolate_with(grab, reach)
	var shape := neutral.lerp(grip, reach)
	var arc := sin(PI * reach)
	var rail_release := reach
	if t > 0.64:
		if sniper:
			var back := smoothstep(0.64, 0.72, t)
			pose = grab.interpolate_with(rest, back)
			shape = grip.lerp(neutral, back)
			arc = sin(PI * back)
			rail_release = 1.0 - back
		else:
			var take := smoothstep(0.64, 0.749, t)
			var back := smoothstep(0.85, 0.988, t)
			# The AR tab is pulled by the index and middle fingers. The
			# pistol is held across the slide, thumb on the near side.
			var lever := Transform3D(Basis.from_euler(Vector3(0.32, 0.52, -0.16)),
				Vector3(-0.0583, -0.0805, 0.0974))
			var hook := FieldHand.LATCH
			if pistol:
				var turn := Basis.from_euler(Vector3(0.494, 0.019, 0.036))
				var over := turn * Basis(Vector3.DOWN, Vector3.BACK, Vector3.LEFT)
				var wrist := Vector3(0.0024, -0.0163, -0.0014)
				lever = Transform3D(over, wrist)
				hook = FieldHand.DEVICE
			lever.origin += action.position
			pose = grab.interpolate_with(lever, take).interpolate_with(rest, back)
			shape = grip.lerp(hook, take).lerp(neutral, back)
			var lift := sin(PI * take)
			var release := sin(PI * back)
			arc = lift + release
			rail_release = 1.0 - back
			if pistol:
				# Sweep over the frame, then rejoin below the trigger.
				var above := take * take * lift + (1.0 - back) * (1.0 - back) * release
				pose.origin.y += (0.13 * take - 0.024) * lift + (0.068 - 0.123 * back) * release
				pose.origin += Vector3(0.113, 0.131, 0.0) * above
				# Lead with the support thumb outside the firing thumb.
				pose.origin += Vector3(-0.062, 0, -0.108) * back * back * release
			else:
				# Clear the trigger hand on the way back and the magazine on return.
				pose.origin.z -= lift * 0.068 + release * 0.030
	pose.origin += Vector3(-0.120 if pistol else -0.073, -0.028, 0.015) * arc
	if not pistol:
		# Unhook the fingertips vertically before moving sideways. Reverse
		# this curve on the way back to avoid sweeping through the fore-end.
		var clear := sin(PI * rail_release) * (1.0 - rail_release)
		pose.origin += Vector3(0.065, -0.095, -0.025) * clear
		if sniper or t <= 0.64:
			# Allow less travel past the wider rifle magazine.
			var seat := rail_release * rail_release * arc
			pose.origin.z += (0.026 if sniper else 0.021) * seat
			pose.basis = pose.basis.rotated(Vector3.RIGHT, 0.48 * seat)
	shape = shape.lerp(FieldHand.RELAX, 0.84 * arc)
	support.pose(lens.transform * pose, shape)


func _use_device(progress: float) -> void:
	var travel := 1.0 - smoothstep(0.5, 1.0, _task)
	var at := Vector3(-0.033, -0.120 - 0.30 * travel, -0.383)
	var entry := clampf((progress - 0.08) / 0.92, 0.0, 1.0) * BUTTONS.size()
	var current := mini(floori(entry), BUTTONS.size() - 1)
	var tap := entry - current
	terminal.transform = Transform3D(Basis.from_euler(Vector3(-0.24, 0.16, -0.09)), at)
	support.pose(terminal.transform.translated_local(Vector3(-0.009, -0.019, 0)), FieldHand.DEVICE)
	# Aim the pad at each key. The finger flexes on lift, so the wrist
	# travels much less than the fingertip between presses.
	var from := _key_center(BUTTONS[maxi(0, current - 1)])
	var key := from.lerp(_key_center(BUTTONS[current]), smoothstep(0.0, 0.45, tap))
	var lift := 1.0 - smoothstep(0.34, 0.64, tap) + smoothstep(0.72, 1.0, tap)
	# Pivot about the middle of the keypad. Offset the wrist rotation
	# against the key travel, leaving the index to do most of the lift.
	var row := key.y + 0.022
	var finger := Basis.from_euler(Vector3(
		0.292 + 2.4 * key.x + 4.55 * row + 0.020 * lift,
		0.92 - 4.8 * key.x + 0.5 * row + 0.042 * lift, 0.17))
	key.z += 0.008 * lift
	var wrist := Transform3D(finger, key - finger * FieldHand.TIP)
	primary.pose(terminal.transform * wrist, FieldHand.POINT * (1.0 - 0.105 * lift))


func _key_center(index: int) -> Vector3:
	return Vector3((index % 3 - 1) * 0.018, -0.012 if index < 3 else -0.032, 0.0221)


func _knife_pose(gear: Loadout, step: Vector3, carry: float, lower: float) -> void:
	# Keep the handle fixed inside the fist through the draw and follow-through.
	# The right arm crosses the reticle on the simulation's contact tick.
	lens.position.y -= 0.145 * lower
	lens.rotation.x -= 0.09 * lower
	var tuck := 0.0
	if gear.cooldown > 0 and not _knife_stowed:
		var frame: int = Weapons.INTERVAL[_kind] - gear.cooldown
		var contact := Weapons.SLASH_CONTACT
		var windup := smoothstep(0, 4, frame) - smoothstep(4, contact, frame)
		var cut := smoothstep(4, contact + 4, frame) - smoothstep(contact + 4, 30, frame)
		tuck = smoothstep(0, contact, frame) - smoothstep(14, 31, frame)
		lens.position += Vector3(0.039, 0.044, 0.017) * windup + Vector3(-0.279, 0.025, -0.087) * cut
		lens.rotation += Vector3(0.16, 0.07, -0.39) * windup + Vector3(0.14, -0.22, 0.39) * cut
	var grip := Transform3D(Basis(Vector3.UP, 1.34), Vector3(0.008, -0.131, 0.029))
	primary.pose(lens.transform * grip, FieldHand.HANDLE)

	# Lead with the knuckles, wrist in line with the forearm. The fingers
	# close before the strike and stay folded while pumping the arm.
	var swing := cos(_stride) * carry
	var guard := Vector3(-0.222, -0.198, -0.414) + step
	guard += Vector3(0.006, -0.006, 0.012) * carry + Vector3(0.018, 0.029, -0.052) * swing
	guard += Vector3(-0.036, -0.049, 0.033) * tuck
	guard = guard.lerp(Vector3(-0.202, -0.377, -0.291), lower)
	var cover := Vector3(0.28, -0.608, 0.062) + Vector3(0.087, -0.06, 0.038) * swing
	cover += Vector3(0.085, 0.04, -0.073) * tuck
	var loosen := 0.09 * (1.0 - tuck) * (1.0 - carry)
	support.pose(Transform3D(Basis.from_euler(cover), guard), FieldHand.RELAX * loosen, 1.0 - loosen)
