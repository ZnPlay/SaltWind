class_name DemolitionRules
extends RoundRules

enum Reason { NONE, ELIMINATION, TIME, EXPIRED, DISARMED }
var site := NONE
var device_position := Vector3.INF
var working_site := PackedInt32Array()
var activated_by := -1
var disarmed_by := -1
var activations := 0
var disarms := 0


func _init(serial: int, teams: PackedInt32Array) -> void:
	super(serial, teams)
	working_site.resize(sides.size())
	_clear_round()


func _clear_round() -> void:
	site = NONE
	device_position = Vector3.INF
	activated_by = -1
	disarmed_by = -1
	working_site.fill(NONE)


func next_round() -> bool:
	if not super():
		return false
	_clear_round()
	return true


# The benchmark can activate a site without a carrier. Only a real plant
# that reaches expiry should trigger the camera cut, blast and sound.
func detonated() -> bool:
	return reason == Reason.EXPIRED and activated_by >= 0 and site != NONE


func _on_exit(now: int, victim: int, source: int) -> void:
	super(now, victim, source)
	working_site[victim] = NONE


func interaction_zone(layout: MarketLayout, feet: Vector3) -> int:
	if site == NONE:
		return layout.zone_index(feet)
	return site if layout.can_reach_device(feet, device_position) else NONE


func eligible(side: int, zone: int) -> bool:
	if zone < 0 or zone > 1 or reason != Reason.NONE:
		return false
	return side == Tuning.T if site == NONE else side == Tuning.CT and zone == site


static func pulse_interval(left: int) -> int:
	if left <= 3 * Tuning.HZ:
		return Tuning.HZ / 4
	return Tuning.HZ / 2 if left <= 10 * Tuning.HZ else Tuning.HZ


func duration() -> int:
	return Tuning.ACTIVATE if site == NONE else Tuning.DISARM


# A single snapshot after all contacts. An actor can add at most one tick to their own hold.
func finish_tick(session: int, event_round: int, now: int, intents: PackedInt32Array) -> bool:
	if not _accept_tick(session, event_round, now):
		return false
	assert(intents.size() == sides.size())
	var completed := -1
	for id in sides.size():
		var zone := intents[id]
		if not alive[id] or not eligible(sides[id], zone):
			progress[id] = 0
			working_site[id] = NONE
			continue
		if working_site[id] != zone:
			working_site[id] = zone
			progress[id] = 0
		progress[id] += 1
		if progress[id] == duration() and completed < 0:
			completed = id
	if completed >= 0:
		if site != NONE:
			disarmed_by = completed
			disarms += 1
			return _end(Tuning.CT, Reason.DISARMED)
		_activate(completed, intents[completed], now)
	if site == NONE and remaining[Tuning.T] == 0:
		return _end(Tuning.CT, Reason.ELIMINATION)
	if remaining[Tuning.CT] == 0:
		return _end(Tuning.T, Reason.ELIMINATION)
	if now >= deadline:
		return _end(Tuning.CT, Reason.TIME) if site == NONE else _end(Tuning.T, Reason.EXPIRED)
	return false


func _activate(actor_id: int, zone: int, now: int) -> void:
	activated_by = actor_id
	activations += 1
	site = zone
	deadline = now + Tuning.ACTIVE_TICKS
	progress.fill(0)
	working_site.fill(NONE)


func _end(team: int, why: Reason) -> bool:
	return _award(team, why, {"site": site, "activated_by": activated_by, "disarmed_by": disarmed_by})


func reason_text() -> String:
	match reason:
		Reason.ELIMINATION:
			if remaining[0] + remaining[1] == 0:
				return "雙方全員出局，目標已啟動" if site != NONE else "雙方全員出局，目標未啟動"
			return Tuning.TEAM_NAMES[1 - winner] + "全員出局"
		Reason.TIME: return "時間到，目標未啟動"
		Reason.EXPIRED: return "目標倒數結束"
		Reason.DISARMED: return "目標已解除"
	return ""
