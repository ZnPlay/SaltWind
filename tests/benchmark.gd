extends "res://tests/suite.gd"


func run() -> bool:
	_test_office_budget()
	# Exercise the load, including its route, without reporting a synthetic FPS.
	for i in Preferences.QUALITY_NAMES.size():
		var probe := BenchmarkRun.new()
		var profile := Preferences.new()
		var flags := PackedStringArray(["--benchmark", "--quality=" + Preferences.QUALITY_NAMES[i], "--scale=auto"])
		var message := probe.configure(flags, profile)
		check(message == "Use a real-time window with rendering enabled." and profile.data.auto_scale
			and profile.data.quality == i, "Benchmark parses automatic profile " + Preferences.QUALITY_NAMES[i])
		probe.free()
	for label in ["session-2_3", "", "C:/root", "..", "../outside", "a?b", "x".repeat(65)]:
		var run_label := BenchmarkRun.new()
		var message := run_label.configure(PackedStringArray(["--benchmark", "--batch=" + label]), Preferences.new())
		check(message.begins_with("Use a real-time") == (label == "session-2_3"), "Report directory guard " + label)
		run_label.free()
	for mode in ["tdm", "demolition", "hostage"]:
		var bench := BenchmarkRun.new()
		var prefs := Preferences.new()
		prefs.transient = true
		var result := bench.configure(PackedStringArray(["--benchmark", "--mode=" + mode]), prefs)
		check(result == "Use a real-time window with rendering enabled.", "Headless timings rejected for " + mode)
		check(not prefs.data.auto_scale, "Benchmark defaults to a fixed percentage")
		prefs.apply(tree.root, false)
		var game := MatchController.new()
		# A saved solo preference must not reduce benchmark load.
		prefs.data.allies = false
		game.benchmarking = true
		game.setup(prefs, Tuning.CT, 1)
		check(game.allies_enabled and not prefs.data.allies, "Benchmark keeps both squads without changing the save")
		game.seed_value = seed_value
		game.pilot = bench._drive
		tree.root.add_child(game)
		# Observe at least one complete planted countdown in the continuous route.
		var cycle := Tuning.READY_TICKS + preload("res://game/match/benchmark_demolition.gd").INTERMISSION + Tuning.ACTIVE_TICKS
		await frames(cycle + Tuning.HZ if mode == "demolition" else 3650)
		var visits := bench._visited
		print("ROUTE ", mode, " ", JSON.stringify(visits))
		var expected := ["W", "NW", "1F", "2F"] if mode == "hostage" else ["W", "M", "A", "B"]
		var order := visits.size() >= expected.size()
		for i in visits.size():
			order = order and visits[i].room == expected[i % expected.size()]
		check(order, "Full route " + mode)
		check(game.phase == MatchController.Phase.PLAYING and game.bots.size() == 9
			and game.rules.pulses[0] > 0 and game.recovery_count == 0, "Continuous load " + mode)
		if mode == "demolition":
			check(game.demolition != null and game.demolition.activations >= 1 and game.rules.round_id > 1,
				"Objective cycle without a break")
		elif mode == "hostage":
			check(game.hostage != null and game.rounds.remaining == PackedInt32Array([5, 5]),
				"Rescue load with no eliminated participants")
			var weapon := game.bots[0].actor.weapon
			weapon.reserves[weapon.primary] = 0
			await frames(Tuning.HZ)
			check(weapon.reserves[weapon.primary] > 0, "Rescue benchmark replenishes the primary reserve")
		else:
			check(game.tdm != null, "Deathmatch load")
		game.queue_free()
		bench.free()
		await tree.process_frame
	return true

# Inject wall clocks rather than depending on the speed of the test host.
func _test_office_budget() -> void:
	var cap := MatchController.OfficeScale.new()
	var hd := Vector2i(1280, 720)
	var t := 1_000_000
	cap.sample(hd, t, true)
	var changes: Array[float] = []
	for i in 121:
		t += 50_000
		var ratio := cap.sample(hd, t, false)
		if ratio > 0.0:
			changes.append(ratio)
	check(changes.is_empty(), "Low waits for ADS, firing and interactions to finish")
	t += 50_000
	check(is_equal_approx(cap.sample(hd, t, true), 0.675), "Sustained pressure steps down to 864x486")
	for i in 245:
		t += 50_000
		var ratio := cap.sample(hd, t, true)
		if ratio > 0.0:
			changes.append(ratio)
	check(changes.size() == 1 and is_equal_approx(changes[0], 0.6), "Low never drops below its 768x432 budget")
	changes.clear()
	for i in 480:
		t += 33_334
		var ratio := cap.sample(hd, t, true)
		if ratio > 0.0:
			changes.append(ratio)
	check(changes.is_empty(), "Stable 30 Hz does not cycle buffers")
	for i in 1250:
		t += 20_000
		var ratio := cap.sample(hd, t, true)
		if ratio > 0.0:
			changes.append(ratio)
	check(changes.size() == 2 and is_equal_approx(changes[0], 0.675) and changes[1] == 0.75,
		"Sustained headroom restores the full Low budget in two steps")
	changes.clear()
	for i in 650:
		t += 250_000 if i % 200 == 0 else 16_667
		var ratio := cap.sample(hd, t, true)
		if ratio > 0.0:
			changes.append(ratio)
	check(changes.is_empty(), "One stutter per period does not reduce resolution")
	for i in 240:
		t += 50_000 if i % 95 else 2_000_000
		var ratio := cap.sample(hd, t, true)
		if ratio > 0.0:
			changes.append(ratio)
	check(changes.is_empty(), "Pauses clear old pressure")
	for i in 300:
		t += 50_000
		var ratio := cap.sample(Vector2i(640, 360), t, true)
		if ratio > 0.0:
			changes.append(ratio)
	check(changes.is_empty(), "Never shrink an already small window")
