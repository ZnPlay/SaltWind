class_name SaltActor
extends CharacterBody3D

var actor_id: int
var team: int
var callsign: String
var life := 0
var hp := 0
var energy := 0
var cooldown := 0
var charging := 0
var protection := 0
var crouched := false
var eye_height := Tuning.EYE
var yaw := 0.0
var pitch := 0.0
var shape: CollisionShape3D
var model: RunnerModel
var last_safe := Vector3.ZERO
var step_distance := 0.0
var stepped := false
var _headroom: PhysicsShapeQueryParameters3D


func configure(id: int, side: int, title: String, render_body: bool) -> void:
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
	_headroom = PhysicsShapeQueryParameters3D.new()
	_headroom.shape = capsule.duplicate()
	_headroom.exclude = [get_rid()]
	_headroom.collision_mask = Tuning.WORLD | Tuning.BODY
	if render_body:
		model = RunnerModel.new()
		add_child(model)
		model.build(team)


func spawn(at: Vector3, facing: float, protected_spawn := false) -> void:
	life += 1
	hp = Tuning.HP
	energy = Tuning.CAPACITY
	cooldown = 0
	charging = 0
	protection = Tuning.PROTECTION if protected_spawn else 0
	step_distance = 0.0
	stepped = false
	velocity = Vector3.ZERO
	position = at
	last_safe = at
	pitch = 0.0
	yaw = facing
	_set_height(false)
	eye_height = Tuning.EYE
	collision_layer = Tuning.BODY
	collision_mask = Tuning.WORLD | Tuning.BODY
	shape.disabled = false
	visible = true
	if model:
		model.respawn(facing)
	reset_physics_interpolation()


func eye() -> Vector3:
	return global_position + Vector3.UP * eye_height


func can_stand() -> bool:
	_headroom.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * (0.5 * Tuning.STAND + 0.008))
	return get_world_3d().direct_space_state.intersect_shape(_headroom, 1).is_empty()


func _set_height(low: bool) -> void:
	crouched = low
	var height := Tuning.CROUCH if low else Tuning.STAND
	(shape.shape as CapsuleShape3D).height = height
	shape.position.y = height * 0.5


# Called exactly once per live actor and tick. Return true when a pulse was emitted.
func simulate(cmd: ActorCommand, dt: float) -> bool:
	if hp <= 0:
		return false
	yaw = cmd.yaw
	pitch = cmd.pitch
	if cmd.crouch != crouched and (cmd.crouch or can_stand()):
		_set_height(cmd.crouch)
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
	move_and_slide()
	var travelled := Vector2(position.x - before.x, position.z - before.z).length()
	stepped = false
	if is_on_floor():
		step_distance += travelled
		if step_distance >= 2.05:
			step_distance -= 2.05
			stepped = not (cmd.walk or crouched)
	var emitted := _energy(cmd)
	if model:
		model.pose(travelled, crouched, yaw, cooldown, protection > 0, pitch, charging, not is_on_floor(),
			position - before)
	return emitted


func _energy(cmd: ActorCommand) -> bool:
	cooldown = maxi(cooldown - 1, 0)
	if charging > 0:
		charging -= 1
		if charging == 0:
			energy = Tuning.CAPACITY
	if charging > 0:
		return false
	if (cmd.charge and energy < Tuning.CAPACITY) or (cmd.fire and energy == 0):
		charging = Tuning.CHARGE
		return false
	if not cmd.fire or cooldown > 0:
		return false
	protection = 0
	cooldown = Tuning.INTERVAL
	energy -= 1
	return true


func pulse_ray(direction: Vector3) -> Dictionary:
	var origin := eye()
	var end := origin + direction * Tuning.MAP_LIMIT
	var query := PhysicsRayQueryParameters3D.create(origin, end, Tuning.WORLD | Tuning.BODY, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return {"origin": origin, "point": hit.get("position", end), "target": hit.get("collider") as SaltActor}


func take_hit(source: SaltActor) -> bool:
	if hp <= 0 or protection > 0 or source.team == team:
		return false
	hp = maxi(0, hp - Tuning.PULSE_VALUE)
	if hp == 0:
		eliminate()
	return true


func eliminate() -> void:
	hp = 0
	velocity = Vector3.ZERO
	charging = 0
	protection = 0
	collision_layer = 0
	collision_mask = 0
	shape.disabled = true
	if model:
		model.retire()
	else:
		visible = false
