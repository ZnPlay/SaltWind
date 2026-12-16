class_name DeathmatchRules
extends MatchRules

enum Reason { NONE, LIMIT, TIME }
var pending := {}


func _on_exit(now: int, victim: int, source: int) -> void:
	pending[victim] = now + Tuning.RESPAWN
	if source >= 0:
		score[sides[source]] += 1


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
