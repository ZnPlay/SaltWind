extends "res://tests/suite.gd"

const MAX_STEPS := 9 * (Tuning.READY_TICKS + Tuning.ROUND_TICKS + Tuning.ACTIVE_TICKS + Tuning.ROUND_BREAK) + 60


func run() -> bool:
	var main := (load("res://game/main.tscn") as PackedScene).instantiate()
	tree.root.add_child(main)
	for side in 2:
		main.prefs.data.mode = Tuning.DEMOLITION
		main.start_match(side, false, seed_value + side)
		var game: MatchController = main.arena
		game.automated_player = true
		await frames(8)
		check(game.phase == MatchController.Phase.READY and game.demolition != null, "Start demolition " + Tuning.TEAM_CODES[side])
		if not game.demolition:
			break
		var seen := 0
		for i in MAX_STEPS:
			await tree.physics_frame
			if game.demolition.history.size() > seen:
				seen += 1
				print("ROUND ", JSON.stringify(game.demolition.history[-1]))
			if game.phase == MatchController.Phase.RESULTS:
				break
		var r := game.demolition
		print("DEMOLITION side=", side, " ticks=", game.tick, " rounds=", seen, " score=", r.score,
			" activated=", r.activations, " disarmed=", r.disarms, " handoffs=", game.director.handoffs)
		check(main.results != null and r.match_over() and r.score[r.winner] == 5
			and seen >= 5 and seen <= 9, "First to five in at most nine rounds")
		check(seen == r.score[0] + r.score[1] and game.actors.size() == 10 and game.recovery_count == 0,
			"One point per round, no recovery")
		if main.results:
			main.results.replay_button.pressed.emit()
			await frames(8)
			check(main.arena.team == side and main.arena.demolition.round_id == 1
				and main.arena.actors.size() == 10, "Replay keeps mode and side")
		main.show_menu()
		await frames(4)
	main.queue_free()
	await tree.process_frame
	return true
