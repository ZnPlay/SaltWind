extends "res://tests/suite.gd"

func run() -> bool:
	var rng := BotBrain.new(seed_value)
	var previous_median := 1000
	for level in Tuning.LEVELS.size():
		var brain := BotBrain.new(seed_value, level)
		var delays: Array[int] = []
		var errors_ok := true
		var peak := 0.0
		for i in 100:
			brain.clear()
			var contact := {"id": 0, "point": Vector3(1, 1, 1), "tick": 7}
			brain.perceive(contact, Vector3.INF, 7)
			delays.append(brain.response_at - 7)
			brain.advance(brain.response_at - 1)
			errors_ok = errors_ok and brain.state == BotBrain.State.OBSERVE
			brain.advance(brain.response_at)
			peak = maxf(peak, rad_to_deg(brain.error.length()))
			errors_ok = errors_ok and brain.state == BotBrain.State.ENGAGE and brain.error.length() > 0.0
		delays.sort()
		var times: Vector2i = Tuning.RESPONSE_MS[level]
		check(delays.min() * 1000 >= times.x * 60 and delays.max() * 1000 <= times.y * 60 + 1000
			and delays[50] < previous_median, "R09 level %d n=100 delays [%d,%d] median=%d ticks" %
			[level, delays[0], delays[-1], delays[50]])
		previous_median = delays[50]
		check(errors_ok and peak <= Tuning.ERROR_DEGREES[level] + 0.0001,
			"R09 level %d no early reaction, peak error %.4f deg" % [level, peak])
		var expiry := 7 + (level + 1) * 60
		brain.perceive({}, Vector3.INF, 9)
		brain.advance(expiry - 1)
		var before := brain.last_id
		brain.advance(expiry)
		check(before == 0 and brain.last_id == -1 and not brain.last_point.is_finite(), "R09 memory level %d" % level)
		brain.perceive({}, Vector3.ONE, expiry)
		check(not brain.attention(expiry).is_finite() and brain.attention(brain.listen_at) == Vector3.ONE,
			"R09 delayed sound response %d" % level)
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
	var observers: Array[BotBrain] = []
	for level in Tuning.LEVELS.size():
		var observer := BotBrain.new(seed_value, level)
		observer.perceive(snapshot, Vector3.INF, 6)
		observers.append(observer)
	rng.clear()
	rng.perceive(snapshot, Vector3.INF, 6)
	var previous := rng.last_point
	for i in 5:
		runner.position = Vector3(-6 + 0.18 * i, 0.01, -3 - i)
		await frames(2)
		var hidden := BotPerception.observe(watcher, actors, 12 + i * 6)
		rng.perceive(hidden, Vector3.INF, 12 + i * 6)
		for observer in observers:
			observer.perceive(hidden, Vector3.INF, 12 + i * 6)
	for observer in observers:
		check(not observer.visible and observer.last_point == previous and observer.last_seen == 6,
			"R09 silent behind cover level %d" % observer.level)
		observer.advance(6 + observer.memory)
		check(observer.last_id == -1 and not observer.last_point.is_finite(),
			"R09 forget unobserved actor level %d" % observer.level)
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
	_listening(watcher)
	yard.queue_free()
	await tree.process_frame
	return true


func _listening(watcher: SaltActor) -> void:
	var near := watcher.position + Vector3(0.81, 0.0, 2.27)
	var cue: Array[Dictionary] = [{"point": near, "tick": 22, "team": Tuning.T, "radius": 10.0}]
	for level in Tuning.LEVELS.size():
		var grid: float = Tuning.SOUND_GRID[level]
		var local := BotPerception.listen(watcher, cue, 23, level)
		var exact := local.is_equal_approx(near.snapped(Vector3(grid, minf(grid, 1.0), grid)))
		var edge: float = 10.0 * Tuning.SOUND_RANGE[level]
		cue[0].point = watcher.position + Vector3.BACK * (edge - 0.1)
		var heard := BotPerception.listen(watcher, cue, 23, level)
		cue[0].point = watcher.position + Vector3.BACK * (edge + 0.1)
		var silent := BotPerception.listen(watcher, cue, 23, level)
		check(exact and heard.is_finite() and not silent.is_finite(), "Hearing precision and range %d" % level)
		cue[0].point = near
	cue.append({"point": watcher.position, "team": Tuning.CT, "radius": 10.0, "tick": 23})
	cue.append({"point": watcher.position + Vector3.BACK * 9.5, "team": Tuning.T, "radius": 10.0, "tick": 23})
	var heard := BotPerception.listen(watcher, cue, 23, Tuning.AUTHORITY)
	check(heard.distance_to(near) < 0.31, "Authority sorts nearby enemy noise ahead of allies and a faint distant sound")
	var brain := BotBrain.new(seed_value, Tuning.AUTHORITY)
	brain.perceive({}, heard, 23)
	brain.advance(brain.listen_at)
	check(not brain.visible and brain.last_id == -1 and brain.state != BotBrain.State.ENGAGE
		and brain.attention(brain.listen_at) == heard, "An audio cue can turn a bot but never grants visual contact")
	cue.resize(1)
	cue[0].point = Vector3(-6, 0.01, -3)
	check(not BotPerception.listen(watcher, cue, 23, Tuning.AUTHORITY).is_finite(),
		"A wall attenuates even Authority hearing")
	cue[0].radius = 13.0
	check(BotPerception.listen(watcher, cue, 23, Tuning.AUTHORITY).is_finite(),
		"A louder sound is still audible behind the same wall")
