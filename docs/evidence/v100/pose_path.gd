extends SceneTree

# Compare the live pose at each presentation boundary on two PCKs.
# A display creates the real camera and equipment. Skip rasterization for
# this fixed-step replay. It is not a way to measure rendered FPS.
const END := 2400
var main: Node
var game: MatchController
var tier := 0
var frames := 0
var outside := {}
var visible_samples := 0
var deferred_samples := 0
var reentries := 0
var reloads := 0
var poses := HashingContext.new()
var states := HashingContext.new()


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if DisplayServer.get_name() == "headless" or args.size() != 3 or args[0] not in ["tdm", "demolition"] \
			or args[1] not in ["0", "1", "2"] or args[2] not in ["15", "30", "60"]:
		printerr("Use a window, --fixed-fps N, then -- <tdm|demolition> <0|1|2> N.")
		quit(2)
		return
	tier = int(args[1])
	_run.call_deferred(args[0], int(args[2]))


func _run(mode: String, cap: int) -> void:
	root.disable_3d = true
	states.start(HashingContext.HASH_SHA256)
	poses.start(HashingContext.HASH_SHA256)
	main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	main.prefs.data.mode = Tuning.DEMOLITION if mode == "demolition" else Tuning.TDM
	main.prefs.data.quality = tier
	main.start_match(Tuning.CT, false, 42001)
	main.hud.hide()
	game = main.arena
	var driver := BenchmarkRun.new()
	main.add_child(driver)
	game.benchmarking = true
	game.pilot = driver._drive
	for i in 5000:
		await RenderingServer.frame_post_draw
		if game.phase != MatchController.Phase.PLAYING or game.tick == 0:
			continue
		if not is_equal_approx(game.get_process_delta_time(), 1.0 / cap):
			printerr("Unexpected presentation step ", game.get_process_delta_time())
			main._quit(2)
			return
		if not game.camera or game.bots.size() != 9:
			main._quit(3)
			return
		_sample()
		if game.tick >= END:
			break
	if game.tick < END or visible_samples == 0 or reloads == 0 or game.recovery_count > 0 \
			or (tier == 0 and reentries == 0):
		printerr("Incomplete replay ", game.tick, " ", visible_samples, " ", reloads, " ", reentries)
		main._quit(4)
		return
	print("POSE ", JSON.stringify({
		"game": ProjectSettings.get_setting("application/config/version"), "mode": mode,
		"tier": tier, "tick": game.tick, "frames": frames, "visible_samples": visible_samples,
		"behind": deferred_samples, "reentries": reentries, "reload_frames": reloads,
		"shots": game.rules.pulses[0], "state_hash": states.finish().hex_encode(),
		"pose_hash": poses.finish().hex_encode()
	}))
	main._quit(0)


func _sample() -> void:
	frames += 1
	var eye := game.camera.global_transform
	if game.player.weapon.reload_left:
		reloads += 1
	var held := game.equipment
	# Multiplying the reload offset by zero previously produced negative
	# zero. Canonicalize only the sign of an exactly zero magazine position.
	var magazine := held.magazine.transform
	if magazine.origin == Vector3.ZERO:
		magazine.origin = Vector3.ZERO
	states.update(var_to_bytes([game.tick, eye, game.camera.fov, game.rules.pulses,
		held.lens.transform, magazine, held.action.transform,
		held.emitter.global_position, held.primary.transform, held.support.transform]))
	for bot in game.bots:
		var actor := bot.actor
		var rig := actor.model
		states.update(var_to_bytes([actor.actor_id, actor.hp, actor.transform, actor.zones.head.position,
			rig.visible, rig.carried.transform, rig.hand.global_position]))
		if not rig.visible:
			outside.erase(actor.actor_id)
			continue
		# Only Low can defer a whole character. Medium and High also draw
		# shadows cast into view by actors behind the camera.
		if tier == 0 and eye.basis.z.dot(rig.global_position + Vector3.UP - eye.origin) > 2.5:
			outside[actor.actor_id] = true
			deferred_samples += 1
			continue
		if outside.erase(actor.actor_id):
			reentries += 1
		visible_samples += 1
		var bones := []
		for bone in rig.get_bone_count():
			bones.append(rig.get_bone_pose(bone))
		poses.update(var_to_bytes([game.tick, actor.actor_id, bones]))
