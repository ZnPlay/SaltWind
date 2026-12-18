extends SceneTree
# Identical measurement harness across published versions. Freeze the simulation
# after a real start; keep 9 other actors, first-person model and HUD visible.
var main: Node
var game: MatchController
var mode := ""
var label := ""
var frames := 0
var quality := Preferences.Quality.LOW
var failed := false


func _initialize() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Use a windowed 3D renderer for this diagnostic.")
		quit(2)
		return
	test.call_deferred()


func test() -> void:
	var options := OS.get_cmdline_user_args()
	if options.size() == 3 and options[2] in Preferences.QUALITY_NAMES:
		quality = Preferences.QUALITY_NAMES.find(options[2]) as Preferences.Quality
		options.resize(2)
	if options.size() != 2 or not options[1].is_valid_int() or int(options[1]) < 0 or int(options[1]) > 10000:
		printerr("Usage: -- <output-prefix> <frame-count> [low|medium|high] (zero for screenshots only)")
		quit(2)
		return
	label = options[0]
	frames = int(options[1])
	mode = RenderingServer.get_current_rendering_method()
	main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	main.prefs.data.mode = Tuning.DEMOLITION
	main.prefs.data.quality = quality
	main.prefs.data.auto_scale = false
	main.prefs.data.scale = 1.0
	root.scaling_3d_scale = 1.0
	await snap("menu")
	main.start_match(Tuning.CT, false, 42001)
	game = main.arena
	for i in 900:
		await physics_frame
		if game.phase != MatchController.Phase.LOADING:
			break
	if game.phase != MatchController.Phase.READY:
		main._quit(4)
		return
	game.ready_left = 1
	await physics_frame
	game.set_physics_process(false)
	game.apply_quality(quality)
	print(
		"BUILD ",
		ProjectSettings.get_setting("application/config/version"),
		" ",
		mode,
		" ",
		root.size,
		" ",
		root.scaling_3d_scale,
		" ", Preferences.QUALITY_NAMES[quality], " actors ",
		game.actors.size()
	)
	print("DATA build,renderer,camera,draw_calls,primitives,objects,tex_mib,mean_ms,p50_ms,p95_ms,fps")
	for view in ["west", "ads", "east", "north", "south"]:
		for i in 2:
			game.actors[i + 1].spawn(
				Vector3(43.2, 0.001, 35.6) if i == 0 else Vector3(43.6, 0.001, 42.1), 1.79 if i == 0 else 1.23
			)
		match view:
			"west", "ads":
				place(Vector3(37, 0.002, 38), -1.519, 0.055)
			"east":
				place(Vector3(102, 0.002, 40), PI / 2, 0)
			"north":
				place(Vector3(67.8, 0.002, 22.3), 0, 0.19)
			"south":
				place(Vector3(63.2, 0.002, 56.3), PI, 0.09)
		if view == "ads":
			game.controls.command.focus = true
			game.controls.advance_view(Weapons.RAISE_TIME[Weapons.Kind.RIFLE])
		# A teleport can leave an interpolated transform from the previous
		# frame. Let physics see the new pose before locking this view.
		await physics_frame
		await physics_frame
		game._process(0.0)
		game.set_process(false)
		var eye := game.player.global_position + Vector3.UP * game.player.eye_height
		if not game.camera.global_position.is_equal_approx(eye):
			printerr(
				"Unexpected camera origin in ", view, ": ", game.camera.global_position, " expected ", eye
			)
			main._quit(4)
			return
		print("VIEW ", view, " ", eye, " FOV ", game.camera.fov)
		await snap(view)
		if frames > 0:
			await sample(view)
		await hash_scene(view)
	main._quit(1 if failed else 0)


func place(p: Vector3, yaw: float, pitch: float) -> void:
	game.player.spawn(p, yaw)
	game.controls.reset(yaw, pitch)
	main.hud._cached_zone = ""
	game.player.reset_physics_interpolation()


func snap(view: String) -> void:
	for i in 6:
		await RenderingServer.frame_post_draw
	if label != "":
		var status := root.get_texture().get_image().save_png(label + "-" + view + ".png")
		if status != OK:
			printerr("FAILED screenshot ", view, ": ", error_string(status))
			failed = true


# Verify color output independently of any marker or typography changes.
# Do the readback after timing, with the normal game camera and weapon.
func hash_scene(view: String) -> void:
	main.hud.hide()
	for i in 2:
		await RenderingServer.frame_post_draw
	var digest := HashingContext.new()
	digest.start(HashingContext.HASH_SHA256)
	digest.update(root.get_texture().get_image().get_data())
	print("WORLD ", view, " ", digest.finish().hex_encode())
	main.hud.show()


func sample(view: String) -> void:
	for i in 6:
		await RenderingServer.frame_post_draw
	var values := PackedInt64Array()
	values.resize(frames)
	var start := Time.get_ticks_usec()
	var mark := start
	for i in frames:
		await RenderingServer.frame_post_draw
		var end := Time.get_ticks_usec()
		values[i] = end - mark
		mark = end
	var elapsed := (mark - start) * 0.001
	print("TIMING ", view, " ", values)
	values.sort()
	print(
		(
			"DATA %s,%s,%s,%d,%d,%d,%.2f,%.3f,%.3f,%.3f,%.2f"
			% [
				ProjectSettings.get_setting("application/config/version"),
				mode,
				view,
				Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
				Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
				Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
				Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
				elapsed / frames,
				values[(frames - 1) / 2] * 0.001,
				values[ceili(0.95 * frames) - 1] * 0.001,
				1000 * frames / elapsed
			]
		)
	)
