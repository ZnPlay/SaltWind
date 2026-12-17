class_name BotController
extends RefCounted

var actor: SaltActor
var navigator: SaltNavigator
var brain: BotBrain
var cmd := ActorCommand.new()
var patrol: PackedVector3Array
var lost_paths := 0
var initial_goal := Vector3.INF
var _last_chase := Vector3.INF
var post := Vector3.INF
var objective := Vector3.INF
var radius_squared := 0.0
var operator := false


func _init(body: SaltActor, goals: PackedVector3Array, random_seed: int,
		difficulty: int = Tuning.MEDIUM) -> void:
	actor = body
	patrol = goals
	brain = BotBrain.new(random_seed, difficulty)
	navigator = SaltNavigator.new(actor)
	reset()


func reset() -> void:
	navigator.stop()
	cmd.clear()
	cmd.yaw = actor.yaw
	cmd.pitch = 0.0
	brain.clear()
	post = Vector3.INF
	objective = Vector3.INF
	operator = false
	_last_chase = Vector3.INF


func eliminated() -> void:
	reset()
	brain.state = BotBrain.State.OUT


func assign_post(center: Vector3, guard: Vector3, radius: float, execute: bool) -> void:
	objective = center
	radius_squared = radius * radius
	operator = execute
	post = center if execute else guard
	initial_goal = Vector3.INF
	navigator.intend(post)


func sample(tick: int) -> ActorCommand:
	cmd.clear()
	brain.advance(tick)
	if post.is_finite():
		_objective_step(tick)
		if cmd.interact:
			return cmd
	elif brain.state == BotBrain.State.ENGAGE:
		_engage(tick)
	else:
		_roam(tick)
	var gear := actor.weapon
	if gear.kind != Weapons.Kind.KNIFE and gear.ammo == 0 and gear.reserve == 0:
		cmd.slot = gear.slot + 1
	elif gear.reserve > 0 and (gear.ammo == 0 or (gear.ammo < 8 and not brain.visible)):
		cmd.reload_weapon = true
	return cmd


func _objective_step(tick: int) -> void:
	var offset := actor.position - objective
	offset.y = 0.0
	if operator and offset.length_squared() <= radius_squared:
		brain.state = BotBrain.State.INTERACT
		if not navigator.finished:
			navigator.stop()
		cmd.crouch = true
		cmd.interact = not actor.weapon.busy()
		return
	if navigator.failed:
		lost_paths += 1
		brain.state = BotBrain.State.REPLAN
		print("PATH_REPLAN tick=", tick, " actor=", actor.actor_id, " at=", actor.position, " goal=", navigator.goal)
		navigator.intend(brain.pick_goal(actor.position, patrol, navigator.goal))
	var distance := actor.position.distance_squared_to(post)
	if navigator.finished and distance > 1.44:
		navigator.intend(post)
	if brain.state == BotBrain.State.ENGAGE:
		_engage(tick, operator)
		if operator:
			cmd.move = navigator.next_direction()
		return
	cmd.move = navigator.next_direction()
	var look := cmd.move
	if cmd.move.is_zero_approx():
		var toward := brain.attention(tick)
		if toward.is_finite():
			look = toward - actor.position
		else:
			var aim := (1.0 if actor.team == Tuning.CT else -1.0) * PI * 0.5
			aim += 1.55 * sin(tick * 0.017 + actor.actor_id * 2.0)
			look = Vector3.FORWARD.rotated(Vector3.UP, aim)
	if not look.is_zero_approx():
		cmd.yaw = rotate_toward(cmd.yaw, atan2(-look.x, -look.z), Tuning.TURN_PER_TICK)
	cmd.pitch = move_toward(cmd.pitch, 0.0, Tuning.TURN_PER_TICK)


func _roam(tick: int) -> void:
	if navigator.failed:
		brain.state = BotBrain.State.REPLAN
		lost_paths += 1
		print("PATH_REPLAN tick=", tick, " actor=", actor.actor_id, " at=", actor.position, " goal=", navigator.goal)
		navigator.intend(brain.pick_goal(actor.position, patrol, navigator.goal))
		brain.state = BotBrain.State.ROAM
	if BotPerception.scheduled(actor.actor_id, tick):
		var chase := brain.attention(tick)
		if chase.is_finite():
			# Heard positions already refer to feet. Visual snapshots use the
			# torso, so project them near the correct deck before pathfinding.
			if chase == brain.last_point:
				chase.y = maxf(0.0, chase.y - 1.2)
			if chase.distance_squared_to(_last_chase) > 4.0 and chase.distance_squared_to(actor.position) > 4.0:
				var map := actor.get_world_3d().navigation_map
				navigator.intend(NavigationServer3D.map_get_closest_point(map, chase))
				_last_chase = chase
		elif not brain.visible:
			_last_chase = Vector3.INF
		if navigator.finished:
			var dest := initial_goal if initial_goal.is_finite() else brain.pick_goal(actor.position, patrol)
			navigator.intend(dest)
			initial_goal = Vector3.INF
			brain.state = BotBrain.State.ROAM
	cmd.move = navigator.next_direction()
	if cmd.move.length_squared() > 0.1:
		var desired := atan2(-cmd.move.x, -cmd.move.z)
		cmd.yaw = rotate_toward(cmd.yaw, desired, Tuning.TURN_PER_TICK)
	cmd.pitch = move_toward(cmd.pitch, 0.0, Tuning.TURN_PER_TICK)


func _engage(tick: int, keep_path := false) -> void:
	if not keep_path and not navigator.finished:
		navigator.stop()
	var to_contact := brain.last_point - actor.eye()
	var desired_yaw := atan2(-to_contact.x, -to_contact.z) + brain.error.x
	var desired_pitch := asin(clampf(to_contact.normalized().y, -1, 1)) + brain.error.y
	cmd.yaw = rotate_toward(cmd.yaw, desired_yaw, Tuning.TURN_PER_TICK)
	cmd.pitch = move_toward(cmd.pitch, desired_pitch, Tuning.TURN_PER_TICK)
	var aligned := absf(angle_difference(cmd.yaw, desired_yaw)) < 0.015 and absf(cmd.pitch - desired_pitch) < 0.015
	var blade := actor.weapon.kind == Weapons.Kind.KNIFE
	cmd.focus = not blade
	cmd.fire = aligned and (to_contact.length() <= Weapons.REACH if blade else actor.weapon.ammo > 0)
	cmd.trigger = cmd.fire and actor.weapon.cooldown <= 1
	if tick >= brain.change_side_at:
		brain.circle_sign = 1.0 if brain.rng.randi() % 2 == 0 else -1.0
		brain.change_side_at = tick + brain.rng.randi_range(26, 65)
	var horizontal := Vector3(to_contact.x, 0, to_contact.z)
	if blade:
		cmd.move = horizontal.normalized()
		return
	var approach := clampf((horizontal.length() - 5.0) / 9.0, -0.48, 1.0)
	cmd.move = horizontal.normalized() * approach + horizontal.normalized().cross(Vector3.UP) * brain.circle_sign * 0.35
