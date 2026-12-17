extends SceneTree

# Reproducible art checks only. This tool never samples or reports frame times.
const OUT := "res://build/screens/"
var main: Node
var game: MatchController
var prefix: String
var failed := false


func _initialize() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("A window with a 3D renderer is required.")
		quit(2)
		return
	_run.call_deferred()


func _snap(label: String, settle := 3) -> void:
	for i in settle:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var path := OUT + prefix + "-" + label + ".png"
	var result := image.save_png(path)
	print("VIEW ", path, " ", image.get_size(), " ", error_string(result))
	failed = failed or result != OK


func _place(p: Vector3, yaw: float, pitch: float) -> void:
	game.player.spawn(p, yaw)
	game.controls.reset(yaw, pitch)
	# Physics is frozen for comparison. Invalidate the timed HUD label after teleporting.
	main.hud._cached_zone = ""


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var renderer := RenderingServer.get_current_rendering_method()
	prefix = renderer
	main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _snap("menu")
	main.menu.show_setup()
	main.menu._mode(Tuning.DEMOLITION)
	await _snap("setup")
	main.prefs.data.mode = Tuning.DEMOLITION
	main.start_match(Tuning.CT, false, 42001)
	game = main.arena
	for i in 900:
		await physics_frame
		if not is_instance_valid(game):
			quit(1)
			return
		if game.phase != MatchController.Phase.LOADING:
			break
	if game.phase != MatchController.Phase.READY:
		main._quit(3)
		return
	game.ready_left = 1
	await physics_frame
	game.set_physics_process(false)
	for quality in 2:
		game.apply_quality(quality)
		prefix = renderer + ("-low" if quality == 0 else "-medium")
		_place(Vector3(37, 0.002, 38), -1.519, 0.055)
		var command := ActorCommand.new()
		var ally := game.actors[1]
		var rival := game.actors[6]
		ally.spawn(Vector3(43.2, 0.001, 35.6), 1.79)
		rival.spawn(Vector3(43.6, 0.001, 42.1), 1.23)
		for i in 13:
			await physics_frame
			for actor in [ally, rival]:
				command.yaw = actor.yaw
				command.move = command.forward()
				actor.simulate(command, 1.0 / Tuning.HZ)
		main.hud.visible = false
		game.equipment.hide()
		game.set_process(false)
		await _snap("west")
		game.set_process(true)
		main.hud.visible = true
		await _snap("hip")
		game.controls.command.focus = true
		game.controls.advance_view(Weapons.RAISE_TIME[Weapons.Kind.RIFLE])
		await _snap("ads")
		_place(Vector3(67.8, 0.002, 22.3), 0, 0.19)
		await _snap("A")
		_place(Vector3(63.2, 0.002, 56.3), PI, 0.09)
		await _snap("B")
		_place(Vector3(47.0, 0.002, 37.1), -1.98, -0.094)
		await _snap("well")
	main._quit(1 if failed else 0)
