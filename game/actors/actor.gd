class_name SaltActor
extends CharacterBody3D

const FLOOR_CLEARANCE := 0.008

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
var yaw := 0.0
var pitch := 0.0
var shape: CollisionShape3D
var zones: HitZones
var model: RunnerModel
var last_safe := Vector3.ZERO
var step_cycle := Stride.START
var stepped := false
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
	step_cycle = Stride.START
	stepped = false
	velocity = Vector3.ZERO
	position = at
	last_safe = at
	pitch = 0.0
	yaw = facing
	_set_height(false)
	zones.set_stance(0.0)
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
	return global_position + Vector3.UP * eye_height


func can_stand() -> bool:
	_headroom.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * (0.5 * Tuning.STAND + FLOOR_CLEARANCE))
	return get_world_3d().direct_space_state.intersect_shape(_headroom, 1).is_empty()


func _set_height(low: bool) -> void:
	crouched = low
	var height := Tuning.CROUCH if low else Tuning.STAND
	(shape.shape as CapsuleShape3D).height = height
	(_clearance.shape as CapsuleShape3D).height = height - FLOOR_CLEARANCE
	shape.position.y = height * 0.5


# Called exactly once per live actor and tick. Return true when an attack made contact with the world (or missed).
func simulate(cmd: ActorCommand, dt: float) -> bool:
	if hp <= 0:
		return false
	yaw = cmd.yaw
	pitch = cmd.pitch
	if cmd.crouch != crouched and (cmd.crouch or can_stand()):
		_set_height(cmd.crouch)
	# The locomotion capsule must clear low obstacles immediately. Only
	# the two shot volumes follow the visible neck and torso in transit.
	if zones.stance != float(crouched):
		zones.set_stance(Stride.next_stance(zones.stance, crouched))
	var desired_eye := Tuning.LOW_EYE if crouched else Tuning.EYE
	eye_height = move_toward(eye_height, desired_eye, 6.5 * dt)
	if crouched:
		eye_height = minf(eye_height, Tuning.CROUCH - 0.06)
	var speed := Tuning.LOW_SPEED if crouched else (Tuning.WALK_SPEED if cmd.walk else Tuning.SPEED)
	var wish := cmd.move.limit_length(1.0) * speed
	velocity.x = wish.x
	velocity.z = wish.z
	if is_on_floor() and cmd.jump and not crouched:
		velocity.y = Tuning.JUMP
	else:
		velocity.y -= Tuning.GRAVITY * dt
	var before := position
	_slide_body(wish * dt)
	zones.rotation.y = yaw
	# Commit this pose for ray queries during the same tick.
	zones.force_update_transform()
	var travelled := Vector2(position.x - before.x, position.z - before.z).length()
	stepped = false
	if is_on_floor() and travelled > 0.00001:
		var previous := floori(step_cycle)
		step_cycle = fposmod(step_cycle + travelled / Stride.length_at(travelled / dt, crouched), 2.0)
		stepped = floori(step_cycle) != previous and not (cmd.walk or crouched)
	var emitted := weapon.advance(cmd, clampf(travelled / (Tuning.SPEED * dt), 0.0, 1.0), crouched, is_on_floor())
	if emitted or weapon.cue == Loadout.Cue.SLASH:
		protection = 0
	if model:
		model.pose(travelled, crouched, yaw, weapon.cooldown, protection > 0, pitch, weapon.reload_left, not is_on_floor(),
			position - before, weapon.kind, step_cycle, cmd.focus or cmd.fire, zones.stance)
	return emitted


func _slide_body(motion: Vector3) -> void:
	var before := position
	var last := get_position_delta()
	var starting := not is_on_floor() or Vector2(last.x, last.z).length_squared() < safe_margin * safe_margin
	move_and_slide()
	if motion.is_zero_approx() or not is_on_floor() or is_on_wall() or get_floor_normal().y < 0.999:
		return
	# At a box corner GodotPhysics can use all slide attempts on the floor.
	# Only retry an entirely unused step. Validate the end as well as the
	# sweep because a sweep can ignore a shape already touching the capsule.
	if position == before and get_slide_collision_count() == max_slides:
		if _step_is_clear(before + motion):
			move_and_collide(motion, false, safe_margin * 0.5)
	# On the first step out of contact the floor can instead mask a wall.
	# Reject an invalid move before syncing shots, footsteps or interpolation.
	elif starting and absf(position.y - before.y) < 0.01 and not _step_is_clear(position):
		position = before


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
	var headshot := zone != null and not blade and zone.is_head(hit.shape)
	return {"origin": origin, "point": hit.get("position", end), "normal": hit.get("normal", Vector3.ZERO),
		"target": zone.get_parent() if zone else null, "headshot": headshot,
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
	velocity = Vector3.ZERO
	weapon.reload_left = 0
	weapon.draw_left = 0
	weapon.slash_left = 0
	weapon.recoil = Vector2.ZERO
	protection = 0
	collision_layer = 0
	collision_mask = 0
	shape.disabled = true
	zones.collision_layer = 0
	if model:
		model.retire()
	else:
		visible = false
