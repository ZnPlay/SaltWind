extends SceneTree

# Measure the intervals around normal playing ticks without rendering.
# Run on each original PCK separately. Never interpret this as rendered FPS.
const WARMUP := 300
const SAMPLES := 2400


func _initialize() -> void:
	var options := OS.get_cmdline_user_args()
	if (DisplayServer.get_name() != "headless" or Engine.physics_ticks_per_second != 60
			or options.size() != 2 or options[0] not in ["0", "1"] or not options[1].is_valid_int()):
		printerr("Use --headless --fixed-fps 60 and pass 0 or 1 then a seed.")
		quit(2)
		return
	_run.call_deferred(int(options[0]), int(options[1]))


func _run(mode: int, seed_number: int) -> void:
	var main: Node = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	main.prefs.data.mode = mode
	main.prefs.data.difficulty = Tuning.MEDIUM
	main.start_match(Tuning.CT, false, seed_number)
	var game: MatchController = main.arena
	game.automated_player = true
	OS.low_processor_usage_mode = false
	Engine.max_fps = 0
	var intervals := PackedInt64Array()
	intervals.resize(SAMPLES)
	var previous_tick := 0
	var previous_time := Time.get_ticks_usec()
	for step in 20000:
		await physics_frame
		var now := Time.get_ticks_usec()
		if not is_instance_valid(game) or game.tick > previous_tick + 1:
			printerr("Lost the match or dropped a tick")
			main._quit(3)
			return
		if game.tick > previous_tick and game.tick > WARMUP:
			intervals[game.tick - WARMUP - 1] = now - previous_time
		previous_tick = game.tick
		previous_time = now
		if game.tick == WARMUP + SAMPLES or game.phase == MatchController.Phase.RESULTS:
			break
	if (game.tick != WARMUP + SAMPLES or game.actors.size() != 10 or game._controllers.size() != 10
			or game.recovery_count != 0 or not game.simulation_only or intervals.has(0)):
		printerr("Incomplete simulation at tick ", game.tick)
		main._quit(4)
		return
	var attacks := 0
	for n in game.rules.pulses:
		attacks += n
	print("CPU ", JSON.stringify({
		"game": ProjectSettings.get_setting("application/config/version"),
		"mode": mode, "seed": seed_number, "warmup": WARMUP, "last_tick": game.tick,
		"attacks": attacks, "score": Array(game.rules.score), "round": game.rules.round_id,
		"intervals_us": intervals,
	}))
	main._quit(0)
