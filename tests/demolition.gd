extends "res://tests/suite.gd"

const SESSION := 55
const SIDES := [1, 1, 0, 0]
const IDLE := [-1, -1, -1, -1]
var rules: DemolitionRules
var now := 0


func run() -> bool:
	_cutoffs()
	_elimination()
	_interactions()
	_nine_rounds()
	var main := (load("res://game/main.tscn") as PackedScene).instantiate()
	tree.root.add_child(main)
	await _player_round(main)
	await _bot_objectives(main)
	await _solo_retake(main)
	main.queue_free()
	await tree.process_frame
	return true


func _reset() -> void:
	rules = DemolitionRules.new(SESSION, PackedInt32Array(SIDES))
	now = 0


func _step(actions: Array = IDLE) -> bool:
	now += 1
	return rules.finish_tick(SESSION, rules.round_id, now, PackedInt32Array(actions))


func _hold(count: int, actions: Array) -> void:
	for i in count:
		_step(actions)


func _exit(id: int) -> bool:
	return rules.record_exit(SESSION, rules.round_id, now + 1, id, rules.round_id, -1)


func _activate() -> void:
	_reset()
	_hold(Tuning.ACTIVATE, [1, -1, -1, -1])


func _cutoffs() -> void:
	_reset()
	check(rules.deadline == 10800 and Tuning.HZ == 60, "Round timer starts at three minutes")
	now = Tuning.ROUND_TICKS - 1
	check(_step() and rules.reason == DemolitionRules.Reason.TIME and not rules.detonated(),
		"No plant means no explosion at the round deadline")
	_reset()
	rules._activate(-1, 0, 0)
	now = Tuning.ACTIVE_TICKS - 1
	check(_step() and not rules.detonated(), "Synthetic benchmark site has no planter or explosion")
	_reset()
	now = Tuning.ROUND_TICKS - Tuning.ACTIVATE
	_hold(180, [0, -1, -1, -1])
	check(rules.site == 0 and rules.deadline - now == 1800 and rules.reason == DemolitionRules.Reason.NONE,
		"R03 activation on tick 10800 receives all 1800 ticks")
	_step()
	check(rules.deadline - now == 1799, "R03 deduct only on next step")
	_reset()
	now = Tuning.ROUND_TICKS - Tuning.ACTIVATE + 1
	_hold(179, [1, -1, -1, -1])
	check(rules.winner == Tuning.CT and rules.site == -1 and not _step([1, -1, -1, -1]), "R03 one tick late")
	for late in 2:
		_activate()
		now = rules.deadline - Tuning.DISARM + late
		_hold(300, [-1, -1, 1, -1])
		check(rules.winner == late and rules.disarms == 1 - late and rules.detonated() == (late == 1),
			"R04 disarm deadline + %d" % late)
	_activate()
	now = rules.deadline - Tuning.DISARM
	_hold(299, [-1, -1, 1, -1])
	_exit(2)
	_step([-1, -1, 1, -1])
	check(rules.winner == Tuning.T and rules.reason == DemolitionRules.Reason.EXPIRED, "R04 exit on last disarm tick cancels hold")


func _elimination() -> void:
	for active in 2:
		if active:
			_activate()
		else:
			_reset()
		for i in 4:
			_exit(i)
		check(_step() and rules.winner == active and not rules.detonated(), "R05 double elimination active=%d" % active)
	_activate()
	_exit(0)
	_exit(1)
	check(not _step() and rules.remaining[Tuning.T] == 0 and rules.site == 1, "R05 active without T continues")
	_hold(Tuning.DISARM, [-1, -1, -1, 1])
	check(rules.reason == DemolitionRules.Reason.DISARMED, "R05 CT can still finish")
	_reset()
	now = Tuning.ROUND_TICKS - 1
	_exit(2)
	_exit(3)
	check(_step() and rules.winner == Tuning.T and rules.reason == DemolitionRules.Reason.ELIMINATION,
		"R11 CT eliminated at 180s before expiry")


func _interactions() -> void:
	_reset()
	_hold(179, [1, 0, 1, -1])
	check(rules.progress == PackedInt32Array([179, 179, 0, 0]) and rules.site == -1, "R06 independent holds, CT cannot activate")
	check(not rules.finish_tick(SESSION, 1, now, PackedInt32Array(IDLE)) and rules.progress[0] == 179,
		"R06 duplicate tick ignored")
	_step([1, 0, -1, -1])
	check(rules.site == 1 and rules.activated_by == 0 and rules.activations == 1, "R06 lower id wins across A and B")
	_step([0, 0, 0, 1])
	check(rules.progress == PackedInt32Array([0, 0, 0, 1]), "R06 only correct team and site")
	_reset()
	_hold(90, [1, -1, -1, -1])
	_step()
	_step([1, -1, -1, -1])
	check(rules.progress[0] == 1, "R06 release restarts")
	_step([0, -1, -1, -1])
	check(rules.progress[0] == 1, "R06 changing site loses progress")
	_hold(178, [0, -1, -1, -1])
	_exit(0)
	check(not _step([0, -1, -1, -1]) and rules.site == -1 and rules.progress[0] == 0,
		"Exit processed before activation")


func _nine_rounds() -> void:
	_reset()
	for i in 9:
		var winner := i % 2
		var a := 0 if winner == Tuning.CT else 2
		check(_exit(a) and not _exit(a) and _exit(a + 1) and _step() and not _step(),
			"Round %d contains only two valid exits and one score" % (i+1))
		if i < 8:
			check(rules.next_round() and not rules.next_round() and rules.remaining == PackedInt32Array([2,2])
				and not rules.record_exit(SESSION, i+1, now, a, i+2, -1), "Reset and ignore old round %d" % (i+1))
	check(rules.match_over() and not rules.next_round() and rules.round_id == 9
		and rules.history.size() == 9 and rules.score == PackedInt32Array([5, 4]), "R07 no tenth round")
	check(rules.deaths == PackedInt32Array([5,5,4,4]), "Statistics persist across rounds")


func _defensive_orders(game: MatchController) -> Array:
	var orders := []
	for bot: BotController in game.director.squads[Tuning.CT]:
		orders.append([bot.objective, bot.post, bot.watch, bot.via])
	return orders


func _player_round(main: Node) -> void:
	main.prefs.data.difficulty = Tuning.MEDIUM
	main.menu.show_setup()
	main.menu._mode(Tuning.DEMOLITION)
	main.menu._choose(Tuning.T)
	main.menu.start_button.pressed.emit()
	await frames(8)
	var game: MatchController = main.arena
	var r := game.demolition
	check(r != null and game.market.get_node("Zones").visible and game.team == 1, "Menu starts T with zones")
	if not r:
		return
	var first_site := game.director.chosen
	var opening := _defensive_orders(game)
	var sites := game.market.layout.active_sites.duplicate()
	game.director.chosen = 1 - first_site
	game.director._position_team(Tuning.CT)
	check(_defensive_orders(game) == opening, "CT cannot see the secret T choice on the same public sites")
	game.director.chosen = first_site
	var posts := {}
	for bot: BotController in game.director.squads[Tuning.CT]:
		if game.market.layout.fits(bot.post) and bot.watch.is_finite():
			posts[bot.post] = true
	check(posts.size() == 5, "Five distinct defensive positions with clear standing room and watch directions")
	var point := game.market.layout.zone_center(0)
	game.player.position = point
	game.ready_left = 2
	await frames(5)
	Input.action_press("sw_use")
	await frames(25)
	var held := r.progress[0]
	main.pause_game()
	var stamp := game.tick
	await frames(600)
	check(held > 0 and r.progress[0] == held and game.tick == stamp, "R08 hold paused 600 steps")
	main.resume_game()
	await frames(1)
	check(r.progress[0] == 0 and game.tick == stamp + 1, "R08 no buffered hold after resume")
	Input.action_press("sw_use")
	await frames(4)
	game.player.position = point + Vector3.BACK * (Tuning.PLANT_RADIUS + 0.01)
	await frames(1)
	check(r.progress[0] == 0, "R06 leave zone discards hold")
	game.player.position = point + Vector3.BACK * Tuning.PLANT_RADIUS
	await frames(1)
	check(r.progress[0] == 1, "R06 return at exact zone boundary")
	Input.action_press("sw_fire")
	await frames(1)
	check(r.progress[0] == 0, "R06 another action cancels hold")
	Input.action_release("sw_fire")
	await frames(180)
	check(r.site == 0 and r.activated_by == 0 and r.deadline - game.tick == 1800
		and game.clock_text() == "00:30" and game.director.assigned.actor.team == 0,
		"Player activation switches Bot task on same step")
	var marker := r.device_position
	check(marker.is_equal_approx(game.player.position) and game.director.assigned.objective == marker,
		"Device and retaking operator follow the actual installation rather than the center")
	var layout := game.market.layout
	check(r.interaction_zone(layout, point) == DemolitionRules.NONE
		and r.interaction_zone(layout, marker + Vector3.UP * 1.68) == DemolitionRules.NONE
		and r.interaction_zone(layout, marker + Vector3.LEFT * (Tuning.DISARM_RADIUS + 0.01)) == DemolitionRules.NONE,
		"Wrong end of the same circle, wrong elevation and excessive distance cannot disarm")
	var outer := marker + Vector3.BACK * (Tuning.DISARM_RADIUS - 0.01)
	check(layout.zone_index(outer) == -1 and r.interaction_zone(layout, outer) == 0,
		"Device at outer rim can be disarmed from immediately outside the circle")
	check(main.hud._objective_caption().contains("保護目標") and main.hud._zone_color(0) == SwUI.GOLD,
		"Active T objective has a live instruction and marker")
	stamp = game.tick
	main.pause_game()
	await frames(600)
	check(game.tick == stamp and r.deadline - game.tick == Tuning.ACTIVE_TICKS, "R08 active countdown frozen")
	main.resume_game()
	await frames(1)
	check(game.tick == stamp + 1 and not Input.is_action_pressed("sw_use"), "Resume no catch-up")
	game.player.eliminate()
	game._record_exit(game.player, game.actors[5])
	await frames(1)
	var first := game.watching
	var key := InputEventKey.new()
	key.keycode = KEY_RIGHT
	key.pressed = true
	game.handle(key)
	check(first > 0 and first != game.watching and game.view_actor().team == game.team, "Watch living teammate, cycle right")
	key.keycode = KEY_LEFT
	game.handle(key)
	check(game.watching == first, "Cycle left")
	for id in range(1,5):
		game.actors[id].eliminate()
		game._record_exit(game.actors[id], null)
	await frames(2)
	check(game.watching == -1 and game.phase == MatchController.Phase.PLAYING, "No allied survivor uses site camera")
	r.deadline = game.tick + 1
	await frames(1)
	check(r.detonated() and game.blast_position == marker and not game.market.get_node("Zones").visible,
		"The blast uses the exact offset plant and clears the device")
	check(game.phase == MatchController.Phase.ROUND_END and game.round_left == 240, "Round break starts with four seconds")
	check(main.hud._objective_caption() == r.reason_text() and main.hud._zone_color(0) != SwUI.GOLD,
		"Expired site replaces the T instruction with the result")
	await frames(239)
	check(game.round_left == 1 and game.player.hp == 0, "No early respawn")
	await frames(1)
	check(game.phase == MatchController.Phase.READY and game.ready_left == 180 and game.watching == -1 and r.site == -1
		and not r.device_position.is_finite() and not game.blast_position.is_finite()
		and game.player.hp == 100 and game.player.weapon.ammo == 30 and game.actors.size() == 10 and game.player.life == 2
		and game.player.position == game.market.layout.starts[Tuning.T][0] and r.deaths[0] == 1 and r.score[1] == 1,
		"Eliminated player returns next round, persistent score and stats")
	check(_defensive_orders(game) != opening, "Defenders respond to the new public draw")
	for i in 2:
		var flag := game.market.get_node("Zones").get_child(i) as Node3D
		check(layout.active_sites[i] != sites[i] and layout.zone_center(i) == flag.position
			and layout.zone_index(layout.center(sites[i])) == -1,
			"Marker and activation move together on the next round %d" % i)
	await frames(180)
	check(game.phase == MatchController.Phase.PLAYING and r.deadline - game.tick == 10800
		and game.clock_text() == "03:00", "Fresh three-minute clock")
	check(main.hud._objective_caption().contains("啟動目標") and main.hud._zone_color(0) == SwUI.SEA,
		"Next round restores the T objective and inactive site colours")
	check(game.director.chosen == 1 - first_site, "Both scheduled sites in a round pair")
	main.show_menu()
	await frames(3)


func _bot_objectives(main: Node) -> void:
	main.start_match(Tuning.CT, false, seed_value)
	await frames(8)
	var game: MatchController = main.arena
	var old := game.director.assigned
	var selected := game.market.layout.zone_center(game.director.chosen)
	var helpers := 0
	for bot: BotController in game.director.squads[Tuning.T]:
		if bot.objective != selected:
			helpers += 1
	check(old.objective == selected and old.operator and helpers in [1, 2], "T covers both sites with one operator")
	var ct: Array = game.director.squads[Tuning.CT]
	var independent := true
	for i in ct.size():
		independent = independent and not ct[i].operator and ct[i].objective == game.market.layout.zone_center(i % 2)
	check(independent, "CT assignments are independent of the hidden choice")
	old.actor.eliminate()
	game._record_exit(old.actor, null)
	game.director.update(-1, game.tick)
	var replacement := game.director.assigned
	check(replacement != old and replacement.operator and game.director.handoffs == 1, "R06 operator reassigned")
	# Keep all actors present but disable contacts, so only navigation and interaction can win.
	for actor in game.actors:
		actor.weapon.delays[actor.weapon.kind] = Tuning.GAME_TICKS
	for i in 4500:
		await tree.physics_frame
		if game.phase == MatchController.Phase.ROUND_END:
			break
	var r := game.demolition
	check(r.activated_by >= 0 and r.disarmed_by >= 0 and r.activations == 1 and r.disarms == 1
		and r.reason == DemolitionRules.Reason.DISARMED, "Bots reach, activate, and disarm under their own control")
	check(main.hud._objective_caption() == r.reason_text() and main.hud._zone_color(r.site) != SwUI.GOLD,
		"Disarmed site replaces the CT instruction with the result")
	print("TASKS ", JSON.stringify(r.history))
	main.show_menu()
	await frames(3)


func _solo_retake(main: Node) -> void:
	main.prefs.data.mode = Tuning.DEMOLITION
	main.prefs.data.team = Tuning.CT
	main.prefs.data.allies = false
	main.start_match(Tuning.CT, false, seed_value)
	await frames(8)
	var game: MatchController = main.arena
	var carrier := game.director.assigned
	var ruleset := game.demolition
	var layout := game.market.layout
	var site := game.director.chosen
	var center := layout.zone_center(site)
	var lane := Vector3.BACK if site == 0 else Vector3.FORWARD
	var spot := center + lane * (Tuning.PLANT_RADIUS - 0.4)
	# Leave only the planter moving. Use real bot interaction, physics and
	# player input so the test also covers the match controller's intent gate.
	game._controllers.clear()
	game._controllers.append(carrier)
	var home := carrier.actor.position
	carrier.actor.position = spot
	carrier.actor.weapon.delays[carrier.actor.weapon.kind] = Tuning.GAME_TICKS
	carrier.assign_post(spot, spot, Tuning.PLANT_RADIUS, true)
	game.player.position = center
	game.ready_left = 1
	await frames(Tuning.ACTIVATE + 12)
	game._controllers.clear()
	check(ruleset.site == site and ruleset.device_position.distance_to(spot) < 0.05
		and game.director.assigned == null and ruleset.remaining[Tuning.CT] == 1,
		"Solo CT has no invisible helper at the device")
	carrier.actor.position = home
	Input.action_press("sw_use")
	await frames(8)
	check(ruleset.progress[0] == 0, "Holding use at the center cannot disarm a distant device")
	var outside := spot + lane * 1.0
	game.player.position = outside
	await frames(10)
	check(layout.zone_index(outside) == -1 and ruleset.progress[0] > 0, "Near the device from outside the rim")
	game.player.position = center
	await frames(2)
	check(ruleset.progress[0] == 0, "Moving away loses the hold even inside the site")
	game.player.position = outside
	await frames(Tuning.DISARM + 5)
	Input.action_release("sw_use")
	check(not game.blast_position.is_finite(), "A successful CT retake prevents the explosion")
	check(ruleset.disarmed_by == 0 and ruleset.reason == DemolitionRules.Reason.DISARMED,
		"Solo CT can complete a five-second disarm")
	main.show_menu()
	await frames(3)
