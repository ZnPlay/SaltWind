class_name HostageRules
extends RoundRules

enum Reason { NONE, ELIMINATION, TIME, RESCUED, KILLED }
var shelter: MarketBuilding
var captive := Vector3.INF
var extraction := Vector3.INF
var carrier := NONE
var hp := Tuning.HP
var killed_by := NONE
var rescues := 0
var _rooms: Array[MarketBuilding] = []
var _first_upper := false


func _init(serial: int, teams: PackedInt32Array, layout: MarketLayout, match_seed: int) -> void:
	super(serial, teams, Tuning.HOSTAGE_TICKS)
	extraction = layout.center("CT")
	# Choose a different shop, residence or public building each round.
	# Small transit shops near the spawn exits stay available for flanking.
	var rng := RandomNumberGenerator.new()
	rng.seed = match_seed ^ 0x51C0
	_first_upper = rng.randi_range(0, 1) == 1
	var pool := layout.shelters.duplicate()
	while not pool.is_empty():
		_rooms.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	_place()


func _place() -> void:
	hp = Tuning.HP
	killed_by = NONE
	carrier = NONE
	var slot := (round_id - 1) % _rooms.size()
	shelter = _rooms[slot]
	var upper := _first_upper != (slot % 2 == 1)
	var cycle := (round_id - 1) / _rooms.size()
	captive = shelter.room(upper if cycle % 2 == 0 else not upper)


func next_round() -> bool:
	if not super():
		return false
	_place()
	return true


func _on_exit(now: int, victim: int, source: int) -> void:
	super(now, victim, source)
	if victim == carrier:
		# Never leave an unattended hostage in a street, on stairs, or in
		# the extraction zone. The original indoor room remains secured.
		carrier = NONE
		progress.fill(0)


# Contacts are collected before damage is resolved. A shooter who died on
# this tick still owns their shot. Only the first lethal contact counts.
func take_hit(session: int, event_round: int, now: int, source: int, damage: int) -> bool:
	if session != match_id or event_round != round_id or now <= last_tick or reason != Reason.NONE \
			or hp == 0 or damage <= 0 or source < 0 or source >= sides.size():
		return false
	hp = maxi(0, hp - damage)
	if hp == 0:
		killed_by = source
		progress.fill(0)
	return true


func can_secure(actor: SaltActor) -> bool:
	if hp <= 0 or reason != Reason.NONE or carrier != NONE or actor.team != Tuning.CT or actor.hp <= 0 \
			or not actor.is_on_floor() or actor.position.distance_squared_to(captive) > Tuning.RESCUE_RADIUS ** 2:
		return false
	var query := PhysicsRayQueryParameters3D.create(actor.eye(), captive + Vector3.UP * 0.86, Tuning.WORLD)
	return actor.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func finish_tick(session: int, event_round: int, now: int, intents: PackedInt32Array,
		actors: Array[SaltActor]) -> bool:
	if not _accept_tick(session, event_round, now):
		return false
	assert(intents.size() == sides.size() and actors.size() == sides.size())
	# Resolve a casualty before extraction, the clock or a simultaneous wipe.
	if killed_by != NONE:
		return _end(1 - sides[killed_by], Reason.KILLED)
	if remaining[Tuning.CT] == 0:
		return _end(Tuning.T, Reason.ELIMINATION)
	# A cleared building still needs an extraction. Arrival on the last
	# playable tick counts. A late tick cannot turn a timeout into a win.
	if now > deadline:
		return _end(Tuning.T, Reason.TIME)
	if carrier == NONE:
		for id in sides.size():
			if not alive[id] or intents[id] == NONE or not can_secure(actors[id]):
				progress[id] = 0
				continue
			progress[id] += 1
			if progress[id] >= Tuning.SECURE:
				carrier = id
				actors[id].carrying_hostage = true
				progress.fill(0)
				break
	else:
		var runner := actors[carrier]
		if runner.is_on_floor() and runner.position.distance_squared_to(extraction) <= Tuning.EXTRACTION_RADIUS ** 2:
			rescues += 1
			return _end(Tuning.CT, Reason.RESCUED)
	if now >= deadline:
		return _end(Tuning.T, Reason.TIME)
	return false


func _end(side: int, why: Reason) -> bool:
	return _award(side, why, {"location": shelter.title, "upper": captive.y > 0, "carrier": carrier,
		"hostage_hp": hp, "killed_by": killed_by, "killer_team": sides[killed_by] if killed_by >= 0 else NONE})


func reason_text() -> String:
	match reason:
		Reason.KILLED: return Tuning.TEAM_NAMES[sides[killed_by]] + "殺害人質"
		Reason.RESCUED: return "人質已安全撤離"
		Reason.TIME: return "時間到，人質未撤離"
		Reason.ELIMINATION: return Tuning.TEAM_NAMES[1 - winner] + "全員出局"
	return ""
