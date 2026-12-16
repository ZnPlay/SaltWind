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


func _init(body: SaltActor, goals: PackedVector3Array, random_seed: int) -> void:
	actor = body
	patrol = goals
	brain = BotBrain.new(random_seed)
	navigator = SaltNavigator.new(actor)
	reset()


func reset() -> void:
	navigator.stop()
	cmd.clear()
	cmd.yaw = actor.yaw
	cmd.pitch = 0.0
	brain.clear()
	_last_chase = Vector3.INF


func eliminated() -> void:
	reset()
	brain.state = BotBrain.State.OUT


func sample(tick: int) -> ActorCommand:
	cmd.clear()
	brain.advance(tick)
	if brain.state == BotBrain.State.ENGAGE:
		_engage(tick)
	else:
		_roam(tick)
	if actor.energy == 0 or (actor.energy < 8 and not brain.visible):
		cmd.charge = true
	return cmd


func _roam(tick: int) -> void:
	if navigator.failed:
		brain.state = BotBrain.State.REPLAN
		lost_paths += 1
		print("PATH_REPLAN tick=", tick, " actor=", actor.actor_id, " at=", actor.position, " goal=", navigator.goal)
		navigator.intend(brain.pick_goal(actor.position, patrol, navigator.goal))
		brain.state = BotBrain.State.ROAM
	if BotPerception.scheduled(actor.actor_id, tick):
		var chase := brain.last_point if brain.last_point.is_finite() and tick >= brain.response_at else brain.heard
		if chase.is_finite():
			chase.y = 0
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


func _engage(tick: int) -> void:
	if not navigator.finished:
		navigator.stop()
	var to_contact := brain.last_point - actor.eye()
	var desired_yaw := atan2(-to_contact.x, -to_contact.z) + brain.error.x
	var desired_pitch := asin(clampf(to_contact.normalized().y, -1, 1)) + brain.error.y
	cmd.yaw = rotate_toward(cmd.yaw, desired_yaw, Tuning.TURN_PER_TICK)
	cmd.pitch = move_toward(cmd.pitch, desired_pitch, Tuning.TURN_PER_TICK)
	var aligned := absf(angle_difference(cmd.yaw, desired_yaw)) < 0.015 and absf(cmd.pitch - desired_pitch) < 0.015
	cmd.fire = aligned and actor.energy > 0
	if tick >= brain.change_side_at:
		brain.circle_sign = 1.0 if brain.rng.randi() % 2 == 0 else -1.0
		brain.change_side_at = tick + brain.rng.randi_range(26, 65)
	var horizontal := Vector3(to_contact.x, 0, to_contact.z)
	var approach := clampf((horizontal.length() - 5.0) / 9.0, -0.48, 1.0)
	cmd.move = horizontal.normalized() * approach + horizontal.normalized().cross(Vector3.UP) * brain.circle_sign * 0.35
