extends SceneTree

# Detect subpixel lines that disappear after the canvas has been scaled.
# Use the rendered player's unscoped view, independent of the 3D resolution.
const SIZES := [
	Vector2i(960, 540), Vector2i(1024, 576), Vector2i(1025, 641),
	Vector2i(1280, 720), Vector2i(1366, 768), Vector2i(1920, 1080),
	Vector2i(2560, 1600), Vector2i(3840, 2160)
]

var main: Node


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
	var game: MatchController = main.arena
	for i in 900:
		await physics_frame
		if game.phase != MatchController.Phase.LOADING:
			break
	if game.phase != MatchController.Phase.READY:
		_fail("Could not start a match.")
		return
	game.ready_left = 1
	await physics_frame
	game.set_physics_process(false)
	if game.phase != MatchController.Phase.PLAYING or game.player.weapon.busy():
		_fail("Player is not ready to fire.")
		return
	for size: Vector2i in SIZES:
		root.size = size
		for frame in 5:
			await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		if image.get_size() != size:
			_fail("Unexpected window size.")
			return
		var scale := minf(size.x / 1440.0, size.y / 810.0)
		var gap := 0.5 * size.y * tan(deg_to_rad(game.player.weapon.spread)) / tan(deg_to_rad(game.camera.fov * 0.5))
		var counts: Array[int] = []
		for direction: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]:
			var pixels := 0
			for distance in range(floori(gap), ceili(gap + 7.5 * scale) + 1):
				var point := size / 2 + direction * distance
				for side in range(-1, 2):
					var color := image.get_pixelv(point + Vector2i(direction.y, direction.x) * side)
					if absi(color.r8 - 246) < 5 and absi(color.g8 - 246) < 5 and absi(color.b8 - 242) < 5:
						pixels += 1
						break
			counts.append(pixels)
		print("HIP ", size, " 3D=%.5f" % root.scaling_3d_scale, " gap=%.2f" % gap, " light_strokes=", counts)
		if counts.min() < maxi(3, floori(5.0 * scale)):
			_fail("A light stroke of the spread reticle is missing.")
			return
	print("OK all four strokes are visible at every size.")
	main._quit(0)


func _fail(reason: String) -> void:
	printerr("FAILED ", reason)
	main._quit(1)
