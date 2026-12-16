class_name SaltNavigator
extends RefCounted

var agent: NavigationAgent3D
var actor: SaltActor
var goal := Vector3.INF
var finished := true
var failed := false
var repaths := 0
var requests := 0
var checkpoint := Vector3.ZERO
var stalled := 0
var _retried := false
var _sidestep := Vector3.ZERO
var _side_ticks := 0


func _init(body: SaltActor) -> void:
	actor = body
	agent = NavigationAgent3D.new()
	agent.radius = Tuning.RADIUS
	agent.height = Tuning.STAND
	agent.path_desired_distance = 0.49
	agent.target_desired_distance = 0.52
	agent.path_max_distance = 2.3
	agent.avoidance_enabled = false
	actor.add_child(agent)


func stop() -> void:
	_side_ticks = 0
	finished = true
	failed = false
	stalled = 0
	_retried = false
	goal = Vector3.INF


func intend(destination: Vector3) -> void:
	if not finished and goal.distance_squared_to(destination) < 0.25:
		return
	failed = false
	finished = false
	_retried = false
	goal = destination
	_request()


func _request() -> void:
	requests += 1
	checkpoint = actor.position
	stalled = 0
	agent.target_position = goal


# Call only after the NavigationRegion3D has synced. Steering uses the current
# waypoint each tick, and keeps the same destination while travelling.
func next_direction() -> Vector3:
	if finished:
		return Vector3.ZERO
	var waypoint := agent.get_next_path_position()
	if agent.is_navigation_finished():
		failed = not agent.is_target_reached()
		finished = true
		return Vector3.ZERO
	if checkpoint.distance_squared_to(actor.position) > 0.49:
		checkpoint = actor.position
		stalled = 0
		_retried = false
	else:
		stalled += 1
	if stalled >= Tuning.REPATH_TICKS:
		repaths += 1
		if _retried:
			failed = true
			finished = true
			return Vector3.ZERO
		_retried = true
		_request()
		return Vector3.ZERO
	var heading := waypoint - actor.position
	heading.y = 0
	heading = heading.normalized()
	# Move aside on actual body contact. Both actors choosing local right lets
	# them pass each other, without sharing hidden positions with the brain.
	if _side_ticks == 0:
		for i in actor.get_slide_collision_count():
			var contact := actor.get_slide_collision(i)
			if contact.get_collider() is SaltActor and heading.dot(contact.get_normal()) < -0.38:
				if goal.distance_squared_to(actor.position) < 1.44:
					finished = true
					return Vector3.ZERO
				_sidestep = heading.cross(Vector3.UP)
				_side_ticks = 14
				break
	if _side_ticks > 0:
		_side_ticks -= 1
		return (_sidestep + heading * 0.28).normalized()
	return heading
