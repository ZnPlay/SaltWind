extends "res://tests/suite.gd"


func run() -> bool:
	_tracking()
	await _screen()
	var main := (load("res://game/main.tscn") as PackedScene).instantiate()
	tree.root.add_child(main)
	await _squads(main)
	for level in [Tuning.HARD, Tuning.EXPERT]:
		await _objectives(main, level)
	main.queue_free()
	await tree.process_frame
	return true


func _tracking() -> void:
	for level in 4:
		var brain := BotBrain.new(seed_value, level)
		var radio := SquadRadio.new()
		var contact := {"id": 9, "point": Vector3(7, 1.2, -8), "head": Vector3(7, 1.6, -8), "tick": 0}
		brain.perceive(contact, Vector3.INF, 0)
		brain.advance(0)
		radio.report(brain, 0)
		check(not radio.read(brain.response_at).is_finite(), "Observation cannot bypass delay %d" % level)
		var now := 60
		contact.tick = now
		brain.perceive(contact, Vector3.INF, now)
		brain.advance(now)
		radio.report(brain, now)
		contact.point.x += 0.48
		contact.tick += Tuning.THINK_EVERY
		contact.erase("head")
		brain.perceive(contact, Vector3.INF, contact.tick)
		brain.aim_high = true
		var estimated := brain.aim_point(contact.tick + 3)
		var tactical := level >= Tuning.HARD
		check((estimated.x > contact.point.x) == tactical and estimated.y == contact.point.y and
			estimated.x - contact.point.x <= Tuning.SPEED * 3.0 / Tuning.HZ, "Lead from successive positions only %d" % level)
		check(not radio.read(now + brain.min_delay - 1).is_finite(), "No instantaneous report %d" % level)
		var snapshot := radio.read(now + brain.min_delay)
		check((snapshot.is_equal_approx(Vector3(7, 1.2, -8)) if tactical else not snapshot.is_finite()),
			"Only tactical levels relay an immutable position %d" % level)
		brain.perceive({}, Vector3.INF, contact.tick + 6)
		brain.advance(contact.tick + 6)
		check(not brain.visible and not brain.observed_head.is_finite() and brain.velocity_estimate.is_zero_approx()
			and brain.aim_point(contact.tick + 7) == brain.last_point, "No extrapolation through cover %d" % level)
		check(not radio.read(now + brain.memory).is_finite(), "Report expires at original observation deadline %d" % level)
		for i in 4:
			brain.fired(Weapons.Kind.RIFLE, 80 + 8 * i)
		check((brain.resume_fire > 112) == tactical, "Only high tiers pause after a burst %d" % level)
		brain.clear()
		check(brain.resume_fire == 0 and brain.burst == 0 and not brain.aim_high, "Reset aim state %d" % level)


func _screen() -> void:
	var yard := PracticeYard.new()
	tree.root.add_child(yard)
	var roster: Array[SaltActor] = [SaltActor.new(), SaltActor.new()]
	for id in roster.size():
		roster[id].configure(id, id, "Target", false)
		yard.add_child(roster[id])
		roster[id].spawn(Vector3(0, 0, 6 - 12 * id), PI * id)
	await frames(2)
	var view := BotPerception.observe(roster[0], roster, 1, true)
	check(view.has("head") and view.point.y < view.head.y, "Independent visible torso and head")
	yard._solid(Vector3(0, 2.0, 0), Vector3(2, 1, 0.2), Color.GRAY)
	await frames(2)
	view = BotPerception.observe(roster[0], roster, 7, true)
	check(view.has("point") and not view.has("head"), "Visible torso never reveals a screened head")
	yard.queue_free()
	await tree.process_frame


func _squads(main: Node) -> void:
	main.prefs.data.mode = Tuning.TDM
	main.prefs.data.difficulty = Tuning.EXPERT
	main.start_match(Tuning.CT, false, seed_value)
	await frames(8)
	var game: MatchController = main.arena
	var lanes := {}
	var teams_ok := true
	for bot in game.bots:
		teams_ok = teams_ok and bot.brain.level == Tuning.EXPERT and bot.radio == game._radios[bot.actor.team]
		if bot.actor.team == Tuning.T:
			lanes[bot.initial_goal] = true
	check(teams_ok and lanes.size() == 5 and game._radios[0] != game._radios[1],
		"Both sides use expert AI with separate radio channels")
	var ai := game.bots[4]
	var mark := ai.actor.eye() + Vector3.RIGHT * 10
	var contact := {"id": 1, "point": mark, "tick": 0}
	ai.brain.perceive(contact, Vector3.INF, 0)
	ai.brain.error = Vector2.ZERO
	ai.brain.response_at = 19
	var command := ai.sample(19)
	check(command.focus and not command.fire, "Distant contact waits for the sight")
	command = ai.sample(24)
	check(command.fire, "Aligned contact opens fire")
	ai.brain.resume_fire = 41
	command = ai.sample(32)
	check(not command.fire and command.move.length() > 0.5, "Side step during recovery")
	command = ai.sample(41)
	check(command.fire and command.move.length() < 0.25, "Brake before next burst")
	ai.actor.weapon.magazines[0] = 0
	check(ai.sample(42).slot == Weapons.Slot.SIDEARM, "Close empty primary prompts emergency sidearm")
	ai.actor.weapon.draw(Weapons.Slot.SIDEARM)
	ai.actor.weapon.draw_left = 0
	ai.brain.perceive({}, Vector3.INF, 43)
	command = ai.sample(86)
	check(command.slot == Weapons.Slot.PRIMARY and not command.fire, "Switch back after disengaging")
	ai.brain.clear()
	ai.actor.weapon.reset(seed_value)
	contact.tick = 100
	ai.brain.perceive(contact, Vector3.INF, 100)
	ai.brain.response_at = 100
	ai.radio.report(ai.brain, 100)
	var other := game.bots[8]
	var report := ai.radio.read(120)
	check(report == mark and not other.sample(124).fire and not other.brain.visible, "Shared sighting cannot authorize a shot")
	var opposite := game.bots[7]
	check(opposite._approach(mark).distance_to(other._approach(mark)) > 5.0, "Wing pair investigate different sides")
	main.show_menu()
	await frames(4)


func _objectives(main: Node, level: int) -> void:
	main.prefs.data.mode = Tuning.DEMOLITION
	main.start_match(Tuning.CT, false, seed_value + level)
	var game: MatchController = main.arena
	game.automated_player = true
	game.levels = PackedInt32Array([level, level])
	await frames(9)
	var director := game.director
	var nav := game.get_world_3d().navigation_map
	for site: String in ObjectiveDirector.GUARDS:
		var points: Array = ObjectiveDirector.GUARDS[site].duplicate()
		points.append(ObjectiveDirector.PLANT[site])
		var valid := true
		for point: Vector3 in points:
			var snapped := NavigationServer3D.map_get_closest_point(nav, point)
			valid = valid and snapped.distance_to(point) < 0.01
		check(valid, "Guards and operators stand on the navmesh %d/%s" % [level, site])
	var saved := PackedVector3Array()
	for agent: BotController in director.squads[Tuning.CT]:
		saved.append(agent.post)
	director.chosen = 1 - director.chosen
	director._position_team(Tuning.CT)
	var later := PackedVector3Array()
	for agent: BotController in director.squads[Tuning.CT]:
		later.append(agent.post)
	director.chosen = 1 - director.chosen
	check(saved == later and director.reserve != null, "Defenders cannot read planned site %d" % level)
	var via := 0
	for agent: BotController in director.squads[Tuning.T]:
		via += int(agent.via.is_finite())
	check(director.assigned.post == ObjectiveDirector.PLANT[director.layout.active_sites[director.chosen]] and via == 1,
		"One screened operator and a split route %d" % level)
	var scout: BotController = director.squads[Tuning.CT][0]
	var contact := {"id": 8, "point": game.market.layout.zone_center(1), "tick": 0}
	scout.brain.perceive(contact, Vector3.INF, 0)
	scout.brain.response_at = 0
	scout.radio.report(scout.brain, 0)
	director.update(-1, 0)
	check(director.rotations == 0, "No rotation before report %d" % level)
	director.update(-1, 18)
	check(director.rotations == 1 and director.reserve.objective == contact.point, "Delayed reserve rotation %d" % level)
	for pawn in game.actors:
		pawn.weapon.delays[pawn.weapon.kind] = Tuning.GAME_TICKS
	for i in 4500:
		await tree.physics_frame
		if game.phase == MatchController.Phase.ROUND_END:
			break
	var r := game.demolition
	check(r.activated_by >= 0 and r.disarmed_by >= 0 and r.reason == DemolitionRules.Reason.DISARMED,
		"Tactical squads activate and disarm without relying on eliminations %d" % level)
	check(director.expired_tasks == 0 and game.recovery_count == 0, "Valid navigation and assignment %d" % level)
	game.round_left = 1
	await frames(1)
	check(not scout.radio.read(game.tick + 1).is_finite(), "Clear tactical messages between rounds %d" % level)
	main.show_menu()
	await frames(4)
