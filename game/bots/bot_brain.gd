class_name BotBrain
extends RefCounted

enum State { ROAM, OBSERVE, ENGAGE, INTERACT, REPLAN, OUT }
var state := State.ROAM
var rng := RandomNumberGenerator.new()
var last_point := Vector3.INF
var last_seen := -10000
var last_id := -1
var response_at := -1
var visible := false
var heard := Vector3.INF
var heard_tick := -10000
var error := Vector2.ZERO
var circle_sign := 1.0
var change_side_at := 0


func _init(random_seed: int) -> void:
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
	error = Vector2.ZERO
	change_side_at = 0


func perceive(contact: Dictionary, sound: Vector3, tick: int) -> void:
	if sound.is_finite():
		heard = sound
		heard_tick = tick
	visible = not contact.is_empty()
	if not visible:
		return
	if last_id != contact.id or tick - last_seen >= Tuning.MEMORY:
		response_at = tick + rng.randi_range(Tuning.REACT_MIN, Tuning.REACT_MAX)
		new_error()
	last_point = contact.point
	last_seen = contact.tick
	last_id = contact.id


func advance(tick: int) -> void:
	if tick - last_seen >= Tuning.MEMORY:
		last_id = -1
		last_point = Vector3.INF
		visible = false
		response_at = -1
	if tick - heard_tick >= Tuning.MEMORY:
		heard = Vector3.INF
	if visible:
		state = State.ENGAGE if tick >= response_at else State.OBSERVE
	elif state != State.REPLAN:
		state = State.ROAM


func new_error() -> void:
	error = Vector2.from_angle(rng.randf_range(-PI, PI)) * sqrt(rng.randf()) * Tuning.MAX_ERROR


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
