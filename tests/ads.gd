extends "res://tests/suite.gd"

const DT := 1.0 / Tuning.HZ


func _right(down := true) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_RIGHT
	event.pressed = down
	return event


func run() -> bool:
	var main := (load("res://game/main.tscn") as PackedScene).instantiate()
	tree.root.add_child(main)
	_inputs(main.prefs)
	main.start_match(Tuning.CT, true)
	await frames(3)
	var game: MatchController = main.arena
	# Instantiate the actual camera and dial even with the dummy renderer.
	if not game.camera:
		game.simulation_only = false
		game._setup_view()
	game.handle(_right())
	check(not game.controls.command.focus, "Ready rejects ADS")
	game.ready_left = 1
	await frames(4)
	var cmd := game.controls.command
	var player := game.player
	var target := game.actors[1]
	var center := tree.root.get_visible_rect().get_center()
	var normal := game.camera.project_ray_normal(center)
	check(normal.is_equal_approx(cmd.forward()) and player.pulse_ray(normal).target == target, "Hip view center")
	game.handle(_right())
	await frames(14)
	check(game.camera.fov == Tuning.ADS_FOV and game.glove.dial.visible, "ADS raises dial and narrows field")
	var dial_center := game.camera.unproject_position(game.glove.dial.global_position)
	check(dial_center.distance_to(center) < 0.1, "Dial projection is centered")
	var zoom := game.camera.project_ray_normal(center)
	check(zoom.is_equal_approx(normal) and player.pulse_ray(zoom).target == target, "Same target and center ray")
	Input.action_press("sw_fire")
	await frames(1)
	Input.action_release("sw_fire")
	check(target.hp == 75 and player.energy == 19 and player.cooldown == Tuning.INTERVAL, "Unchanged energy, interval and HP")
	main.pause_game()
	check(not game.glove.dial.visible and game.controls.aim == 0.0 and game.camera.fov == Tuning.FOV, "Pause restores hip view immediately")
	main.resume_game()
	await frames(2)
	check(not cmd.focus and player.energy == 19, "No stale toggle or shot on resume")
	game.handle(_right())
	game.controls.queued_charge = true
	await frames(12)
	check(not cmd.focus and player.charging > 0 and game.controls.aim == 0.0, "Recharge clears ADS")
	game.handle(_right())
	await frames(3)
	check(not cmd.focus, "Cannot open during recharge")
	main.prefs.data.mode = Tuning.DEMOLITION
	main.start_match(Tuning.T)
	await frames(8)
	game = main.arena
	game.ready_left = 1
	game.player.spawn(Vector3(68, 0.01, 17), 0.0)
	game.controls.reset(0.0)
	await frames(5)
	game.handle(_right())
	await frames(11)
	check(game.controls.aim == 1.0, "Open at site")
	Input.action_press("sw_use")
	await frames(11)
	Input.action_release("sw_use")
	check(game.demolition.progress[0] > 0 and game.controls.aim == 0.0, "Objective interaction exits ADS")
	game.handle(_right())
	await frames(11)
	game.player.eliminate()
	game._record_exit(game.player, game.actors[6])
	check(not game.controls.command.focus and game.controls.aim == 0.0, "Spectator starts unzoomed")
	main.show_menu()
	main.queue_free()
	await tree.process_frame
	return true


func _inputs(prefs: Preferences) -> void:
	var controls := PlayerController.new(prefs)
	for rate in [30, 60, 120]:
		var dt: float = 1.0 / rate
		controls.reset(0.0)
		controls.handle(_right(), true)
		controls.handle(_right(false), true)
		var ticks := ceili(Tuning.ADS_IN * rate)
		for n in ticks - 1:
			controls.advance_view(dt)
		check(controls.aim > 0.0 and controls.aim < 1.0, "Progress before ADS deadline at %d Hz" % rate)
		controls.advance_view(dt)
		check(controls.aim == 1.0, "Fully open at tick %d for %d Hz" % [ticks, rate])
		controls.handle(_right(), true)
		for n in ceili(Tuning.ADS_OUT * rate):
			controls.advance_view(dt)
		check(controls.aim == 0.0, "Exit at %d Hz" % rate)
	controls.handle(_right(), true)
	controls.advance_view(Tuning.ADS_IN * 0.5)
	controls.handle(_right(), true)
	controls.advance_view(Tuning.ADS_OUT * 0.25)
	check(is_equal_approx(controls.aim, smoothstep(0.0, 1.0, 0.25)), "Reversal starts from current pose")
	prefs.data.ads_hold = true
	controls.reset(0.0)
	controls.handle(_right(), true)
	controls.advance_view(Tuning.ADS_IN)
	var motion := InputEventMouseMotion.new()
	motion.screen_relative = Vector2(100, 50)
	for scale in [0.2, 0.68, 1.0]:
		controls.command.yaw = 0.0
		controls.command.pitch = 0.0
		prefs.data.ads_scale = scale
		controls.handle(motion, true)
		check(is_equal_approx(controls.command.yaw, -deg_to_rad(11.5 * scale))
			and is_equal_approx(controls.command.pitch, -deg_to_rad(5.75 * scale)), "Sensitivity %s" % scale)
	controls.handle(_right(false), true)
	check(not controls.command.focus, "Release exits hold mode")
	prefs.data.keys.focus = KEY_J
	prefs.apply(tree.root, false)
	controls.handle(_right(), true)
	check(not controls.command.focus, "Old binding disabled")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_J
	key.pressed = true
	controls.handle(key, true)
	check(controls.command.focus, "Physical key binding enters ADS")
	key.pressed = false
	controls.handle(key, true)
	check(not controls.command.focus, "Physical key binding release")
	prefs.data = Preferences.DEFAULTS.duplicate(true)
	prefs.apply(tree.root, false)
