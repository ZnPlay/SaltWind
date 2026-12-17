extends SceneTree

# Run from a Godot 4.8 project with a visible renderer and a 4K-capable desktop.
# Freeze only the simulation. Check the real HUD and read viewport pixels after
# a resize, a quality change, a manual override and a reset during the same match.
const SIZES := [
	Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1600),
	Vector2i(3840, 2160), Vector2i(960, 540)
]

var main: Node
var game: MatchController


func _initialize() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("A windowed renderer is required.")
		quit(2)
		return
	_run.call_deferred()


func _run() -> void:
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	main.start_match(Tuning.CT, false, 42001)
	game = main.arena
	for i in 900:
		await physics_frame
		if game.phase != MatchController.Phase.LOADING:
			break
	if game.phase != MatchController.Phase.READY or main.prefs.data.quality != 0 or not main.prefs.data.auto_scale:
		_fail("Missing match or invalid fresh settings.")
		return
	game.ready_left = 1
	await physics_frame
	game.set_physics_process(false)
	game.controls.command.focus = true
	game.controls.advance_view(Weapons.RAISE_TIME[Weapons.Kind.RIFLE])
	for size: Vector2i in SIZES:
		root.size = size
		await _settle()
		if root.size != size:
			_fail("Could not set the requested window size " + str(size))
			return
		for quality in 3:
			if quality != main.prefs.data.quality:
				_apply(quality)
				await _settle()
			var pixels: int = [960 * 540, 1600 * 900, 2560 * 1440][quality]
			var expected := minf(1.0, sqrt(float(pixels) / (size.x * size.y)))
			if not _check(expected):
				return
		_apply(0)
		await _settle()
		if not _check(minf(1.0, sqrt(518400.0 / (size.x * size.y)))):
			return
	main.show_settings()
	main.settings._scale_mode()
	main.settings.draft.scale = 0.7
	main.settings._save()
	root.size = Vector2i(1920, 1080)
	await _settle()
	if main.prefs.data.auto_scale or not _check(0.7):
		_fail("Manual scaling was not preserved.")
		return
	main.show_settings()
	main.settings._defaults()
	main.settings._save()
	await _settle()
	if not main.prefs.data.auto_scale or not _check(0.5):
		_fail("Failed to restore the automatic budget.")
		return
	print("OK 10 actors, automatic scaling, manual 70%, reset, full window HUD and centered ADS.")
	main._quit(0)


func _apply(quality: int) -> void:
	main.show_settings()
	main.settings.draft.quality = quality
	main.settings._save()


func _settle() -> void:
	for i in 6:
		await RenderingServer.frame_post_draw


func _check(expected: float) -> bool:
	var scale := root.scaling_3d_scale
	var shot := root.get_texture().get_image()
	var center := shot.get_size() / 2
	var core := shot.get_pixelv(center)
	var radius := maxi(2, ceili(2.5 * root.size.y / 810.0))
	var red := 0
	for y in range(-radius, radius):
		for x in range(-radius, radius):
			var p := shot.get_pixelv(center + Vector2i(x, y))
			if p.r8 > 200 and p.g8 < 165 and p.b8 < 140:
				red += 1
	var hud: Vector2 = main.hud.size
	var ray: Vector3 = game.camera.project_ray_normal(hud * 0.5)
	var alignment := ray.dot(-game.camera.global_basis.z)
	var q: int = main.prefs.data.quality
	print("WINDOW ", root.size, " quality=", q, " scale=%.5f" % scale,
		" target=", Vector2i(Vector2(root.size) * scale), " image=", shot.get_size(),
		" hud=", hud, " aim=%.6f" % alignment, " red_pixels=", red, " center=", core.to_html())
	if not is_equal_approx(scale, expected) or shot.get_size() != root.size:
		return _fail("Unexpected 3D scale or HUD resolution.")
	if not is_equal_approx(alignment, 1.0) or core.r8 < 225 or core.g8 < 140 or red < 2:
		return _fail("ADS ray or reticle not centered.")
	if game.actors.size() != 10 or game.bots.size() != 9 or game.phase != MatchController.Phase.PLAYING:
		return _fail("Lost the roster while switching settings.")
	if ResourceLoader.has_cached(MarketMap.BAKED_LIGHT) != (q > 0):
		return _fail("Lightmap resource residency does not match the active quality.")
	var msaa := Viewport.MSAA_2X if q == 2 else Viewport.MSAA_DISABLED
	if root.msaa_3d != msaa:
		return _fail("MSAA did not follow the selected profile.")
	return true


func _fail(reason: String) -> bool:
	printerr("FAILED ", reason)
	main._quit(1)
	return false
