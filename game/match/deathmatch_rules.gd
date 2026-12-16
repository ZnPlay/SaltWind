class_name DeathmatchRules
extends RefCounted

# One instance per match. The controller alone advances time. Events can be
# submitted in any order within a tick, then finish_tick commits one result.
const ROUND_ID := 1
enum Reason { NONE, LIMIT, TIME }
var match_id: int
var sides := PackedInt32Array()
var score := PackedInt32Array([0, 0])
var eliminations := PackedInt32Array()
var deaths := PackedInt32Array()
var hits := PackedInt32Array()
var pulses := PackedInt32Array()
var _last_life := PackedInt32Array()
var pending := {}
var reason := Reason.NONE
var winner := -1


func _init(serial: int, teams: PackedInt32Array) -> void:
	match_id = serial
	sides = teams.duplicate()
	eliminations.resize(sides.size())
	deaths.resize(sides.size())
	hits.resize(sides.size())
	pulses.resize(sides.size())
	_last_life.resize(sides.size())


func record_exit(session: int, round_id: int, now: int, victim: int, life: int, source: int) -> bool:
	if reason != Reason.NONE or session != match_id or round_id != ROUND_ID:
		return false
	if victim < 0 or victim >= sides.size() or life <= _last_life[victim]:
		return false
	if source < -1 or source >= sides.size() or (source >= 0 and sides[source] == sides[victim]):
		return false
	_last_life[victim] = life
	deaths[victim] += 1
	pending[victim] = now + Tuning.RESPAWN
	if source >= 0:
		eliminations[source] += 1
		score[sides[source]] += 1
	return true


func finish_tick(now: int) -> bool:
	if reason != Reason.NONE:
		return false
	if maxi(score[0], score[1]) >= Tuning.SCORE_LIMIT:
		reason = Reason.LIMIT
	elif now >= Tuning.GAME_TICKS:
		reason = Reason.TIME
	else:
		return false
	if score[0] != score[1]:
		winner = Tuning.CT if score[0] > score[1] else Tuning.T
	pending.clear()
	return true


func due(now: int) -> Array[int]:
	var result: Array[int] = []
	for actor_id: int in pending:
		if now >= pending[actor_id]:
			result.append(actor_id)
	result.sort()
	return result


func reason_text() -> String:
	match reason:
		Reason.LIMIT: return "達到 %d 分上限" % Tuning.SCORE_LIMIT
		Reason.TIME: return "對戰時間結束"
	return ""


func accuracy(id: int) -> float:
	return 0.0 if pulses[id] == 0 else 100.0 * hits[id] / pulses[id]
