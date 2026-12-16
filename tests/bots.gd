extends "res://tests/suite.gd"

func run() -> bool:
	var rng := BotBrain.new(seed_value)
	var delays: Array[int] = []
	var errors_ok := true
	for i in 100:
		rng.clear()
		var contact := {"id": 0, "point": Vector3(1, 1, 1), "tick": 7}
		rng.perceive(contact, Vector3.INF, 7)
		delays.append(rng.response_at - 7)
		rng.advance(rng.response_at - 1)
		errors_ok = errors_ok and rng.state == BotBrain.State.OBSERVE
		rng.advance(rng.response_at)
		errors_ok = errors_ok and rng.state == BotBrain.State.ENGAGE and rng.error.length() <= Tuning.MAX_ERROR + 0.0001
	delays.sort()
	check(delays.min() >= 21 and delays.max() <= 30 and errors_ok, "100 medium reactions [%d,%d] median=%d ticks" %
		[delays[0], delays[-1], delays[50]])
	var yard := PracticeYard.new()
	tree.root.add_child(yard)
	var watcher := SaltActor.new()
	var runner := SaltActor.new()
	watcher.configure(1, 0, "watcher", false)
	runner.configure(0, 1, "test", false)
	yard.add_child(watcher)
	yard.add_child(runner)
	var actors: Array[SaltActor] = [watcher, runner]
	watcher.spawn(Vector3(-6, 0.01, 6), 0)
	runner.spawn(Vector3(-6, 0.01, -3), 0)
	await frames(2)
	check(BotPerception.observe(watcher, actors, 1).is_empty(), "No observation through wall")
	runner.position = Vector3(-6, 0.01, 1)
	await frames(2)
	var snapshot := BotPerception.observe(watcher, actors, 6)
	check(snapshot.get("id") == 0 and snapshot.tick == 6, "Visible event")
	var lags: Array[int] = []
	for onset in Tuning.THINK_EVERY:
		for tick in range(onset, onset + Tuning.THINK_EVERY):
			if BotPerception.scheduled(watcher.actor_id, tick):
				var observation := BotPerception.observe(watcher, actors, tick)
				if not observation.is_empty():
					lags.append(observation.tick - onset)
	lags.sort()
	check(lags == [0, 1, 2, 3, 4, 5], "First visible to perception lag %s ticks" % str(lags))
	rng.clear()
	rng.perceive(snapshot, Vector3.INF, 6)
	var previous := rng.last_point
	for i in 5:
		runner.position = Vector3(-6 + 0.18 * i, 0.01, -3 - i)
		await frames(2)
		rng.perceive(BotPerception.observe(watcher, actors, 12 + i * 6), Vector3.INF, 12 + i * 6)
	check(not rng.visible and rng.last_point == previous and rng.last_seen == 6, "Silent hidden movement not observed")
	rng.advance(125)
	check(rng.last_point == previous, "Memory available before expiry")
	rng.advance(126)
	check(rng.last_point == Vector3.INF and rng.last_id == -1, "Memory expires at 120 ticks")
	runner.position = watcher.position + Vector3.BACK * 2.0
	await frames(2)
	check(BotPerception.observe(watcher, actors, 127).is_empty(), "Behind view cone")
	var events: Array[Dictionary] = [{"point": runner.position, "team": 1, "radius": 12, "tick": 129}]
	check(BotPerception.listen(watcher, events, 132).is_finite() and not BotPerception.listen(watcher, events, 141).is_finite(),
		"Audible event expires")
	yard.queue_free()
	await tree.process_frame
	return true
