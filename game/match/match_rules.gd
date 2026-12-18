class_name MatchRules
extends RefCounted

# Shared score ledger. The mode decides what an exit is worth.
var round_id := 1
var reason := 0
var winner := -1
var match_id: int
var sides := PackedInt32Array()
var score := PackedInt32Array([0, 0])
var eliminations := PackedInt32Array()
var deaths := PackedInt32Array()
var hits := PackedInt32Array()
var head_hits := PackedInt32Array()
var headshots := PackedInt32Array()
var pulses := PackedInt32Array()
var _last_life := PackedInt32Array()


func _init(serial: int, teams: PackedInt32Array) -> void:
	match_id = serial
	sides = teams.duplicate()
	eliminations.resize(sides.size())
	deaths.resize(sides.size())
	hits.resize(sides.size())
	head_hits.resize(sides.size())
	headshots.resize(sides.size())
	pulses.resize(sides.size())
	_last_life.resize(sides.size())


func record_exit(session: int, event_round: int, now: int, victim: int, life: int, source: int, headshot := false) -> bool:
	if reason != 0 or session != match_id or event_round != round_id:
		return false
	if victim < 0 or victim >= sides.size() or life <= _last_life[victim] or not _can_exit(victim):
		return false
	if source < -1 or source >= sides.size() or (source >= 0 and sides[source] == sides[victim]):
		return false
	_last_life[victim] = life
	deaths[victim] += 1
	if source >= 0:
		eliminations[source] += 1
		if headshot:
			headshots[source] += 1
	_on_exit(now, victim, source)
	return true


func _can_exit(_id: int) -> bool:
	return true


func _on_exit(_now: int, _victim: int, _source: int) -> void:
	pass


func reason_text() -> String:
	return ""


func accuracy(id: int) -> float:
	return 0.0 if pulses[id] == 0 else 100.0 * hits[id] / pulses[id]
