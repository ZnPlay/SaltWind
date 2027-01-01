extends "res://tests/suite.gd"


func run() -> bool:
	_ammunition()
	_bolt()
	_precision()
	_bursts()
	await _play()
	return true


func _advance(gear: Loadout, ticks: int, cmd: ActorCommand) -> int:
	var shots := 0
	for i in ticks:
		shots += int(gear.advance(cmd, 0.0, false, true))
	return shots


func _ammunition() -> void:
	var gear := Loadout.new()
	var cmd := ActorCommand.new()
	gear.primary = Weapons.Kind.SNIPER
	gear.reset(seed_value)
	check(gear.ammo == 5 and gear.reserve == 15, "Scoped primary loadout")
	cmd.fire = true
	cmd.trigger = true
	check(gear.advance(cmd, 0, false, true) and gear.ammo == 4, "Single sniper shot")
	cmd.clear()
	gear.draw(Weapons.Slot.SIDEARM)
	_advance(gear, 14, cmd)
	check(gear.kind == Weapons.Kind.PISTOL and gear.ammo == 12 and gear.reserve == 48, "Sidearm is independent")
	gear.draw(Weapons.Slot.PRIMARY)
	_advance(gear, 24, cmd)
	check(gear.ammo == 4 and gear.cooldown == 40 and not gear.bolt_active(),
		"Rapid swap keeps fire delay without replaying an interrupted bolt")
	cmd.fire = true
	cmd.trigger = true
	check(not gear.advance(cmd, 0, false, true), "Bolt blocks early shot")
	cmd.trigger = false
	check(_advance(gear, 90, cmd) == 0, "Sniper does not repeat when held")
	cmd.clear()
	gear.draw(Weapons.Slot.SIDEARM)
	_advance(gear, 14, cmd)
	cmd.fire = true
	cmd.trigger = true
	check(gear.advance(cmd, 0, false, true), "Pistol trigger")
	cmd.trigger = false
	check(_advance(gear, 60, cmd) == 0 and gear.ammo == 11, "Pistol requires another press")
	cmd.clear()
	cmd.reload_weapon = true
	_advance(gear, 1, cmd)
	cmd.clear()
	_advance(gear, 86, cmd)
	check(gear.reload_left == 1 and gear.ammo == 11 and gear.reserve == 48, "Last incomplete reload tick")
	cmd.slot = Weapons.Slot.BLADE
	_advance(gear, 1, cmd)
	cmd.clear()
	gear.draw(Weapons.Slot.SIDEARM)
	_advance(gear, 15, cmd)
	check(gear.ammo == 11 and gear.reserve == 48 and gear.reload_left == 0, "Cancel without duplicating ammunition")
	for kind in [Weapons.Kind.RIFLE, Weapons.Kind.SNIPER, Weapons.Kind.PISTOL]:
		gear.primary = Weapons.Kind.RIFLE if kind == Weapons.Kind.PISTOL else kind
		gear.reset(seed_value)
		if kind == Weapons.Kind.PISTOL:
			gear.draw(Weapons.Slot.SIDEARM)
			_advance(gear, 14, cmd)
		gear.magazines[kind] = 1
		gear.reserves[kind] = 2
		cmd.reload_weapon = true
		_advance(gear, 1, cmd)
		cmd.clear()
		var action: Array[int] = []
		var misfire := false
		for i in Weapons.RELOAD[kind]:
			cmd.trigger = i < Weapons.RELOAD[kind] - 1
			cmd.fire = cmd.trigger
			misfire = gear.advance(cmd, 0, false, true) or misfire
			if gear.cue:
				action.append(gear.cue)
		check(not misfire and gear.ammo == 3 and gear.reserve == 0 and gear.reload_left == 0,
			"Partial final magazine with no premature shots %s" % kind)
		check(action == [Loadout.Cue.EJECT, Loadout.Cue.INSERT, Loadout.Cue.RACK, Loadout.Cue.LOADED],
			"Synchronized reload cues %s" % kind)
		gear.magazines[kind] = 0
		cmd.trigger = true
		cmd.fire = true
		check(not gear.advance(cmd, 0, false, true) and gear.cue == Loadout.Cue.DRY and not gear.busy(),
			"Dry fire, no infinite reload %s" % kind)
		cmd.clear()


func _bolt() -> void:
	var gear := Loadout.new()
	gear.primary = Weapons.Kind.SNIPER
	var cmd := ActorCommand.new()
	for interrupt in [false, true]:
		gear.reset(seed_value)
		cmd.clear()
		cmd.trigger = true
		gear.advance(cmd, 0, false, true)
		cmd.clear()
		cmd.reload_weapon = true
		gear.advance(cmd, 0, false, true)
		cmd.clear()
		var events: Array[int] = []
		for tick in range(2, Weapons.BOLT_END):
			if interrupt and tick == 3:
				gear.draw(Weapons.Slot.SIDEARM)
			gear.advance(cmd, 0, false, true)
			if gear.cue:
				events.append(tick)
		check(gear.reload_left == 0, "Reload never overlaps bolt operation")
		gear.advance(cmd, 0, false, true)
		if interrupt:
			check(events.is_empty() and gear.reload_left == 0, "Swapping cancels pending reload and bolt cues")
		else:
			check(events == [Weapons.BOLT_LIFT, Weapons.BOLT_CLOSE] and gear.reload_left == Weapons.RELOAD[gear.kind],
				"Two mechanical cues then queued reload")
			cmd.slot = Weapons.Slot.SIDEARM
			gear.advance(cmd, 0, false, true)
			check(gear.cue == Loadout.Cue.DRAW and gear.magazines[Weapons.Kind.SNIPER] == 4,
				"Swap cancels reload without success sound")


func _precision() -> void:
	var gear := Loadout.new()
	var cmd := ActorCommand.new()
	for kind in [Weapons.Kind.RIFLE, Weapons.Kind.SNIPER, Weapons.Kind.PISTOL]:
		var hip := 0.0
		var ads := 0.0
		var count := 0
		for i in 256:
			for aimed in [false, true]:
				cmd.clear()
				gear.primary = Weapons.Kind.RIFLE if kind == Weapons.Kind.PISTOL else kind
				gear.reset(seed_value + i)
				if kind == Weapons.Kind.PISTOL:
					gear.draw(Weapons.Slot.SIDEARM)
					_advance(gear, 14, cmd)
				cmd.focus = aimed
				_advance(gear, 20, cmd)
				cmd.trigger = true
				cmd.fire = true
				count += int(gear.advance(cmd, 0, false, true))
				if i == 0:
					var rng := RandomNumberGenerator.new()
					rng.seed = seed_value
					rng.randf() # Spread angle and radius precede the side kick.
					rng.randf()
					var side: float = Weapons.KICK[kind] * rng.randf_range(-0.145, 0.145)
					check(is_equal_approx(rad_to_deg(gear.recoil.x), side * (0.65 if aimed else 1.0)),
						"Opening lateral kick %s ADS=%s" % [Weapons.CODES[kind], aimed])
					var expected: float = [1.29375, 4.05, 1.62][kind] * (0.65 if aimed else 1.0)
					check(is_equal_approx(rad_to_deg(gear.recoil.y), expected),
						"Opening climb %s ADS=%s" % [Weapons.CODES[kind], aimed])
				var angle := rad_to_deg(cmd.forward().angle_to(gear.shot_direction))
				if aimed:
					ads += angle
				else:
					hip += angle
		print("SPREAD mean degrees ", Weapons.CODES[kind], " hip=", hip / 256, " ads=", ads / 256)
		var old_cone: float = [2.2, 6.0, 1.75][kind]
		check(Weapons.HIP_CONE[kind] < old_cone and hip / 256 < 0.60 * old_cone,
			"Hip fire tightens for %s" % kind)
		check(count == 512 and hip > ads * 5 and ads / 256 < 0.2,
			"ADS is materially tighter than hip fire %s" % kind)
		cmd.clear()
		_advance(gear, 40, cmd)
		for motion in [0.0, 1.0]:
			for low in [true, false]:
				for grounded in [true, false]:
					var aimed := gear._cone(1.0, motion, low, grounded)
					var raising := gear._cone(0.5, motion, low, grounded)
					check(aimed < raising and raising < gear._cone(0.0, motion, low, grounded),
						"ADS narrows the cone throughout the transition %s" % kind)
		var rest := gear.spread
		gear.advance(cmd, 1, false, true)
		var moving := gear.spread
		for i in Weapons.SETTLE_TICKS:
			gear.advance(cmd, 0, true, true)
		var crouched := gear.spread
		gear.advance(cmd, 1, false, false)
		check(crouched < rest and rest < moving and moving < gear.spread, "Crouch, run, jump cones %s" % kind)
	gear.primary = Weapons.Kind.RIFLE
	gear.reset(seed_value)
	cmd.clear()
	cmd.fire = true
	var trace := PackedVector3Array()
	var peak := 0.0
	for i in 180:
		if gear.advance(cmd, 0, false, true):
			trace.append(gear.shot_direction)
		peak = maxf(peak, rad_to_deg(gear.recoil.y))
	check(trace.size() == 23 and is_equal_approx(peak, 5.25) and gear.spread > 3.5, "Bounded automatic kick and bloom")
	cmd.fire = false
	_advance(gear, 45, cmd)
	check(gear.recoil.is_zero_approx() and is_equal_approx(gear.spread, 1.65), "Release restores view and precision")
	gear.reset(seed_value)
	cmd.fire = true
	var replay := PackedVector3Array()
	for i in 180:
		if gear.advance(cmd, 0, false, true):
			replay.append(gear.shot_direction)
	check(trace == replay, "Deterministic per-life attack stream")
	var angle_before_switch := gear.recoil
	gear.draw(Weapons.Slot.SIDEARM)
	check(gear.recoil == angle_before_switch, "Drawing another weapon cannot rescale an existing kick")


func _bursts() -> void:
	var cmd := ActorCommand.new()
	var gear := Loadout.new()
	gear.reset(seed_value)
	cmd.focus = true
	_advance(gear, 20, cmd)
	var rest := gear.spread
	gear.advance(cmd, 1.0, false, true)
	var peak := gear.spread
	var previous := peak
	var settling := true
	for i in Weapons.SETTLE_TICKS:
		gear.advance(cmd, 0, false, true)
		settling = settling and gear.spread < previous
		previous = gear.spread
	check(settling and peak > rest and is_equal_approx(gear.spread, rest), "Running cone settles over six stationary ticks")
	cmd.fire = true
	var trajectory := PackedVector2Array()
	var peak_climb := 0.0
	for i in Weapons.INTERVAL[0] * 16:
		var axis := gear.recoil
		if gear.advance(cmd, 0, false, true):
			trajectory.append(axis)
			peak_climb = maxf(peak_climb, rad_to_deg(gear.recoil.y))
	cmd.fire = false
	check(trajectory[0].is_zero_approx() and rad_to_deg(trajectory[2].y) > 0.90 and rad_to_deg(trajectory[2].y) < 1.0,
		"Initial ADS burst stays controllable")
	check(trajectory[-1].y > trajectory[2].y and is_equal_approx(peak_climb, 3.375),
		"Long burst climbs further but remains bounded")
	_advance(gear, 22, cmd)
	check(gear.recoil.is_zero_approx(), "No counter-kick after trigger release")
	_advance(gear, 28, cmd)
	check(is_equal_approx(gear.spread, rest), "Spread also settles after a long burst")


func _play() -> void:
	var main := (load("res://game/main.tscn") as PackedScene).instantiate()
	tree.root.add_child(main)
	main.prefs.data.primary = Weapons.Kind.SNIPER
	main.start_match(Tuning.CT, true, seed_value)
	await frames(3)
	var game: MatchController = main.arena
	var player := game.player
	var target := game.actors[1]
	if not game.camera:
		game.simulation_only = false
		game._setup_view()
	game.ready_left = 1
	await frames(3)
	var point := player.eye() + Vector3.FORWARD * 14
	var edge := point + Vector3.RIGHT * 0.5
	var hip := game.camera.unproject_position(edge).distance_to(game.camera.unproject_position(point))
	game.controls.command.focus = true
	await frames(20)
	var scoped := game.camera.unproject_position(edge).distance_to(game.camera.unproject_position(point))
	check(hip > 0 and absf(scoped / hip - Weapons.SCOPE_ZOOM) < 0.001 and scoped >= hip * 2.0
		and player.weapon.spread < 0.02, "Measured optical magnification and settled cone")
	game.controls.queued_shot = true
	await frames(1)
	await tree.process_frame
	check(target.hp == 0 and player.weapon.ammo == 4 and player.weapon.recoil.y > 0, "Scoped hit, ammo and recoil")
	check(game.camera.rotation.x > 0 and is_equal_approx(game.camera.rotation.x, player.weapon.recoil.y),
		"View follows the same recoil as the attack")
	await frames(27)
	check(game.controls.command.focus and game.controls.aim == 0.0 and game.equipment.lens.visible
		and game.equipment.casing.visible and is_equal_approx(game.equipment.action.position.z, 0.054),
		"Scoped shot visibly extracts a case with the bolt fully back")
	await frames(50)
	check(player.weapon.cooldown > 0 and game.controls.aim == 1.0 and not game.equipment.lens.visible
		and not game.equipment.casing.visible, "Sight returns before the next shot")
	await frames(3)
	game.controls.queued_shot = true
	await frames(8)
	game.controls.command.focus = false
	await frames(70)
	check(game.controls.aim == 0.0 and player.weapon.ammo == 3, "Releasing aim during extraction stays unscoped")
	game.controls.queued_reload = true
	await frames(11)
	var remaining := player.weapon.reload_left
	main.pause_game()
	await frames(120)
	check(remaining > 0 and player.weapon.reload_left == remaining, "Pause freezes reload")
	main.resume_game()
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	game.handle(wheel)
	await frames(18)
	check(player.weapon.kind == Weapons.Kind.PISTOL and player.weapon.reload_left == 0, "Wheel selects sidearm and cancels reload")
	var key := InputEventKey.new()
	key.pressed = true
	key.physical_keycode = KEY_3
	game.handle(key)
	await frames(15)
	check(player.weapon.kind == Weapons.Kind.KNIFE and not player.weapon.can_aim(), "Blade key and no ADS")
	target.spawn(player.position + Vector3.FORWARD * 3, PI)
	await frames(2)
	check(player.trace(Vector3.FORWARD).target == null, "Blade range")
	target.spawn(player.position + Vector3.FORWARD * 1.45, PI)
	await frames(2)
	game.controls.queued_shot = true
	await frames(8)
	check(target.hp == 100 and player.weapon.slash_left == 1, "Blade windup")
	await frames(1)
	check(target.hp == 45 and player.weapon.ammo == 0, "Single contact at strike tick")
	await frames(32)
	check(target.hp == 45, "No duplicate strike")
	player.spawn(Vector3(-6, 0.002, 1.0), 0)
	target.spawn(Vector3(-6, 0.002, -0.95), PI)
	player.weapon.draw(Weapons.Slot.BLADE)
	await frames(16)
	var wall := player.trace(Vector3.FORWARD)
	check(wall.target == null and not wall.normal.is_zero_approx(), "Blade cannot pass through cover")
	player.spawn(Vector3(0, 0.01, 8), 0)
	check(player.weapon.kind == Weapons.Kind.SNIPER and player.weapon.ammo == 5 and player.weapon.reserve == 15
		and player.weapon.recoil.is_zero_approx() and player.weapon.cooldown == 0, "Spawn resets all weapon state")
	main.show_menu()
	main.queue_free()
	await tree.process_frame
	# In accelerated runs, allow real-time audio mixing to release its voices.
	var until := Time.get_ticks_msec() + 160
	while Time.get_ticks_msec() < until:
		await tree.process_frame
