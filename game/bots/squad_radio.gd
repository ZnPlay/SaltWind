class_name SquadRadio
extends RefCounted

# One channel per side. A report is a delayed, immutable observation, never a
# target handle. A recipient may investigate it but still needs its own LOS.
var _position := Vector3.INF
var _expires := -1
var _pending := Vector3.INF
var _delivery := -1
var _deadline := -1
var _next := 0


func clear() -> void:
	_position = Vector3.INF
	_pending = Vector3.INF
	_expires = -1
	_delivery = -1
	_deadline = -1
	_next = 0


func report(brain: BotBrain, now: int) -> void:
	if (brain.level < Tuning.HARD or now < _next or not brain.visible
			or brain.last_seen != now or now < brain.response_at):
		return
	read(now)
	_pending = brain.last_point
	_delivery = now + brain.min_delay
	_deadline = brain.last_seen + brain.memory
	_next = now + Tuning.REPORT_TICKS[brain.level]


func read(now: int) -> Vector3:
	if _delivery >= 0 and now >= _delivery:
		_position = _pending
		_expires = _deadline
		_delivery = -1
		_pending = Vector3.INF
	if now >= _expires:
		_position = Vector3.INF
	return _position
