extends SceneTree

# Diagnostic outside the shipping player. Compare one filter at a time with
# the same geometry, camera, shadow settings and resolution at a frozen tick.
const SAMPLES := 120
const SETTLE := 12
var renderer: String
var main: Node
var game: MatchController


func _initialize() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Use a 1280x720 window with a 3D renderer.")
		quit(2)
		return
	_run.call_deferred()


func _run() -> void:
	renderer = RenderingServer.get_current_rendering_method()
	main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	main.prefs.data.mode = Tuning.DEMOLITION
	main.prefs.data.auto_scale = false
	main.prefs.data.scale = 1.0
	main.prefs.data.quality = Preferences.Quality.MEDIUM
	root.scaling_3d_scale = 1.0
	main.start_match(Tuning.CT, false, 42001)
	game = main.arena
	for i in 900:
		await physics_frame
		if game.phase != MatchController.Phase.LOADING:
			break
	if game.phase != MatchController.Phase.READY or game.actors.size() != 10:
		main._quit(3)
		return
	game.ready_left = 1
	await physics_frame
	game.set_physics_process(false)
	game.player.spawn(Vector3(37, 0.002, 38), -1.519)
	game.controls.reset(-1.519, 0.055)
	game.player.reset_physics_interpolation()
	for i in 2:
		game.actors[i + 1].spawn(Vector3(43.2, 0.001, 35.6) if i == 0
			else Vector3(43.6, 0.001, 42.1), 1.79 if i == 0 else 1.23)
	await physics_frame
	await physics_frame
	game._process(0)
	game.set_process(false)
	OS.low_processor_usage_mode = false
	Engine.max_fps = 0
	print("VERSION ", ProjectSettings.get_setting("application/config/version"))
	for cycle in 4:
		var settings := [Preferences.Quality.MEDIUM, Preferences.Quality.HIGH]
		if cycle in [1, 2]:
			settings.reverse()
		for quality: int in settings:
			main.prefs.data.quality = quality
			game.apply_quality(quality)
			var aa := root.screen_space_aa
			var msaa := root.msaa_3d
			var options := [true, false] if cycle % 2 == 0 else [false, true]
			if aa == Viewport.SCREEN_SPACE_AA_DISABLED and msaa == Viewport.MSAA_DISABLED:
				options = [true]
			for normal: bool in options:
				root.screen_space_aa = aa if normal else Viewport.SCREEN_SPACE_AA_DISABLED
				root.msaa_3d = msaa if normal else Viewport.MSAA_DISABLED
				await _measure(cycle, normal)
	main._quit(0)


func _measure(cycle: int, normal: bool) -> void:
	for i in SETTLE:
		await RenderingServer.frame_post_draw
	var times := PackedInt64Array()
	times.resize(SAMPLES)
	var mark := Time.get_ticks_usec()
	for i in SAMPLES:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		times[i] = now - mark
		mark = now
	print("SAMPLE ", JSON.stringify({
		"renderer": renderer, "cycle": cycle, "quality": main.prefs.data.quality,
		"normal": normal, "screen_aa": root.screen_space_aa, "msaa_3d": root.msaa_3d,
		"size": [root.size.x, root.size.y], "scale": root.scaling_3d_scale,
		"eye": str(game.camera.global_position), "fov": game.camera.fov, "tick": game.tick,
		"draws": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"primitives": Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		"objects": Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		"intervals_us": times,
	}))
