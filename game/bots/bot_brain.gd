class_name BotBrain
extends RefCounted

enum State { ROAM, OBSERVE, ENGAGE, INTERACT, REPLAN, OUT }
var level: int
var memory: int
var min_delay: int
var max_delay: int
var max_error: float
var state := State.ROAM
var rng := RandomNumberGenerator.new()
var last_point := Vector3.INF
var last_seen := -10000
var last_id := -1
var response_at := -1
var visible := false
var heard := Vector3.INF
var heard_tick := -10000
var listen_at := -1
var error := Vector2.ZERO
var circle_sign := 1.0
var change_side_at := 0
var velocity_estimate := Vector3.ZERO
var observed_head := Vector3.INF
var aim_high := false
var burst := 0
var resume_fire := 0


func _init(random_seed: int, difficulty: int = Tuning.MEDIUM) -> void:
	level = difficulty
	var delay: Vector2i = Tuning.RESPONSE_MS[level]
	min_delay = ceili(delay.x * Tuning.HZ / 1000.0)
	max_delay = ceili(delay.y * Tuning.HZ / 1000.0)
	memory = Tuning.MEMORY_TICKS[level]
	max_error = deg_to_rad(Tuning.ERROR_DEGREES[level])
	rng.seed = random_seed


func clear() -> void:
	state = State.ROAM
	visible = false
	last_seen = -10000
	last_id = -1
	response_at = -1
	last_point = Vector3.INF
	heard = Vector3.INF
	heard_tick = -10000
	listen_at = -1
	error = Vector2.ZERO
	change_side_at = 0
	_reset_tracking()


func perceive(contact: Dictionary, sound: Vector3, tick: int) -> void:
	if sound.is_finite():
		if tick - heard_tick >= memory:
			listen_at = tick + rng.randi_range(min_delay, max_delay)
		heard = sound
		heard_tick = tick
	var continuous := visible
	visible = not contact.is_empty()
	if not visible:
		if continuous:
			_reset_tracking()
		return
	if last_id != contact.id or tick - last_seen >= memory:
		response_at = tick + rng.randi_range(min_delay, max_delay)
		new_error()
		_reset_tracking()
		continuous = false
	if not continuous:
		aim_high = level >= Tuning.HARD and rng.randf() < Tuning.HEAD_CHANCE[level]
	elif level >= Tuning.HARD:
		var elapsed: int = contact.tick - last_seen
		if elapsed > 0 and elapsed <= Tuning.THINK_EVERY:
			var delta: Vector3 = contact.point - last_point
			delta.y = 0.0
			var limit := Tuning.SPRINT_SPEED if level == Tuning.AUTHORITY else Tuning.SPEED
			velocity_estimate = (delta * Tuning.HZ / elapsed).limit_length(limit)
		else:
			velocity_estimate = Vector3.ZERO
	observed_head = contact.get("head", Vector3.INF)
	last_point = contact.point
	last_seen = contact.tick
	last_id = contact.id


func advance(tick: int) -> void:
	if last_id >= 0 and tick - last_seen >= memory:
		last_id = -1
		last_point = Vector3.INF
		visible = false
		response_at = -1
		_reset_tracking()
	if tick - heard_tick >= memory:
		heard = Vector3.INF
	if visible:
		state = State.ENGAGE if tick >= response_at else State.OBSERVE
	elif state != State.REPLAN:
		state = State.ROAM


func attention(tick: int) -> Vector3:
	# A fresh footstep can supersede an older, stationary visual snapshot.
	if level >= Tuning.EXPERT and not visible and heard.is_finite() and heard_tick > last_seen and tick >= listen_at:
		return heard
	if last_point.is_finite() and tick >= response_at:
		return last_point
	return heard if tick >= listen_at else Vector3.INF


func _reset_tracking() -> void:
	observed_head = Vector3.INF
	velocity_estimate = Vector3.ZERO
	aim_high = false
	burst = 0
	resume_fire = 0


# Aiming uses two consecutive visible samples. Never extend the prediction
# beyond a single sensor interval or through the loss of line of sight.
func aim_point(tick: int) -> Vector3:
	if not visible or level < Tuning.HARD:
		return last_point
	var point := last_point
	if aim_high and observed_head.is_finite() and tick - response_at >= (2 if level == Tuning.AUTHORITY else 8):
		point = observed_head
	var lead: float = Tuning.LEAD[level]
	var age := clampi(tick - last_seen, 0, Tuning.THINK_EVERY)
	return point + velocity_estimate * (age * lead / Tuning.HZ)


func fired(kind: int, tick: int) -> void:
	new_error()
	if level < Tuning.HARD or kind != Weapons.Kind.RIFLE:
		return
	burst += 1
	if burst >= 4:
		burst = 0
		resume_fire = tick + Weapons.INTERVAL[kind] + Tuning.BURST_REST[level]


func new_error() -> void:
	error = Vector2.from_angle(rng.randf_range(-PI, PI)) * sqrt(rng.randf()) * max_error


func pick_goal(position: Vector3, goals: PackedVector3Array, avoid := Vector3.INF) -> Vector3:
	for i in 6:
		var point := goals[rng.randi_range(0, goals.size() - 1)]
		if point.distance_squared_to(position) >= 81.0 and point != avoid:
			return point
	# A failed route must not be selected again even after repeated random ties.
	for point in goals:
		if point != avoid and point.distance_squared_to(position) >= 81.0:
			return point
	return position
