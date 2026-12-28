extends "res://tests/suite.gd"

const Surface = MatchFeedback.Surface
var fx := MatchFeedback.new()


func run() -> bool:
	tree.root.add_child(fx)
	fx.layout = MarketLayout.new()
	check(fx.layout.read(), "Impact surface map")
	_surfaces()
	_shots()
	_blood()
	_device(false)
	_device(true)
	# The real mixer runs on its own clock while the test simulates 70 s
	# in a fraction of a second. Track the last two active voices through exit.
	var signal_end: WeakRef = weakref(fx._device.get_stream_playback())
	var report_end: WeakRef = weakref(fx._local[fx._local_index - 1].get_stream_playback())
	fx.queue_free()
	await tree.process_frame
	var deadline := Time.get_ticks_msec() + 2000
	while (signal_end.get_ref() or report_end.get_ref()) and Time.get_ticks_msec() < deadline:
		await tree.process_frame
	check(not signal_end.get_ref() and not report_end.get_ref(), "Mixer releases both device and firearm playbacks")
	return true


func _surfaces() -> void:
	var wood := false
	var stone := false
	for c in fx.layout.cover:
		var top := c.center()
		var p := Vector3(c.rect.end.x, top.y - 0.2, top.z)
		var side := fx._surface(p, Vector3.RIGHT)
		if c.fabric or (not c.masonry and not c.salt):
			wood = wood or side == Surface.WOOD
		elif c.masonry:
			stone = stone or side == Surface.STONE
	check(wood and stone, "Far edge of timber cargo and masonry")
	var sand := false
	for y in fx.layout.size.y:
		for x in fx.layout.size.x:
			if MatchFeedback.FOOTING.get_bit(x, y) and fx.layout.walkable(x, y + MarketLayout.NORTH):
				sand = fx._surface(Vector3(x + 0.5, 0, y + 0.5 + MarketLayout.NORTH), Vector3.UP) == Surface.SAND
				break
		if sand:
			break
	check(sand and fx._surface(Vector3(50, 3, 25), Vector3.LEFT) == Surface.STONE, "Sand and walls are distinct")


func _shots() -> void:
	var player := SaltActor.new()
	player.configure(0, Tuning.CT, "Test", false)
	tree.root.add_child(player)
	player.spawn(Vector3.ZERO, 0.0)
	var target := SaltActor.new()
	var start := player.eye() + Vector3(0.1, -0.08, -0.35)
	var end := player.eye() + Vector3.FORWARD * 48
	fx.streak(start, end)
	var tracer := fx._trails[0]
	check((tracer.position - 0.5 * tracer.basis.y).distance_to(start) < 0.0001
		and (tracer.position + 0.5 * tracer.basis.y).distance_to(end) < 0.0001, "Full muzzle-to-hit trajectory")
	fx._process(0.2)
	check(tracer.visible, "First frame survives a stalled render")
	fx._process(MatchFeedback.TRAIL_TIME)
	check(not tracer.visible and not fx.is_processing(), "Idle tracers sleep")
	for i in 42:
		fx.streak(start, end)
	check(fx._trails.size() == 10 and fx._trails[0] == tracer, "No tracer allocations during bursts")
	var shot := {"source": player, "target": null, "point": end, "normal": Vector3.ZERO, "headshot": false}
	fx.contact(shot, player, 1)
	check(fx._next_return == 0, "No impact sound on a miss")
	shot.target = target
	for head in [false, true]:
		shot.headshot = head
		var i := fx._next_return
		fx.contact(shot, player, 2)
		var family := Surface.HELMET if head else Surface.VEST
		check(fx._returns[i].stream in MatchFeedback.CONTACTS[family] and fx._arrival[i] > 2,
			"Delayed impact matches the hit zone %s" % head)
	fx.finish(Tuning.T, Tuning.CT)
	check(not fx.is_physics_processing() and fx._arrival.count(0) == fx._arrival.size(),
		"Results cancel delayed sounds")
	target.free()
	player.free()


func _blood() -> void:
	var player := SaltActor.new()
	var foe := SaltActor.new()
	player.configure(0, Tuning.CT, "Listener", false)
	foe.configure(1, Tuning.T, "Target", false)
	tree.root.add_child(player)
	tree.root.add_child(foe)
	player.spawn(Vector3.ZERO, 0.0)
	foe.spawn(Vector3.FORWARD * 8, PI)
	var shot := {"source": player, "target": foe, "point": foe.eye(), "normal": Vector3.BACK, "headshot": true}
	fx.contact(shot, player, 1)
	check(fx.spray == null, "Low allocates no blood batch")
	var last_size := 0
	for tier in [Preferences.Quality.MEDIUM, Preferences.Quality.HIGH]:
		fx.apply_quality(tier)
		var batch := fx.spray.multimesh
		fx.contact(shot, foe, 2)
		check(not fx.spray.visible and batch.visible_instance_count == 0, "No splash on listener's team")
		fx.contact(shot, player, 3)
		check(fx.spray.visible and batch.visible_instance_count > last_size, "Enemy hit and tier budget")
		last_size = batch.visible_instance_count
		for i in 24:
			fx.contact(shot, player, 4 + i)
		check(batch == fx.spray.multimesh and batch.visible_instance_count == batch.instance_count,
			"Sustained fire reuses the same fixed batch")
		fx.spray._process(0.4)
		fx.spray._process(0.4)
		check(not fx.spray.visible and not fx.spray.is_processing(), "Droplets expire and sleep")
		fx.contact(shot, player, 30)
		fx.clear_impacts()
		check(batch.visible_instance_count == 0 and not fx.spray.visible, "Round reset clears blood")
	fx.apply_quality(Preferences.Quality.LOW)
	check(fx.spray == null, "Returning to Low releases the batch")
	fx.finish(Tuning.T, Tuning.CT)
	foe.free()
	player.free()


func _device(defuse: bool) -> void:
	var rules := DemolitionRules.new(42, PackedInt32Array([Tuning.CT, Tuning.T]))
	var input := PackedInt32Array([-1, 0])
	var pulses := PackedInt32Array()
	var stop := Tuning.ACTIVATE + Tuning.ACTIVE_TICKS
	for tick in range(1, stop + 1):
		var previous := rules.site
		if defuse and tick >= stop - Tuning.DISARM:
			input[0] = 0
		# Clear only the previous sample reference to detect a fresh event.
		fx._device.stream = null
		var ended := rules.finish_tick(42, 1, tick, input)
		fx.objective(rules, previous, tick, Tuning.CT)
		if fx._device.stream == MatchFeedback.COUNTDOWN:
			pulses.append(stop - tick)
		if ended:
			break
	var schedule := PackedInt32Array()
	for seconds in range(35, 10, -1):
		schedule.append(seconds * Tuning.HZ)
	for half in range(20, 6, -1):
		schedule.append(half * Tuning.HZ / 2)
	for quarter in range(12, 0, -1):
		schedule.append(quarter * Tuning.HZ / 4)
	check(pulses == schedule, "Countdown follows the live clock from plant to final quarter second")
	var final: AudioStream = MatchFeedback.REST if defuse else MatchFeedback.DETONATION
	check(fx._device.stream == final and is_equal_approx(fx._device.pitch_scale, 1.0),
		"Only the resolved device event plays at normal pitch %s" % defuse)
	if defuse:
		for i in 20:
			fx.cue(MatchFeedback.REPORTS[0][i % 3])
		check(fx._device.stream == MatchFeedback.REST, "Gunfire cannot displace the defusal confirmation")
