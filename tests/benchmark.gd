extends "res://tests/suite.gd"


func run() -> bool:
	# Exercise the load, including its route, without reporting a synthetic FPS.
	for mode in ["tdm", "demolition"]:
		var bench := BenchmarkRun.new()
		var prefs := Preferences.new()
		prefs.transient = true
		var result := bench.configure(PackedStringArray(["--benchmark", "--mode=" + mode]), prefs)
		check(result == "Use a real-time window with rendering enabled.", "Headless timings rejected for " + mode)
		check(not prefs.data.auto_scale, "Benchmark always uses a fixed percentage")
		prefs.apply(tree.root, false)
		var game := MatchController.new()
		game.setup(prefs, Tuning.CT, 1)
		game.benchmarking = true
		game.seed_value = seed_value
		game.pilot = bench._drive
		tree.root.add_child(game)
		await frames(3650)
		var visits := bench._visited
		print("ROUTE ", mode, " ", JSON.stringify(visits))
		var order := visits.size() >= 4
		for i in visits.size():
			order = order and visits[i].room == BenchmarkRun.ROOMS[i % 4]
		check(order, "Full W M A B route " + mode)
		check(game.phase == MatchController.Phase.PLAYING and game.bots.size() == 9
			and game.rules.pulses[0] > 0 and game.recovery_count == 0, "Continuous load " + mode)
		if mode == "demolition":
			check(game.demolition != null and game.demolition.activations >= 1 and game.rules.round_id > 1,
				"Objective cycle without a break")
		else:
			check(game.tdm != null, "Deathmatch load")
		game.queue_free()
		bench.free()
		await tree.process_frame
	return true
