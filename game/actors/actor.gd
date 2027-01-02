class_name SaltActor
extends CharacterBody3D

const FLOOR_CLEARANCE := 0.008
const LEAN_TICKS := 10
const PEEK_RADIUS := 0.24

var actor_id: int
var team: int
var callsign: String
var life := 0
var hp := 0
var weapon := Loadout.new()
var shot_seed := 0
var protection := 0
var crouched := false
var eye_height := Tuning.EYE
var _previous_eye := Tuning.EYE
var _stance_step := 0
var lean := 0.0
var _lean_step := 0
var _previous_lean := 0.0
var _offset := Vector3.ZERO
var _previous_offset := Vector3.ZERO
var _peek: PhysicsShapeQueryParameters3D
var yaw := 0.0
var pitch := 0.0
var shape: CollisionShape3D
var zones: HitZones
var model: RunnerModel
var last_safe := Vector3.ZERO
var step_cycle := Stride.START
var stepped := false
var sprinting := false
var carrying_hostage := false
var landed := false
var _stride_speed := Tuning.SPEED
var _headroom: PhysicsShapeQueryParameters3D
var _clearance: PhysicsShapeQueryParameters3D


func configure(id: int, side: int, title: String, render_body: bool, quality := 0) -> void:
	actor_id = id
	team = side
	callsign = title
	name = "Actor%d" % id
	floor_snap_length = 0.14
	floor_stop_on_slope = true
	safe_margin = 0.002
	var capsule := CapsuleShape3D.new()
	capsule.radius = Tuning.RADIUS
	capsule.height = Tuning.STAND
	shape = CollisionShape3D.new()
	shape.shape = capsule
	add_child(shape)
	shape.position.y = Tuning.STAND * 0.5
	zones = HitZones.new()
	add_child(zones)
	_headroom = PhysicsShapeQueryParameters3D.new()
	_headroom.shape = capsule.duplicate()
	_headroom.exclude = [get_rid()]
	_headroom.collision_mask = Tuning.WORLD | Tuning.BODY
	_clearance = PhysicsShapeQueryParameters3D.new()
	var clearance := CapsuleShape3D.new()
	clearance.radius = Tuning.RADIUS - safe_margin
	_clearance.shape = clearance
	_clearance.exclude = [get_rid()]
	_clearance.collision_mask = _headroom.collision_mask
	if render_body:
		model = RunnerModel.new()
		add_child(model)
		model.build(team, quality)


func spawn(at: Vector3, facing: float, protected_spawn := false) -> void:
	life += 1
	hp = Tuning.HP
	weapon.reset(shot_seed + actor_id * 7907 + life * 7919)
	protection = Tuning.PROTECTION if protected_spawn else 0
	sprinting = false
	carrying_hostage = false
	landed = false
	_stride_speed = Tuning.SPEED
	step_cycle = Stride.START
	stepped = false
	velocity = Vector3.ZERO
	position = at
	last_safe = at
	pitch = 0.0
	yaw = facing
	crouched = false
	_stance_step = 0
	reset_lean()
	_set_height(0.0)
	zones.set_stance(0.0)
	_previous_eye = Tuning.EYE
	eye_height = Tuning.EYE
	collision_layer = Tuning.BODY
	collision_mask = Tuning.WORLD | Tuning.BODY
	shape.disabled = false
	zones.collision_layer = Tuning.HIT
	zones.rotation.y = facing
	# A local shot can arrive after a respawn and before this actor moves.
	zones.force_update_transform()
	visible = true
	if model:
		model.respawn(facing)
	reset_physics_interpolation()


func eye() -> Vector3:
	return global_position + Vector3.UP * eye_height + _offset


func rendered_eye() -> Vector3:
	var alpha := Engine.get_physics_interpolation_fraction()
	return get_global_transform_interpolated().origin + Vector3.UP * lerpf(_previous_eye, eye_height, alpha) \
		+ _previous_offset.lerp(_offset, alpha)


func rendered_lean() -> float:
	return lerpf(_previous_lean, lean, Engine.get_physics_interpolation_fraction())


func reset_lean() -> void:
	if lean != 0.0:
		zones.set_stance(zones.stance)
	lean = 0.0
	_previous_lean = 0.0
	_lean_step = 0
	_offset = Vector3.ZERO
	_previous_offset = Vector3.ZERO


func _advance_lean(side: int) -> void:
	_previous_lean = lean
	_previous_offset = _offset
	_lean_step = int(move_toward(_lean_step, side * LEAN_TICKS, 1))
	lean = signi(_lean_step) * smoothstep(0.0, LEAN_TICKS, absi(_lean_step))
	_offset = HitZones.lean_offset(zones.stance, lean).rotated(Vector3.UP, yaw)
	if lean != 0.0:
		# Sweep from inside the movement capsule every tick, including while
		# turning or crouching. Reuse the shape and never probe for idle AI.
		if not _peek:
			_peek = PhysicsShapeQueryParameters3D.new()
			var sphere := SphereShape3D.new()
			sphere.radius = PEEK_RADIUS
			_peek.shape = sphere
			_peek.exclude = [get_rid()]
			_peek.collision_mask = Tuning.WORLD | Tuning.BODY
			_peek.margin = 0.003
		var start := global_position + Vector3(0, eye_height - 0.08, -0.06).rotated(Vector3.UP, yaw)
		_peek.transform = Transform3D(Basis.IDENTITY, start)
		_peek.motion = _offset
		var allowed := get_world_3d().direct_space_state.cast_motion(_peek)[0]
		if allowed < 1.0:
			lean *= allowed
			_offset *= allowed
			# Don't bank up motion behind cover. Release and re-extension
			# should both start at the pose the player actually reached.
			while smoothstep(0.0, LEAN_TICKS, absi(_lean_step) - 1) > absf(lean):
				_lean_step -= signi(_lean_step)
	zones.set_stance(zones.stance, lean)


func can_stand() -> bool:
	_headroom.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * (0.5 * Tuning.STAND + FLOOR_CLEARANCE))
	return get_world_3d().direct_space_state.intersect_shape(_headroom, 1).is_empty()


func _set_height(amount: float) -> void:
	var height := lerpf(Tuning.STAND, Tuning.CROUCH, amount)
	(shape.shape as CapsuleShape3D).height = height
	(_clearance.shape as CapsuleShape3D).height = height - FLOOR_CLEARANCE
	shape.position.y = height * 0.5


# Called exactly once per live actor and tick. Return true when an attack made contact with the world (or missed).
func simulate(cmd: ActorCommand, dt: float, bot := false) -> bool:
	if hp <= 0:
		return false
	yaw = cmd.yaw
	pitch = cmd.pitch
	# Feet stay planted while the movement capsule, hit zones and camera
	# traverse the same curve. Recheck overhead clearance on the way up
	# in case horizontal movement carries us back under a low obstacle.
	crouched = cmd.crouch or (_stance_step > 0 and not can_stand())
	_previous_eye = eye_height
	if zones.stance != float(crouched):
		_stance_step = Stride.advance_stance(_stance_step, crouched)
		var stance := Stride.stance_at(_stance_step)
		_set_height(stance)
		zones.set_stance(stance)
		eye_height = lerpf(Tuning.EYE, Tuning.LOW_EYE, stance)
	# Accelerate only into a forward sprint. Aiming or taking an action
	# returns control immediately, even during the first step.
	var forward := Vector3(-sin(yaw), 0, -cos(yaw))
	var running := cmd.sprint and cmd.move.dot(forward) > 0.55 and is_on_floor() \
		and not (crouched or cmd.walk or cmd.jump or cmd.fire or cmd.trigger or cmd.focus or cmd.interact \
		or cmd.loot or cmd.reload_weapon or cmd.slot >= 0 or weapon.busy() \
		or weapon.cooldown > maxi(0, Weapons.INTERVAL[weapon.kind] - 12))
	_stride_speed = move_toward(_stride_speed, Tuning.SPRINT_SPEED, dt * 12.0) if running else Tuning.SPEED
	var speed := Tuning.LOW_SPEED if crouched else (Tuning.WALK_SPEED if cmd.walk else _stride_speed)
	# A slot selection applies to this step, just as it does to this tick's shot.
	var pace: float = Weapons.MOVE_SCALE[weapon.kind_for_slot(cmd.slot)]
	if carrying_hostage:
		pace *= Tuning.CARRY_SCALE
	var wish := cmd.move.limit_length(1.0) * speed * pace
	# Ease AI starts, stops and direction changes using actual velocity.
	# Keep human input immediate and leave collision detours and stationary
	# objective holds free of residual motion.
	if bot and not cmd.interact and not is_on_wall():
		var last := Vector3(velocity.x, 0.0, velocity.z)
		var braking := last.dot(wish - last) < 0.0
		var rate := Tuning.BOT_BRAKING if braking else Tuning.BOT_ACCELERATION
		if carrying_hostage:
			rate *= Tuning.CARRY_SCALE
		wish = last.move_toward(wish, rate * dt).limit_length(speed * pace)
	velocity.x = wish.x
	velocity.z = wish.z
	if is_on_floor() and cmd.jump and not crouched:
		velocity.y = Tuning.JUMP
	else:
		velocity.y -= Tuning.GRAVITY * dt
	var before := position
	var landing := velocity.y < -3.4
	_slide_body(wish * dt)
	landed = landing and is_on_floor()
	var travelled := Vector2(position.x - before.x, position.z - before.z).length()
	sprinting = running and travelled > Tuning.SPEED * pace * dt and is_on_floor()
	if cmd.lean or _lean_step or lean or _previous_lean:
		# Cancel a latched peek. Hold mode samples the keys again next tick.
		if not is_on_floor() or running or cmd.interact or cmd.loot or carrying_hostage:
			cmd.lean = 0
		_advance_lean(cmd.lean)
	zones.rotation.y = yaw
	# Commit this pose for ray queries during the same tick.
	zones.force_update_transform()
	stepped = false
	if is_on_floor() and travelled > 0.00001:
		var previous := floori(step_cycle)
		step_cycle = fposmod(step_cycle + travelled / Stride.length_at(travelled / dt, crouched), 2.0)
		stepped = floori(step_cycle) != previous and not (cmd.walk or crouched)
	var emitted := weapon.advance(cmd, clampf(travelled / (Tuning.SPEED * pace * dt), 0.0, 1.0), crouched, is_on_floor())
	if emitted or weapon.cue == Loadout.Cue.SLASH:
		protection = 0
	if model:
		model.pose(travelled, crouched, yaw, weapon.cooldown, protection > 0, pitch, weapon.reload_left, not is_on_floor(),
			position - before, weapon.kind, step_cycle, cmd.focus or cmd.fire, zones.stance, weapon.bolt_tick(), lean)
	return emitted


func _slide_body(motion: Vector3) -> void:
	var before := position
	var last := get_position_delta()
	var starting := not is_on_floor() or Vector2(last.x, last.z).length_squared() < safe_margin * safe_margin
	move_and_slide()
	# A grazing wall can cause floor snap to report support *inside*
	# the floor. Verify only abrupt drops onto a flat contact, preserving
	# real descents, jumps and stairs. Never lift into a low ceiling.
	if before.y - position.y > FLOOR_CLEARANCE and is_on_floor() and get_floor_normal().y > 0.999:
		_check_floor_snap(before.y)
	if motion.is_zero_approx():
		return
	# A grazing crate can consume every slide before the floor contact is
	# reported. Recover support only on a stalled, downward step.
	var stalled := position.distance_squared_to(before) < 0.0001 ** 2
	if stalled and velocity.y < 0.0 and not is_on_floor() and is_on_wall() \
			and get_slide_collision_count() == max_slides:
		apply_floor_snap()
		if is_on_floor():
			before.y = position.y
			velocity.y = 0.0
	if not is_on_floor() or get_floor_normal().y < 0.999:
		return
	# The floor and a near-tangent box can resolve to sub-0.1 mm jitter with no
	# travel. Separate by at most the contact margin before retrying the
	# sweep. Never recover into a wall, another actor or up a slope.
	if stalled and (is_on_wall() or get_slide_collision_count() == max_slides):
		var offset := Vector3.ZERO
		if is_on_wall():
			var normal := get_wall_normal()
			if absf(normal.y) > 0.001 or normal.dot(motion) < -0.0001:
				return
			offset = normal * safe_margin
			if not _step_is_clear(before + offset):
				return
		if _step_is_clear(before + offset + motion):
			position = before + offset
			move_and_collide(motion, false, safe_margin * 0.5)
	# On the first step out of contact the floor can instead mask a wall.
	# Reject an invalid move before syncing shots, footsteps or interpolation.
	elif starting and not is_on_wall() and absf(position.y - before.y) < 0.01 and not _step_is_clear(position):
		position = before


func _check_floor_snap(previous_y: float) -> void:
	var start := Vector3(position.x, previous_y + safe_margin * 2.0, position.z)
	var query := PhysicsRayQueryParameters3D.create(start, position, Tuning.WORLD)
	var support := get_world_3d().direct_space_state.intersect_ray(query)
	if not support.is_empty() and support.normal.y > 0.999:
		var feet: Vector3 = support.position + Vector3.UP * safe_margin
		if _step_is_clear(feet):
			position = feet


func _step_is_clear(feet: Vector3) -> bool:
	var shell := _clearance.shape as CapsuleShape3D
	var center := feet + Vector3.UP * (shell.height * 0.5 + FLOOR_CLEARANCE)
	_clearance.transform = Transform3D(Basis.IDENTITY, center)
	return get_world_3d().direct_space_state.intersect_shape(_clearance, 1).is_empty()


func trace(direction: Vector3) -> Dictionary:
	return trace_from(eye(), direction)


func trace_from(origin: Vector3, direction: Vector3) -> Dictionary:
	var blade := weapon.kind == Weapons.Kind.KNIFE
	var length := Weapons.REACH if blade else Tuning.MAP_LIMIT
	var end := origin + direction * length
	var query := zones.ray(origin, end)
	if carrying_hostage:
		# The carried worker is behind the eye, with arms around our neck.
		query.collision_mask &= ~Tuning.HOSTAGE_HIT
	var space := get_world_3d().direct_space_state
	var hit := space.intersect_ray(query)
	# A short arc helps at arm's length. A blocked centre ray cannot hit
	# anything behind the obstruction, including through a friendly.
	if blade and hit.is_empty():
		for angle in [-0.21, 0.21]:
			query.to = origin + direction.rotated(Vector3.UP, angle) * length
			hit = space.intersect_ray(query)
			if not hit.is_empty():
				break
	var zone := hit.get("collider") as HitZones
	var civilian := hit.get("collider") as HostageZones
	var headshot := not blade and ((zone != null and zone.is_head(hit.shape))
		or (civilian != null and civilian.is_head(hit.shape)))
	return {"origin": origin, "point": hit.get("position", end), "normal": hit.get("normal", Vector3.ZERO),
		"target": zone.get_parent() if zone else null, "hostage": civilian != null, "headshot": headshot,
		"damage": Weapons.HEAD_DAMAGE[weapon.kind] if headshot else Weapons.DAMAGE[weapon.kind]}


func take_hit(source: SaltActor, damage: int) -> bool:
	if hp <= 0 or protection > 0 or source.team == team:
		return false
	hp = maxi(0, hp - damage)
	if model and hp > 0:
		model.react()
	if hp == 0:
		eliminate()
	return true


func eliminate() -> void:
	hp = 0
	reset_lean()
	sprinting = false
	carrying_hostage = false
	velocity = Vector3.ZERO
	weapon.reload_left = 0
	weapon.draw_left = 0
	weapon.slash_left = 0
	weapon.clear_recoil()
	protection = 0
	collision_layer = 0
	collision_mask = 0
	shape.disabled = true
	zones.collision_layer = 0
	if model:
		model.retire()
	else:
		visible = false
