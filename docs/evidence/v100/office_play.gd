extends SceneTree

# Real-time play check of the default resolution controller. Kept separate
# from --benchmark, which must render a fixed workload for every interval.
var main: Node
var game: MatchController
var previous := -1.0
var changes := 0
var frames := 0
var failed := false


func _initialize() -> void:
	if DisplayServer.get_name() == "headless":
		quit(2)
		return
	_run.call_deferred()


func _run() -> void:
	main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	# _ready has loaded transient defaults. No player data is read or saved.
	main.prefs.transient = false
	main.start_match(Tuning.CT, false, 42001)
	game = main.arena
	var driver := BenchmarkRun.new()
	main.add_child(driver)
	game.pilot = driver._drive
	for i in 1800:
		await physics_frame
		if game.phase == MatchController.Phase.PLAYING:
			break
	if not game._office_scale or game.benchmarking or game.phase != MatchController.Phase.PLAYING:
		main._quit(3)
		return
	_profile(0)
	var ui_size: Vector2 = main.hud.size
	var initial_delta := game.get_process_delta_time()
	var clock_varies := false
	var start := Time.get_ticks_usec()
	while Time.get_ticks_usec() - start < 45_000_000:
		await RenderingServer.frame_post_draw
		frames += 1
		clock_varies = clock_varies or not is_equal_approx(initial_delta, game.get_process_delta_time())
		var ratio := root.scaling_3d_scale
		if not is_equal_approx(previous, ratio):
			if previous > 0.0:
				changes += 1
				if game.controls.aim > 0.0 or game.controls.command.fire or game.player.weapon.busy():
					failed = true
			print("AUTO ", JSON.stringify({"ms": (Time.get_ticks_usec() - start) / 1000.0,
				"scale": ratio, "tick": game.tick, "frames": frames, "viewport": str(root.size),
				"hud": str(main.hud.size), "aim": game.controls.aim, "busy": game.player.weapon.busy()}))
			previous = ratio
		if ratio < 0.59999 or ratio > 0.75001 or ui_size != main.hud.size:
			failed = true
	if not clock_varies or root.size != Vector2i(1280,720) or game.bots.size() != 9 or game.recovery_count > 0:
		failed = true
	print("PLAY ", JSON.stringify({"tick": game.tick, "frames": frames, "changes": changes,
		"mode": game.prefs.data.mode, "shots": game.rules.pulses[0], "bots": game.bots.size()}))
	for quality in [1, 2, 0]:
		main.prefs.data.quality = quality
		game.apply_quality(quality)
		for i in 6:
			await RenderingServer.frame_post_draw
		_profile(quality)
		if not is_equal_approx(root.scaling_3d_scale, 0.75 if quality == 0 else 1.0):
			failed = true
		if (game._office_scale != null) != (quality == 0):
			failed = true
	for size in [Vector2i(1920, 1080), Vector2i(1280, 720)]:
		root.size = size
		for i in 8:
			await RenderingServer.frame_post_draw
		print("RESIZE ", root.size, " scale ", root.scaling_3d_scale, " HUD ", main.hud.size)
		if root.size != size or not is_equal_approx(root.scaling_3d_scale, 0.5 if size.x == 1920 else 0.75):
			failed = true
	main.prefs.data.auto_scale = false
	main.prefs.data.scale = 0.85
	game.apply_quality(0)
	for i in 10:
		await RenderingServer.frame_post_draw
	if game._office_scale or not is_equal_approx(root.scaling_3d_scale, 0.85):
		failed = true
	print("PROFILE ", "FAIL" if failed else "OK", " auto medium/high/low and manual low")
	main.prefs.transient = true
	main._quit(1 if failed else 0)

func _profile(quality: int) -> void:
	var walls: MeshInstance3D = game.market.get_node("Masonry")
	var fill := walls.get_node_or_null("StreetDepth") as MeshInstance3D
	var early := RenderingServer.get_current_rendering_driver_name() == "vulkan"
	if early:
		if not fill or fill.mesh != walls.mesh or fill.cast_shadow or fill.gi_mode \
				or fill.material_override.render_priority != -1:
			failed = true
	elif fill:
		failed = true
	if walls.get_active_material(0).render_priority != (1 if early else 0):
		failed = true
	for part in [game.equipment.primary, game.equipment.support, game.equipment.lens]:
		if part.get_active_material(0).render_priority != (-2 if early else 0):
			failed = true
	if game.light.sun.shadow_enabled != (quality != 0) or game.market._extras.size() != quality:
		failed = true
	print("DETAIL ", JSON.stringify({"tier": quality, "depth": fill != null,
		"texture_bytes": Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED),
		"buffer_bytes": Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED)}))
