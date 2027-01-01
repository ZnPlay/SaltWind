class_name RoundRules
extends MatchRules

# The controller advances playing ticks only. Round breaks, menus and
# countdowns never spend objective time or grant an interaction tick.
const NONE := -1
var deadline: int
var _round_ticks: int
var last_tick := 0
var alive := PackedByteArray()
var remaining := PackedInt32Array([0, 0])
var progress := PackedInt32Array()
var history: Array[Dictionary] = []


func _init(serial: int, teams: PackedInt32Array, round_ticks := Tuning.ROUND_TICKS) -> void:
	super(serial, teams)
	_round_ticks = round_ticks
	alive.resize(sides.size())
	progress.resize(sides.size())
	_reset_ledger()


func _reset_ledger() -> void:
	reason = 0
	winner = -1
	deadline = last_tick + _round_ticks
	alive.fill(1)
	progress.fill(0)
	for side in 2:
		remaining[side] = sides.count(side)


func next_round() -> bool:
	if reason == 0 or match_over():
		return false
	round_id += 1
	_reset_ledger()
	return true


func match_over() -> bool:
	return score[0] >= Tuning.ROUND_LIMIT or score[1] >= Tuning.ROUND_LIMIT


func _can_exit(id: int) -> bool:
	return alive[id] != 0


func _on_exit(_now: int, victim: int, _source: int) -> void:
	alive[victim] = 0
	remaining[sides[victim]] -= 1
	progress[victim] = 0


# Resolve each fixed step exactly once, after damage from both sides.
func _accept_tick(session: int, event_round: int, now: int) -> bool:
	if session != match_id or event_round != round_id or reason != 0 or now <= last_tick:
		return false
	if now != last_tick + 1:
		progress.fill(0)
	last_tick = now
	return true


func _award(team: int, why: int, details: Dictionary) -> bool:
	winner = team
	reason = why
	score[team] += 1
	var entry := {"round": round_id, "team": team, "reason": reason_text(), "tick": last_tick}
	entry.merge(details)
	history.append(entry)
	return true
