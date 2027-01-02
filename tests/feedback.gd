extends "res://tests/suite.gd"

const Surface = MatchFeedback.Surface
var fx := MatchFeedback.new()


func run() -> bool:
	tree.root.add_child(fx)
	fx.layout = MarketLayout.new()
	check(fx.layout.read(), "Impact surface map")
	_surfaces()
	_shots()
	_report_levels()
	_wakes()
	await _passes()
	_blood()
	_eliminations()
	_device(false)
	_device(true)
	# The real mixer runs on its own clock while the test simulates two rounds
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


# Compare the same 400 ms from the trigger, including propagation delay.
# Matching only the sample peaks can make a filtered, distant shot louder.
func _report_power(stream: AudioStreamWAV, start := 0.0, duration := 0.4) -> float:
	var pcm := stream.data
	var first := roundi(start * stream.mix_rate)
	var frames := roundi(duration * stream.mix_rate)
	var power := 0.0
	for i in range(first, mini(first + frames, pcm.size() / 2)):
		var sample := pcm.decode_s16(i * 2)
		power += sample * sample
	return power / frames


func _report_levels() -> void:
	for kind in 3:
		var distant := _report_power(MatchFeedback.DISTANT_REPORTS[kind])
		var quietest := INF
		for bank in [MatchFeedback.REPORTS, MatchFeedback.ROOM_REPORTS]:
			for take in bank[kind]:
				quietest = minf(quietest, _report_power(take))
		check(distant > 0 and distant < quietest, "Quieter report at 12 m for %s" % Weapons.CODES[kind])
	for bank in [MatchFeedback.REPORTS, MatchFeedback.ROOM_REPORTS]:
		for i in 3:
			_check_decay([bank[Weapons.Kind.RIFLE][i], bank[Weapons.Kind.SNIPER][i], bank[Weapons.Kind.PISTOL][i]])
	# The distant files start with a propagation delay.
	_check_decay(MatchFeedback.DISTANT_REPORTS, 0.039)


func _check_decay(shots: Array, onset := 0.0) -> void:
	# Normalize by the first 30 ms. A volume change alone cannot pass.
	var decay := PackedFloat32Array()
	for shot: AudioStreamWAV in shots:
		var attack := _report_power(shot, onset, 0.030)
		decay.append(_report_power(shot, onset + 0.060, 0.050) / maxf(attack, 1.0))
	check(decay[Weapons.Kind.SNIPER] > 2.0 * decay[Weapons.Kind.RIFLE]
		and decay[Weapons.Kind.RIFLE] > 2.0 * decay[Weapons.Kind.PISTOL],
		"Report sustain separates all three weapons in " + shots[0].resource_path.get_file())


func _wakes() -> void:
	var player := SaltActor.new()
	player.configure(0, Tuning.CT, "Shooter", false)
	tree.root.add_child(player)
	player.spawn(Vector3.ZERO, 0.0)
	player.weapon.kind = Weapons.Kind.KNIFE
	fx.movement(player, player, true, 0)
	player.weapon.kind = Weapons.Kind.RIFLE
	fx.movement(player, player, false, 1)
	check(not fx._wake.playing, "Melee and silent movement do not start a wake")
	var nodes := fx.get_child_count()
	for kind in 3:
		var stream: AudioStreamWAV = MatchFeedback.AIR_WAKES[kind]
		var pcm := stream.data
		check(stream.format == AudioStreamWAV.FORMAT_16_BITS and not stream.stereo
			and stream.loop_mode == AudioStreamWAV.LOOP_DISABLED and stream.mix_rate == 16000
			and pcm.size() == 160000 and stream.get_length() == 5.0, "Five seconds of mono PCM for " + Weapons.CODES[kind])
		check(pcm != MatchFeedback.AIR_WAKES[(kind + 1) % 3].data, "Distinct wake for " + Weapons.CODES[kind])
		var tail_peak := 0
		for i in range(pcm.size() - 1600, pcm.size(), 2):
			tail_peak = maxi(tail_peak, absi(pcm.decode_s16(i)))
		check(tail_peak > 16 and pcm.decode_s16(pcm.size() - 2) == 0, "Active final 50 ms and clean end for " + Weapons.CODES[kind])
		player.weapon.kind = kind as Weapons.Kind
		fx.movement(player, player, true, 8)
		var first := fx._wake.get_stream_playback()
		fx.movement(player, player, true, 16)
		check(fx._wake.playing and fx._wake.stream == stream and fx._wake.pitch_scale == 1.0
			and fx._wake.max_polyphony == 1 and fx._wake.get_stream_playback() != first,
			"Fixed length restarts on the last shot of %s" % Weapons.CODES[kind])
		fx.clear_impacts()
		check(not fx._wake.playing, "New round stops the previous wake")
	player.weapon.kind = Weapons.Kind.RIFLE
	fx.movement(player, player, true, 24)
	var active := fx._wake.get_stream_playback()
	for i in fx._local.size() + 1:
		fx.cue(MatchFeedback.LAND)
	check(fx._wake.get_stream_playback() == active and fx.get_child_count() == nodes,
		"Footsteps and handling cannot steal a wake or grow the pool")
	fx.clear_impacts()
	player.free()


func _passes() -> void:
	var listener := SaltActor.new()
	var shooter := SaltActor.new()
	listener.configure(0, Tuning.CT, "Listener", false)
	shooter.configure(1, Tuning.T, "Shooter", false)
	tree.root.add_child(listener)
	tree.root.add_child(shooter)
	listener.spawn(Vector3.ZERO, 0.0)
	shooter.spawn(Vector3(1, 0, -8), PI)
	var i := fx._world_index
	fx.movement(shooter, listener, true, 0)
	check(fx._world[i].stream in MatchFeedback.REPORTS[0], "Nearby rifle retains the action")
	var wake := fx._spatial_wakes[shooter.actor_id]
	check(fx._spatial_wakes.size() == 10 and wake.playing and wake.stream == MatchFeedback.AIR_WAKES[0]
		and wake.position == shooter.eye() and wake.pitch_scale == 1.0 and wake.max_polyphony == 1,
		"A single full-length wake follows each audible shooter")
	fx.clear_impacts()
	shooter.position.z = -Tuning.HEARING - 1
	fx.movement(shooter, listener, true, 1)
	check(not wake.playing and fx._world_index == i + 1, "No wake beyond normal hearing")
	shooter.position.z = -16
	fx.movement(shooter, listener, true, 1)
	check(fx._world[i + 1].stream == MatchFeedback.DISTANT_REPORTS[0], "Far rifle uses the outdoor report")
	var original := shooter.position
	shooter.position = fx.layout.shelters[0].room(false)
	listener.position = shooter.position + Vector3.RIGHT
	for kind in 3:
		shooter.weapon.kind = kind as Weapons.Kind
		var local := fx._local_index
		var world := fx._world_index
		fx.movement(shooter, shooter, true, 2)
		fx.movement(shooter, listener, true, 2)
		var room: AudioStreamWAV = MatchFeedback.ROOM_REPORTS[kind][shooter.weapon.ammo % 3]
		var field: AudioStreamWAV = MatchFeedback.REPORTS[kind][shooter.weapon.ammo % 3]
		check(fx._local[local].stream == room and fx._world[world].stream == room
			and room.get_length() < field.get_length(), "Shorter indoor reflections for %s" % Weapons.CODES[kind])
		check(wake.stream == MatchFeedback.AIR_WAKES[kind] and fx._wake.stream == wake.stream,
			"Both views follow weapon changes for %s" % Weapons.CODES[kind])
		shooter.position = fx.layout.center("CT")
		fx.movement(shooter, shooter, true, 3)
		check(fx._local[fx._local_index - 1].stream == field, "Outdoor mix for %s" % Weapons.CODES[kind])
		shooter.position = fx.layout.shelters[0].room(false)
	shooter.weapon.kind = Weapons.Kind.RIFLE
	listener.position = Vector3.ZERO
	shooter.position = original
	fx.clear_impacts()
	var closest := listener.eye() + Vector3.RIGHT
	var shot := {"source": shooter, "origin": shooter.eye(), "point": closest + Vector3.BACK * 10, "target": null}
	i = fx._world_index
	fx.flyby(shot, shooter, 2)
	shot.target = listener
	fx.flyby(shot, listener, 3)
	shot.target = null
	shot.point = closest + Vector3.FORWARD
	fx.flyby(shot, listener, 4)
	shot.point = closest + Vector3.BACK * 10
	listener.position.x = -3.0
	fx.flyby(shot, listener, 5)
	listener.position = Vector3.ZERO
	shot.origin = closest + Vector3.BACK
	fx.flyby(shot, listener, 5)
	shot.origin = shooter.eye()
	check(fx._world_index == i, "No flyby for own fire, direct hits, short or distant paths")
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var slab := BoxShape3D.new()
	slab.size = Vector3(0.1, 3.0, 2.0)
	shape.shape = slab
	wall.add_child(shape)
	wall.position = listener.eye() + Vector3.RIGHT * 0.5
	tree.root.add_child(wall)
	await frames(2)
	fx.flyby(shot, listener, 6)
	check(fx._world_index == i and not wake.playing, "A parallel wall masks the passing bullet and wake")
	wall.free()
	await frames(2)
	fx.flyby(shot, listener, 7)
	fx.flyby(shot, listener, 8)
	check(fx._world_index == i + 1 and fx._world[i].stream in MatchFeedback.FLYBYS
		and fx._world[i].position.is_equal_approx(closest), "One spatial crack at the nearest point of a volley")
	check(fx._world[i].max_db == -6.0 and fx._world[i].volume_db == -5.5
		and is_equal_approx(fx._world[i].unit_size, 1.55), "Stronger pass without expanding the audible radius")
	check(wake.playing and wake.position.is_equal_approx(closest) and wake.max_distance == MatchFeedback.FLYBY_RADIUS,
		"The wake of a near miss stays at the closest point with the same range")
	fx.flyby(shot, listener, 7 + Weapons.INTERVAL[0])
	check(fx._world_index == i + 2 and fx._world.size() == 20, "Next round of fire reuses the fixed pool")
	for n in fx._world.size():
		fx._at(MatchFeedback.LAND, closest, listener, 8.0, -12.0, 1.0)
	check(is_equal_approx(fx._world[i].unit_size, 3.4) and fx._world[i].max_db == -6.0,
		"Footsteps restore their falloff and ceiling when reusing a flyby voice")
	var victory := fx._local_index
	fx.finish(Tuning.CT, Tuning.CT)
	check(not wake.playing and not fx._wake.playing, "Results silence all wakes")
	check(fx._local[victory].stream == MatchFeedback.VICTORY and fx._device.stream != MatchFeedback.REST,
		"CT match win uses the result cue")
	listener.free()
	shooter.free()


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


func _eliminations() -> void:
	for planted in [false, true]:
		var rules := DemolitionRules.new(42, PackedInt32Array([Tuning.CT, Tuning.T]))
		var intent := PackedInt32Array([-1, 1 if planted else -1])
		for tick in range(1, Tuning.ACTIVATE + 1):
			rules.finish_tick(42, 1, tick, intent)
		var now := Tuning.ACTIVATE + 1
		rules.record_exit(42, 1, now, 0, 1, 1)
		rules.finish_tick(42, 1, now, intent)
		fx.objective(rules, rules.site, now, Tuning.T)
		check(rules.reason == DemolitionRules.Reason.ELIMINATION and not fx._device.playing
			and fx._local[fx._local_index - 1].stream == MatchFeedback.VICTORY,
			"Elimination plays the result without a detonation, planted=%s" % planted)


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
	for seconds in range(60, 10, -1):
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
