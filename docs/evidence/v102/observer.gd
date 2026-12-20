extends SceneTree

# Same camera, commands and physics ticks for both release packs. This
# inspection camera is not enabled in matches. No AI or damage resolution.
const FPS := 60
const TAKES := [240, 156, 192]
const YAW := 1.49
const START := Vector3(41.4, 0.002, 38.5)
var lens := Camera3D.new()
var sound := MatchFeedback.new()


func _initialize() -> void:
	_record.call_deferred()


func _record() -> void:
	var market: MarketMap = load("res://game/maps/whitewell.tscn").instantiate()
	root.add_child(market)
	market.apply_quality(Preferences.Quality.HIGH)
	var light := WorldLight.new()
	root.add_child(light)
	light.build(Preferences.Quality.HIGH)
	root.add_child(sound)
	root.add_child(lens)
	lens.current = true
	root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	print("VERSION ", ProjectSettings.get_setting("application/config/version"))
	await physics_frame
	for shot in TAKES.size():
		var actor := SaltActor.new()
		actor.configure(shot, Tuning.T if shot == 0 else Tuning.CT, "", true, Preferences.Quality.HIGH)
		root.add_child(actor)
		if shot == 1:
			actor.weapon.primary = Weapons.Kind.SNIPER
		actor.shot_seed = 42001
		actor.spawn(START if shot == 0 else START - Vector3(1.5, 0, 1.18), _yaw(shot))
		var cmd := ActorCommand.new()
		var reports := 0
		var changes := 0
		print("START take=", shot, " frame=", Engine.get_frames_drawn())
		for tick in TAKES[shot]:
			_pose(cmd, shot, tick)
			var fired := actor.simulate(cmd, 1.0 / FPS)
			sound.movement(actor, actor, fired, tick)
			var cue := actor.weapon.cue
			if fired or cue != Loadout.Cue.NONE:
				print("EVENT take=", shot, " tick=", tick, " fired=", fired, " cue=", cue)
			reports += int(fired)
			changes += int(cue == Loadout.Cue.INSERT)
			_follow(actor, shot, tick)
			await physics_frame
		print("END take=", shot, " frame=", Engine.get_frames_drawn(), " position=", actor.position,
			" shots=", reports, " insertions=", changes, " loaded=", actor.weapon.ammo)
		if reports != 1 or changes != int(shot != 1) or actor.weapon.reload_left > 0:
			quit(1)
			return
		actor.free()
	sound.free()
	# Let the mixer flush its last buffers, including with fixed-step capture.
	var until := Time.get_ticks_msec() + 120
	for i in 4:
		await process_frame
	while Time.get_ticks_msec() < until:
		await process_frame
	quit()


func _yaw(shot: int) -> float:
	return YAW if shot == 0 else YAW - PI


func _pose(cmd: ActorCommand, shot: int, tick: int) -> void:
	cmd.clear()
	cmd.yaw = _yaw(shot)
	cmd.walk = true
	cmd.move = Vector3.FORWARD.rotated(Vector3.UP, cmd.yaw) if tick < (52 if shot == 0 else 24) else Vector3.ZERO
	cmd.focus = tick >= 54 if shot == 0 else tick >= 28
	cmd.trigger = tick == (83 if shot == 0 else 55)
	cmd.fire = cmd.trigger
	cmd.crouch = shot == 1 and tick >= 83
	cmd.reload_weapon = (shot == 0 and tick == 99) or (shot == 2 and tick == 75)
	if shot == 2 and tick == 0:
		cmd.slot = Weapons.Slot.SIDEARM


func _follow(actor: SaltActor, shot: int, tick: int) -> void:
	var t := smoothstep(0, TAKES[shot] - 1, tick)
	var heading := lerpf(2.68, 1.74, t)
	var height := 1.32 - 0.63 * actor.zones.stance
	if shot == 1:
		heading = lerpf(-1.33, -2.04, t)
	elif shot == 2:
		heading = lerpf(-2.03, -1.24, t)
	var ahead := Vector3.FORWARD.rotated(Vector3.UP, _yaw(shot))
	var target: Vector3 = actor.position + Vector3.UP * height + ahead * [0.24, 0.31, 0.18][shot]
	lens.fov = [28.0, 31.5, 24.0][shot]
	lens.position = target + Vector3(0, 0.12, 2.64).rotated(Vector3.UP, _yaw(shot) - heading)
	lens.look_at(target)
