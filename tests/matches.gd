extends "res://tests/suite.gd"

const MAIN := preload("res://game/main.tscn")
const MAX_PHYSICS_FRAMES := Tuning.GAME_TICKS + Tuning.READY_TICKS + 120
var pilot: BotController
var pilot_life := -1
var report: FileAccess
var result_signals := 0
var previous_energy := Tuning.CAPACITY


func run() -> bool:
	DirAccess.make_dir_recursive_absolute("user://reports")
	report = FileAccess.open("user://reports/tdm-%d.jsonl" % seed_value, FileAccess.WRITE)
	if not report:
		check(false, "Cannot create match report")
		return false
	var main := MAIN.instantiate()
	tree.root.add_child(main)
	for side in 2:
		for i in 3:
			await _full_match(main, side, seed_value + i)
			if not failures.is_empty():
				break
		if not failures.is_empty():
			break
	if failures.is_empty():
		await _cycles(main)
	report.close()
	main.queue_free()
	await tree.process_frame
	return true


func _drive(game: MatchController) -> ActorCommand:
	if pilot_life != game.player.life:
		pilot_life = game.player.life
		pilot.reset()
		previous_energy = Tuning.CAPACITY
	if previous_energy > game.player.energy:
		pilot.brain.new_error()
	previous_energy = game.player.energy
	if BotPerception.scheduled(game.player.actor_id, game.tick):
		pilot.brain.perceive(BotPerception.observe(game.player, game.actors, game.tick),
			BotPerception.listen(game.player, game.sounds, game.tick), game.tick)
	return pilot.sample(game.tick)


func _on_end(_serial: int) -> void:
	result_signals += 1


func _full_match(main: Node, side: int, value: int) -> void:
	last_event = "TDM %s %d" % [Tuning.TEAM_CODES[side], value]
	main.start_match(side, false, value)
	var game: MatchController = main.arena
	await frames(8)
	if game.phase != MatchController.Phase.READY:
		check(false, "Map not ready")
		return
	game.ended.connect(_on_end)
	result_signals = 0
	pilot_life = -1
	pilot = BotController.new(game.player, game.market.layout.goals, value + 3511)
	game.pilot = _drive
	for i in MAX_PHYSICS_FRAMES:
		await tree.physics_frame
		if game.phase == MatchController.Phase.RESULTS:
			break
	var rules := game.rules
	var kills := PackedInt32Array([0, 0])
	var repaths := pilot.navigator.repaths
	var failures_to_move := pilot.lost_paths
	for bot in game.bots:
		repaths += bot.navigator.repaths
		failures_to_move += bot.lost_paths
	for actor in game.actors:
		kills[actor.team] += rules.eliminations[actor.actor_id]
	var summary := {
		"mode": "tdm", "team": Tuning.TEAM_CODES[side], "seed": value,
		"score": Array(rules.score), "tick": game.tick, "reason": rules.reason_text(),
		"recovery": game.recovery_count, "expanded": game.spawns.fallback_count,
		"repaths": repaths, "replans": failures_to_move, "player": rules.eliminations[0],
		"signals": result_signals, "actors": game.actors.size(),
	}
	print("MATCH ", JSON.stringify(summary))
	report.store_line(JSON.stringify(summary))
	report.flush()
	check(game.tick <= Tuning.GAME_TICKS and game.tick > 0 and game.phase == MatchController.Phase.RESULTS and
		(result_signals == 1 and main.results != null), "Complete %s %d" % [summary.team, value])
	check(rules.score == kills and game.tdm.pending.is_empty() and game.recovery_count == 0, "Valid score and no escape")
	check(game.bots.size() == 9 and game.actors.size() == 10 and rules.pulses[0] > 0, "Simulated player plus nine")
	if main.results:
		game.pilot = Callable()
		pilot = null
		main.results.replay_button.pressed.emit()
		await frames(6)
		var fresh: MatchController = main.arena
		check(fresh.phase == MatchController.Phase.READY and fresh.actors.size() == 10 and fresh.bots.size() == 9 and
			fresh.team == side and fresh.rules.score == PackedInt32Array([0,0]), "Replay has ten and resets")
	main.show_menu()
	await frames(3)


func _cycles(main: Node) -> void:
	var counts: Array[int] = []
	var usage: Array[int] = []
	var valid := true
	var twenty_signals := 0
	for i in 20:
		var side := i % 2
		main.menu.show_setup()
		main.menu._choose(side)
		main.menu.start_button.pressed.emit()
		await frames(6)
		var session: MatchController = main.arena
		valid = valid and session.actors.size() == 10 and session.bots.size() == 9 and session.team == side
		valid = valid and session.ended.get_connections().size() == 1 and session.spawns._candidates.size() == 40
		var weak_session: WeakRef = weakref(session)
		session.ready_left = 1
		await frames(3)
		if i % 3 == 0:
			main.pause_game()
			main.resume_game()
		session.tick = Tuning.GAME_TICKS - 1
		await frames(2)
		twenty_signals += int(main.results != null)
		if i % 2:
			main.results.setup.emit()
			valid = valid and main.menu.setting_up and main.menu.side == side
			main.menu.show_home()
		else:
			main.results.home.emit()
		await frames(4)
		valid = valid and weak_session.get_ref() == null and not tree.paused
		counts.append(tree.get_node_count())
		usage.append(OS.get_static_memory_usage())
	print("CYCLES nodes=",counts," bytes=",usage)
	check(valid and twenty_signals == 20, "R10 twenty returns, one live session and connection")
	check(counts.min() == counts.max(), "R10 no node or timer growth")
	check(usage[-1] - usage[2] < 2 * 1024 * 1024, "R10 static memory delta <2 MiB after warm-up")
