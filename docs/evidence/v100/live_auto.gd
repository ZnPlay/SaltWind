extends SceneTree

# Observe actual Low + Auto gameplay, including the cost of resizing.
# Use the same editor with --main-pack for each release. This is a separate
# diagnostic from the fixed-resolution exported-build benchmark.
const LENGTH_US := 60_000_000
var main: Node
var game: MatchController


func _initialize() -> void:
	if DisplayServer.get_name() == "headless":
		quit(2)
		return
	_run.call_deferred()


func _run() -> void:
	main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	# --script has already loaded built-in defaults instead of player data.
	main.prefs.transient = false
	main.start_match(Tuning.CT, false, 42001)
	game = main.arena
	var pilot := BenchmarkRun.new()
	main.add_child(pilot)
	game.pilot = pilot._drive
	for frame in 1800:
		await RenderingServer.frame_post_draw
		if game.phase == MatchController.Phase.PLAYING:
			break
	if game.benchmarking or game.phase != MatchController.Phase.PLAYING \
			or game.prefs.data.quality != 0 or not game.prefs.data.auto_scale \
			or game.prefs.data.mode != Tuning.TDM or not is_equal_approx(root.scaling_3d_scale, 0.75):
		main._quit(3)
		return
	var scale := root.scaling_3d_scale
	var hud_size: Vector2 = main.hud.size
	var delta := game.get_process_delta_time()
	var varies := false
	var intervals := PackedInt64Array()
	var changes := []
	var tick := game.tick
	var start := Time.get_ticks_usec()
	var previous := start
	while previous - start < LENGTH_US:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		intervals.append(now - previous)
		previous = now
		varies = varies or not is_equal_approx(delta, game.get_process_delta_time())
		if game.phase != MatchController.Phase.PLAYING or game.bots.size() != 9 \
				or root.size != Vector2i(1280, 720) or main.hud.size != hud_size or not main.hud.visible:
			main._quit(4)
			return
		if not is_equal_approx(root.scaling_3d_scale, scale):
			if game.controls.aim > 0.0 or game.controls.command.focus or game.controls.command.fire \
					or game.controls.command.interact or game.player.weapon.busy() or game.player.weapon.cooldown != 0:
				main._quit(5)
				return
			scale = root.scaling_3d_scale
			changes.append({"elapsed_us": now - start, "tick": game.tick,
				"frame": intervals.size(), "scale": scale})
	if not varies or game.recovery_count != 0 or game.rules.pulses[0] == 0 or intervals.has(0):
		main._quit(6)
		return
	var result := BenchmarkRun.statistics(intervals)
	result.merge({"game": ProjectSettings.get_setting("application/config/version"),
		"platform": OS.get_name(), "backend": RenderingServer.get_current_rendering_driver_name(),
		"shots": game.rules.pulses[0], "ticks": game.tick - tick, "score": Array(game.rules.score),
		"changes": changes, "intervals_us": intervals})
	print("LIVE ", JSON.stringify(result))
	main.prefs.transient = true
	main._quit(0)
