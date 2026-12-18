class_name SaltNavigator
extends RefCounted

const SIDE_TICKS := 15
const PASS_TICKS := 18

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
var _exit_step := Vector3.ZERO
var _detour_ticks := 0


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
	_detour_ticks = 0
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
	_detour_ticks = 0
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
	if _detour_ticks == 0:
		var normal := _blocker(heading)
		if normal != Vector3.ZERO:
			if goal.distance_squared_to(actor.position) < 1.44:
				finished = true
				return Vector3.ZERO
			_avoid(normal)
	if _detour_ticks > 0:
		_detour_ticks -= 1
		if _detour_ticks == 0:
			# The obstructed waypoint may now be behind the runner. Rejoin
			# from the new position once, without clearing the stall timer.
			requests += 1
			agent.target_position = goal
		return _sidestep if _detour_ticks >= PASS_TICKS else _exit_step
	return heading


func _blocker(heading: Vector3) -> Vector3:
	for i in actor.get_slide_collision_count():
		var contact := actor.get_slide_collision(i)
		if contact.get_collider() is SaltActor and heading.dot(contact.get_normal()) < -0.38:
			return contact.get_normal()
	# A grounded capsule squeezed into a corner may report only the floor.
	# Check above it at most once per six ticks, and only if motion stopped.
	if stalled == 0 or stalled % 6 != 0 or not actor.is_on_floor():
		return Vector3.ZERO
	var delta := actor.get_position_delta()
	if delta.x * delta.x + delta.z * delta.z >= 0.000001:
		return Vector3.ZERO
	var probe := KinematicCollision3D.new()
	var start := actor.global_transform.translated(Vector3.UP * 0.02)
	if actor.test_move(start, heading * 0.15, probe) and probe.get_collider() is SaltActor:
		if heading.dot(probe.get_normal()) < -0.38:
			return probe.get_normal()
	return Vector3.ZERO


# Slide along the tangent, then clear the other capsule. Two runners meeting
# head-on both prefer their own right. At corners favour the next path segment.
func _avoid(normal: Vector3) -> void:
	normal.y = 0.0
	normal = normal.normalized()
	var side := Vector3.UP.cross(normal)
	var path := agent.get_current_navigation_path()
	if not path.is_empty():
		var index := mini(agent.get_current_navigation_path_index() + 1, path.size() - 1)
		if (path[index] - actor.position).normalized().dot(side) < -0.1:
			side = -side

	# Lift the probe just clear of the floor. This never moves the actor.
	var start := actor.global_transform.translated(Vector3.UP * 0.02)
	var lateral := SIDE_TICKS * Tuning.SPEED / Tuning.HZ
	var forward := PASS_TICKS * Tuning.SPEED / Tuning.HZ
	var fallback := normal
	for direction: Vector3 in [side, -side]:
		var tangent := (direction + normal * 0.05).normalized()
		if actor.test_move(start, tangent * (lateral + 0.04)):
			continue
		if fallback == normal:
			fallback = tangent
		if actor.test_move(start.translated(tangent * lateral), -normal * (forward + 0.01)):
			continue
		_sidestep = tangent
		_exit_step = -normal
		_detour_ticks = SIDE_TICKS + PASS_TICKS
		return
	# In a crowd take one clear lateral step or back away and try again.
	if fallback == normal:
		# In a gap only as wide as the body, even a small outward bias
		# can hit a wall. Slide parallel to it when that is the only exit.
		for tangent: Vector3 in [side, -side]:
			if not actor.test_move(start, tangent * lateral):
				fallback = tangent
				break
	_sidestep = fallback
	_exit_step = fallback
	_detour_ticks = SIDE_TICKS
