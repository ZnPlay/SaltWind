extends "res://tests/suite.gd"

var result_count := 0


func run() -> bool:
	var main := (load("res://game/main.tscn") as PackedScene).instantiate()
	tree.root.add_child(main)
	main.start_match(Tuning.T, false, seed_value)
	var game: MatchController = main.arena
	game.ended.connect(_on_result)
	for i in 120:
		await tree.physics_frame
		if game.phase == MatchController.Phase.READY:
			break
	if game.phase != MatchController.Phase.READY:
		check(false, "Map not ready for clock test")
		main.queue_free()
		await tree.process_frame
		return false

	# Avoid hitting the score limit. Leave both clocks and the movement of
	# all nine bots under the normal match controller for the whole game.
	for actor in game.actors:
		actor.weapon.delays[actor.weapon.kind] = Tuning.GAME_TICKS + 2
	var exact := true
	for i in Tuning.READY_TICKS:
		await tree.physics_frame
		exact = exact and game.ready_left == Tuning.READY_TICKS - i - 1 and game.tick == 0
	check(exact and game.phase == MatchController.Phase.PLAYING, "Full 180-tick countdown")
	exact = true
	for i in Tuning.GAME_TICKS:
		await tree.physics_frame
		exact = exact and game.tick == i + 1
		if game.tick < Tuning.GAME_TICKS:
			exact = exact and game.phase == MatchController.Phase.PLAYING
		if (i + 1) % (60 * Tuning.HZ) == 0:
			last_event = game.clock_text()
			print("CLOCK ", game.tick, " ", last_event, " actors=", game.actors.size(), " score=", game.rules.score)
	check(exact and game.tick == 28800 and game.clock_text() == "00:00", "All 28,800 ticks in order")
	check(game.phase == MatchController.Phase.RESULTS and main.results != null and result_count == 1
		and game.rules.reason == DeathmatchRules.Reason.TIME and game.rules.winner == -1
		and game.rules.score == PackedInt32Array([0, 0]), "Timeout produces one draw")
	await frames(200)
	check(game.tick == 28800 and result_count == 1 and game.actors.size() == 10
		and game.recovery_count == 0, "Results stay frozen for 200 more ticks without recovery")
	main.queue_free()
	await tree.process_frame
	return true


func _on_result(_serial: int) -> void:
	result_count += 1
