extends SceneTree

# Repeat the pixel-budget check before any map has loaded.
const SIZES := [
	Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1600),
	Vector2i(3840, 2160), Vector2i(960, 540)
]
const BUDGETS := [960 * 540, 1600 * 900, 2560 * 1440]


func _initialize() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("A windowed renderer is required.")
		quit(2)
		return
	_run.call_deferred()


func _run() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	for dims: Vector2i in SIZES:
		root.size = dims
		for frame in 4:
			await RenderingServer.frame_post_draw
		if root.size != dims:
			printerr("Could not resize to ", dims)
			main._quit(4)
			return
		for quality in BUDGETS.size():
			main.prefs.data.quality = quality
			main.prefs.apply_scale(root)
			await RenderingServer.frame_post_draw
			var real := root.scaling_3d_scale
			var expected := minf(1.0, sqrt(float(BUDGETS[quality]) / (dims.x * dims.y)))
			if not is_equal_approx(real, expected):
				printerr("Unexpected menu scale ", real, " at ", dims)
				main._quit(5)
				return
			print("AUTO ", dims, " quality=", quality, " scale=%.5f" % real, " target=",
				Vector2i(Vector2(dims) * real), " canvas=", root.get_visible_rect().size)
		main.prefs.data.quality = 0
		main.prefs.apply_scale(root)
	main.show_settings()
	main.settings._scale_mode()
	main.settings.draft.scale = 0.7
	main.settings._save()
	root.size = Vector2i(1920, 1080)
	for frame in 5:
		await RenderingServer.frame_post_draw
	if main.prefs.data.auto_scale or not is_equal_approx(root.scaling_3d_scale, 0.7):
		printerr("Manual scale lost on resize.")
		main._quit(6)
		return
	print("Manual 70% retained after resize.")
	main.show_settings()
	main.settings._defaults()
	main.settings._save()
	await RenderingServer.frame_post_draw
	if not main.prefs.data.auto_scale or not is_equal_approx(root.scaling_3d_scale, 0.5):
		printerr("Reset did not restore the automatic low budget.")
		main._quit(7)
		return
	print("Restore default automatic budget passed.")
	main._quit(0)
