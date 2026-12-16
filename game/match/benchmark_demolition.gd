extends DemolitionRules

# A continuous, non-scoring benchmark reaches both objective phases even if
# every courier is busy. This class is never used in a playable match.
const INTERMISSION := 14 * Tuning.HZ


func finish_tick(session: int, event_round: int, now: int, intents: PackedInt32Array) -> bool:
	if super(session, event_round, now, intents):
		return true
	if site == NONE and now == deadline - Tuning.ROUND_TICKS + INTERMISSION:
		_activate(-1, (round_id - 1) % 2, now)
	return false


func match_over() -> bool:
	return false
