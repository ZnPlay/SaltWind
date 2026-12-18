extends SceneTree

const FIRST := Vector3(48.3, 1.624, 36.5)
var game: MatchController
var main: Node
var output: String

func _initialize() -> void:
	output = OS.get_cmdline_user_args()[0]
	run.call_deferred()


func run() -> void:
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	main.prefs.data.mode = Tuning.TDM
	main.prefs.data.quality = Preferences.Quality.HIGH
	main.prefs.data.auto_scale = false
	main.prefs.data.scale = 1.0
	main.prefs.data.primary = Weapons.Kind.RIFLE
	main.prefs.apply(root, false)
	main.start_match(Tuning.CT, false, 42001)
	game = main.arena
	while game.phase == MatchController.Phase.LOADING:
		await physics_frame
	game._controllers.clear()
	game.pilot = drive
	game.player.spawn(Vector3(34.0, 0.002, 38.3), -PI * 0.5)
	game.actors[5].spawn(Vector3(FIRST.x, 0.002, FIRST.z), 1.72)
	game.controls.reset(game.player.yaw)
	game.ready_left = 1
	game.tick = Tuning.GAME_TICKS - 34
	await physics_frame
	for i in 19:
		await physics_frame
	if game.rules.headshots[0] != 1 or game.hit_ticks == 0:
		printerr("FAILED: ", game.tick, " hp ",game.actors[5].hp, " hits ",game.rules.hits[0])
		main._quit(1)
		return
	game.set_physics_process(false)
	game._process(1.0/60)
	game.set_process(false)
	await snap("headshot")
	game.show_scores = true
	await snap("tab")
	game.show_scores = false
	game.set_process(true)
	game.set_physics_process(true)
	for i in 25:
		await process_frame
		if main.results != null:
			break
	if not main.results:
		printerr("FAILED: results not found")
		main._quit(1)
		return
	await snap("results")
	main._quit(0)


func drive(g: MatchController) -> ActorCommand:
	var cmd := g.controls.command
	cmd.clear()
	cmd.face(FIRST - g.player.eye())
	cmd.focus = true
	cmd.trigger = g.tick == Tuning.GAME_TICKS - 16
	cmd.fire = cmd.trigger
	return cmd


func snap(label: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var err := img.save_jpg(output + label + ".jpg", 0.97)
	if err:
		printerr("FAILED: ", err)
	print("CAPTURE ", label, " ", img.get_size(), " scores=", game.rules.headshots, " error=", err)
