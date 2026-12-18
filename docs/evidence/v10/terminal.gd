extends SceneTree

# Run on a throwaway settings profile with --fixed-fps 60 and a renderer.
# Test the complete HUD, both sites and both roles without bot interference.
var main: Node
var game: MatchController
var directory: String
var tier: int
var holding := false
var firing := false
var failures := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or not args[1] in ["0", "1", "2"] or not DirAccess.dir_exists_absolute(args[0]):
		printerr("Pass an existing output directory and a quality number (0, 1 or 2).")
		quit(2)
		return
	directory = args[0]
	tier = int(args[1])
	_run.call_deferred()


func _run() -> void:
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	main.prefs.data.mode = Tuning.DEMOLITION
	main.prefs.data.primary = Weapons.Kind.RIFLE
	main.prefs.data.quality = tier
	main.prefs.data.auto_scale = true
	main.prefs.apply(root, false)
	print("BEGIN tier=", tier)
	for site in 2:
		for side in [Tuning.T, Tuning.CT]:
			await _trial(side, site)
			main.show_menu()
			for i in 3:
				await process_frame
	main._quit(1 if failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAILED: ", what, " at ", game.tick, " phase ", game.phase,
				" progress ", game.demolition.progress[0], " ammo ", game.player.weapon.ammo)


func _drive(arena: MatchController) -> ActorCommand:
	var cmd := arena.controls.command
	cmd.clear()
	cmd.interact = holding
	cmd.crouch = true
	cmd.fire = firing
	cmd.trigger = firing
	return cmd


func _trial(side: int, zone: int) -> void:
	var before := failures
	var label := ("T" if side == Tuning.T else "CT") + ("-A" if zone == 0 else "-B")
	# The loading screen waits for its first draw. Skip the frames between captures.
	RenderingServer.render_loop_enabled = true
	main.start_match(side, false, 42001)
	game = main.arena
	for i in 100:
		await physics_frame
		if game.phase != MatchController.Phase.LOADING:
			break
	RenderingServer.render_loop_enabled = false
	if game.phase == MatchController.Phase.LOADING:
		failures += 1
		printerr("FAILED: no match after 100 physics steps")
		return
	game._controllers.clear()
	game.pilot = _drive
	var rules: DemolitionRules = game.demolition
	var point: Vector3 = ObjectiveDirector.PLANT[zone] if side == Tuning.T else ObjectiveDirector.DISARM[zone]
	game.player.spawn(point + Vector3.UP * 0.002, -0.74 if side == Tuning.T else 0.95)
	game.controls.reset(game.player.yaw)
	if side == Tuning.CT:
		rules._activate(5, zone, 0)
	game.ready_left = 1
	holding = false
	firing = false
	for i in 18:
		await physics_frame
	var here := game.market.layout.zone_index(game.player.position)
	_check(game.player.is_on_floor() and here == zone and rules.eligible(side, here), "at site")
	await _capture(label, "prompt")

	holding = true
	for i in 65:
		await physics_frame
	_check(rules.progress[0] == 65, "hold")
	_check(game.equipment.terminal.visible, "terminal")
	firing = true
	await physics_frame
	_check(rules.progress[0] == 0 and game.player.weapon.ammo == 29, "interrupt")
	firing = false
	holding = false
	for i in 28:
		await physics_frame
	_check(not game.equipment.terminal.visible, "stowed")

	holding = true
	var length := rules.duration()
	_check(length == (180 if side == Tuning.T else 300), "duration")
	for tick in range(1, length + 1):
		await physics_frame
		if tick in [roundi(length * 0.24), roundi(length * 0.68), roundi(length * 0.94)]:
			_check(rules.progress[0] == tick and game.equipment.terminal.visible, "progress")
			await _capture(label, "key-%02d" % roundi(100.0 * tick / length))
	holding = false
	if side == Tuning.T:
		_check(rules.activated_by == 0 and rules.site == zone, "activated")
	else:
		_check(rules.disarmed_by == 0 and rules.winner == side, "disarmed")
	print("CASE ", label, " matched ", length, " ticks, interrupted at 65, ok=", failures == before)


func _capture(label: String, mark: String) -> void:
	game.set_physics_process(false)
	await process_frame
	main.hud.queue_redraw()
	await process_frame
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	var img := root.get_texture().get_image()
	var path := directory.path_join(label + "-" + mark + ".jpg")
	_check(img.save_jpg(path, 0.95) == OK, "save")
	print("SHOT ", label, " ", mark, " ", img.get_size(), " tick ", game.tick,
			" progress ", game.demolition.progress[0])
	game.set_physics_process(true)
	await physics_frame
