extends "res://tests/suite.gd"


func run() -> bool:
	var main := (load("res://game/main.tscn") as PackedScene).instantiate()
	tree.root.add_child(main)
	await _cycles(main)
	main.queue_free()
	await tree.process_frame
	return true


func _cycles(main: Node) -> void:
	var counts: Array[int] = []
	var usage: Array[int] = []
	var valid := true
	var twenty_signals := 0
	for i in 20:
		var side := (i >> 1) % 2
		var allies := i % 8 < 4
		main.menu.show_setup()
		main.menu._choose(side)
		main.menu._mode(i % Tuning.MODES.size())
		main.menu._difficulty(i % Tuning.LEVELS.size())
		if main.menu.allies != allies:
			main.menu._toggle_allies()
		main.menu.start_button.pressed.emit()
		await frames(6)
		var session: MatchController = main.arena
		var count := 10 if allies else 6
		valid = valid and session.actors.size() == count and session.bots.size() == count - 1 and session.team == side
		valid = valid and session.rules.sides.count(side) == count - 5 and session.rules.sides.count(1 - side) == 5
		for bot in session.bots:
			valid = valid and bot.brain.level == i % Tuning.LEVELS.size() and (allies or bot.actor.team != side)
		valid = valid and session.ended.get_connections().size() == 1 and session.spawns._candidates.size() == 40
		var weak_session: WeakRef = weakref(session)
		session.ready_left = 1
		await frames(3)
		if i % 3 == 0:
			main.pause_game()
			main.resume_game()
		if session.rounds:
			session.rounds.score[Tuning.T if session.hostage else Tuning.CT] = Tuning.ROUND_LIMIT - 1
			session.rounds.deadline = session.tick + 1
			await frames(1)
			valid = valid and session.phase == MatchController.Phase.ROUND_END
			session.round_left = 1
		else:
			session.tick = Tuning.GAME_TICKS - 1
		await frames(2)
		twenty_signals += int(main.results != null)
		if i % 2:
			main.results.setup.emit()
			valid = valid and main.menu.setting_up and main.menu.side == side and main.menu.mode == i % Tuning.MODES.size() and main.menu.difficulty == i % Tuning.LEVELS.size()
			valid = valid and main.menu.allies == allies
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
