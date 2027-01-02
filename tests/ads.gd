extends "res://tests/suite.gd"

const DT := 1.0 / Tuning.HZ


func _right(down := true) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_RIGHT
	event.pressed = down
	return event


func _key(code: Key, down := true, repeat := false) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = down
	event.echo = repeat
	return event


func run() -> bool:
	var main := (load("res://game/main.tscn") as PackedScene).instantiate()
	tree.root.add_child(main)
	_inputs(main.prefs)
	main.start_match(Tuning.CT, true)
	await frames(3)
	var game: MatchController = main.arena
	# Instantiate the actual camera and window even with the dummy renderer.
	if not game.camera:
		game.simulation_only = false
		game._setup_view()
	game.handle(_right())
	check(not game.controls.command.focus, "Ready rejects ADS")
	game.handle(_key(KEY_Q))
	check(game.controls.command.lean == 0, "Ready rejects lean toggles")
	game.ready_left = 1
	await frames(4)
	var cmd := game.controls.command
	var player := game.player
	var target := game.actors[1]
	var center := tree.root.get_visible_rect().get_center()
	_view_model(game, center)
	var normal := game.camera.project_ray_normal(center)
	check(normal.is_equal_approx(cmd.forward()) and player.trace(normal).target == target, "Hip view center")
	game.handle(_right())
	await frames(14)
	check(game.camera.fov == Weapons.FOV[Weapons.Kind.RIFLE] and game.equipment.lens.is_visible_in_tree(), "ADS raises window and narrows field")
	var lens_center := game.camera.unproject_position(game.equipment.lens.global_position)
	check(lens_center.distance_to(center) < 0.1, "Window projection is centered")
	var zoom := game.camera.project_ray_normal(center)
	check(zoom.is_equal_approx(normal) and player.trace(zoom).target == target, "Same target and center ray")
	Input.action_press("sw_fire")
	await frames(1)
	Input.action_release("sw_fire")
	check(target.hp == 0 and game.last_hit_was_head and player.weapon.ammo == 29 and player.weapon.cooldown == 8,
		"Settled ADS at eye level scores a rifle headshot")
	main.pause_game()
	check(game.equipment.lens.position.x > 0.09 and game.controls.aim == 0.0 and game.camera.fov == Tuning.FOV, "Pause restores hip view immediately")
	main.resume_game()
	await frames(2)
	check(not cmd.focus and player.weapon.ammo == 29, "No stale toggle or shot on resume")
	game.handle(_right())
	game.controls.queued_reload = true
	await frames(12)
	check(not cmd.focus and player.weapon.reload_left > 0 and game.controls.aim == 0.0, "Reload clears ADS")
	game.handle(_right())
	await frames(3)
	check(not cmd.focus, "Cannot open during reload")
	await _lean(main, game, center)
	main.prefs.data.mode = Tuning.DEMOLITION
	main.start_match(Tuning.T, false, seed_value)
	await frames(8)
	game = main.arena
	game.ready_left = 1
	game.player.spawn(game.market.layout.zone_center(0) + Vector3.UP * 0.01, 0.0)
	game.controls.reset(0.0)
	await frames(5)
	game.handle(_right())
	await frames(11)
	check(game.controls.aim == 1.0, "Open at site")
	Input.action_press("sw_use")
	await frames(11)
	Input.action_release("sw_use")
	check(game.demolition.progress[0] > 0 and game.controls.aim == 0.0, "Objective interaction exits ADS")
	game.handle(_right())
	await frames(11)
	game.player.eliminate()
	game._record_exit(game.player, game.actors[6])
	check(not game.controls.command.focus and game.controls.aim == 0.0, "Spectator starts unzoomed")
	main.show_menu()
	main.queue_free()
	await tree.process_frame
	return true


func _lean(main: Node, game: MatchController, center: Vector2) -> void:
	var player := game.player
	var camera := game.camera
	var target := game.actors[2]
	player.spawn(Vector3(2, 0.002, 8), 0)
	game.controls.reset(0.0)
	await frames(3)
	game.handle(_key(KEY_Q))
	game.handle(_key(KEY_Q, true, true))
	game.handle(_key(KEY_Q, false))
	await frames(12)
	check(player.lean == -1.0, "Default lean persists on release and ignores keyboard repeat")
	game.handle(_key(KEY_E))
	game.handle(_right())
	await frames(22)
	check(player.lean == 1.0 and game.controls.aim == 1.0, "Opposite key switches sides during ADS")
	game.handle(_key(KEY_E, false))
	game.handle(_key(KEY_E))
	game.handle(_key(KEY_E, false))
	await frames(12)
	check(player.lean == 0.0 and game.controls.aim == 1.0, "Same key centers without cancelling ADS")
	game.handle(_key(KEY_Q))
	game.handle(_key(KEY_Q, false))
	await frames(12)
	main.pause_game()
	main.resume_game()
	await frames(12)
	check(player.lean == 0.0 and game.controls.command.lean == 0, "Pause clears latched lean")
	main.prefs.data.lean_hold = true
	# Aim along the edge of the practice barrier, initially out of sight.
	player.spawn(Vector3(-4.18, 0.002, 2), 0)
	target.spawn(Vector3(-3.84, 0.002, -3), PI)
	game.controls.reset(0.0)
	await frames(4)
	var origin := player.eye()
	check(player.trace(Vector3.FORWARD).target == null, "Cover blocks the upright shot")
	Input.action_press("sw_lean_left")
	await frames(12)
	check(player.lean == -1.0 and is_equal_approx(camera.rotation.z, HitZones.LEAN_ROLL)
		and is_equal_approx(camera.global_position.x, origin.x - HitZones.REACH), "Left lean offsets and rolls the view")
	Input.action_press("sw_lean_right")
	await frames(12)
	check(player.eye().is_equal_approx(origin) and camera.rotation.z == 0.0, "Holding both lean keys centers the view")
	Input.action_release("sw_lean_left")
	game.handle(_right())
	await frames(18)
	var axis := camera.project_ray_normal(center)
	var hit := player.trace(axis)
	check(player.lean == 1.0 and is_equal_approx(camera.rotation.z, -HitZones.LEAN_ROLL)
		and is_equal_approx(player.position.x, origin.x) and not game.controls.command.interact,
		"Right lean leaves the feet in cover without using the objective")
	check(camera.unproject_position(game.equipment.lens.global_position).distance_to(center) < 0.1
		and axis.is_equal_approx(Vector3.FORWARD) and camera.global_position.is_equal_approx(player.eye())
		and hit.target == target and hit.headshot, "Offset ADS, reticle and shot agree at a corner")
	Input.action_press("sw_fire")
	await frames(1)
	Input.action_release("sw_fire")
	check(game.last_hit_was_head and target.hp == 0, "Can fire from the displayed lean around cover")
	game.handle(_right(false))
	player.spawn(Vector3(23.595, 0.002, 4), 0.0)
	await frames(12)
	var limit := player.lean
	check(limit > 0.0 and limit < 0.6 and player.eye().x + SaltActor.PEEK_RADIUS <= 24.001
		and player.zones.head.global_position.x + HitZones.HEAD_RADIUS < 24.0, "Wall stops both camera and head")
	Input.action_release("sw_lean_right")
	await frames(1)
	check(player.lean < limit, "Letting go at the wall retracts immediately")
	Input.action_press("sw_lean_right")
	game.controls.command.yaw = PI
	Input.action_press("sw_crouch")
	await frames(15)
	check(player.lean == 1.0 and player.crouched and player.eye().x < player.position.x - 0.28,
		"Turning away from cover restores crouched lean in local space")
	main.pause_game()
	check(player.lean == 0.0 and camera.rotation.z == 0.0 and not Input.is_action_pressed("sw_lean_right"),
		"Pause clears lean and held input")
	main.resume_game()
	await frames(2)
	main.prefs.data.lean_hold = false


func _inputs(prefs: Preferences) -> void:
	var controls := PlayerController.new(prefs)
	controls.handle(_right(), true)
	check(controls.command.focus, "Default ADS begins on press")
	controls.handle(_right(false), true)
	check(not controls.command.focus, "Default ADS ends on release")
	prefs.data.ads_hold = false
	for rate in [30, 60, 120]:
		var dt: float = 1.0 / rate
		controls.reset(0.0)
		controls.handle(_right(), true)
		controls.handle(_right(false), true)
		var ticks := ceili(Weapons.RAISE_TIME[Weapons.Kind.RIFLE] * rate)
		for n in ticks - 1:
			controls.advance_view(dt)
		check(controls.aim > 0.0 and controls.aim < 1.0, "Progress before ADS deadline at %d Hz" % rate)
		controls.advance_view(dt)
		check(controls.aim == 1.0, "Fully open at tick %d for %d Hz" % [ticks, rate])
		controls.handle(_right(), true)
		for n in ceili(Tuning.ADS_OUT * rate):
			controls.advance_view(dt)
		check(controls.aim == 0.0, "Exit at %d Hz" % rate)
	controls.handle(_right(), true)
	controls.advance_view(Weapons.RAISE_TIME[Weapons.Kind.RIFLE] * 0.5)
	controls.handle(_right(), true)
	controls.advance_view(Tuning.ADS_OUT * 0.25)
	check(is_equal_approx(controls.aim, smoothstep(0.0, 1.0, 0.25)), "Reversal starts from current pose")
	prefs.data.ads_hold = true
	controls.reset(0.0)
	controls.handle(_right(), true)
	controls.advance_view(Weapons.RAISE_TIME[Weapons.Kind.RIFLE])
	var motion := InputEventMouseMotion.new()
	motion.screen_relative = Vector2(100, 50)
	for scale in [0.2, 0.68, 0.70, 1.0]:
		controls.command.yaw = 0.0
		controls.command.pitch = 0.0
		prefs.data.ads_scale = scale
		controls.handle(motion, true)
		check(is_equal_approx(controls.command.yaw, -deg_to_rad(12.0 * scale))
			and is_equal_approx(controls.command.pitch, -deg_to_rad(6.0 * scale)), "Sensitivity %s" % scale)
	controls.handle(_right(false), true)
	check(not controls.command.focus, "Release exits hold mode")
	prefs.data.keys.focus = KEY_J
	prefs.apply(tree.root, false)
	controls.handle(_right(), true)
	check(not controls.command.focus, "Old binding disabled")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_J
	key.pressed = true
	controls.handle(key, true)
	check(controls.command.focus, "Physical key binding enters ADS")
	key.pressed = false
	controls.handle(key, true)
	check(not controls.command.focus, "Physical key binding release")
	prefs.data = Preferences.DEFAULTS.duplicate(true)
	prefs.apply(tree.root, false)

# Exercise the visible model independently of gameplay. Near a corner the
# entire view model must stay inside the player's radius in every pose.
func _view_model(game: MatchController, center: Vector2) -> void:
	var view := game.equipment
	var pawn := game.player
	var stable := true
	var old_velocity := pawn.velocity
	pawn.velocity = Vector3.RIGHT * Tuning.SPEED
	var parts := view.find_children("*","MeshInstance3D",true,false)
	var geometry := {}
	for kind in 4:
		pawn.weapon.kind = kind as Weapons.Kind
		var peak := 0.0
		var failed_pose := ""
		for frame in 25:
			var aim := 1.0 if frame in [1,2] and kind != Weapons.Kind.KNIFE else 0.0
			var fraction := (frame - 4) / 20.0
			pawn.weapon.reload_left = roundi(Weapons.RELOAD[kind] * fraction) if frame >= 5 else 0
			pawn.weapon.draw_left = Weapons.DRAW[kind] if frame == 3 else 0
			pawn.weapon.delays[kind] = roundi(Weapons.INTERVAL[kind] * maxf(fraction,0))
			view.kick = 1.0 if frame == 2 else 0.0
			view.update_view(pawn,aim,DT,1.0 if frame == 4 else 0.0)
			if aim > 0.0:
				var projected := game.camera.unproject_position(view.lens.global_position)
				stable = stable and projected.distance_to(center) < 0.1
			for part: MeshInstance3D in parts:
				if not part.is_visible_in_tree():
					continue
				if not geometry.has(part.mesh):
					geometry[part.mesh] = part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
				var points: PackedVector3Array = geometry[part.mesh]
				var local := game.camera.global_transform.affine_inverse()*part.global_transform
				for vertex in points:
					var radius := (local * vertex).length()
					if radius > peak:
						peak = radius
						failed_pose = "%s %d" % [part.name, frame]
		print("VIEW_RADIUS ", kind, " ", peak, " ", failed_pose)
		check(peak < Tuning.RADIUS, "Collision clearance for %s" % Weapons.CODES[kind])
	check(parts.size() == 11 and view.glass in parts and view.casing in parts and not view.casing.visible
		and parts == view.find_children("*", "MeshInstance3D", true, false),
		"Weapon swaps reuse all meshes, including the reflex pane and spent case")
	# A knife contact cannot leave a muzzle impulse queued for the next gun.
	view.kick = 1.0
	view.update_view(pawn, 0.0, DT)
	pawn.weapon.reset(42)
	view.update_view(pawn, 0.0, DT)
	check(view.kick == 0.0 and not view.flash.visible, "No discharge on drawing a gun after a slash")
	check(stable,"ADS center stays fixed during a step and kick")
	pawn.velocity = old_velocity
	pawn.weapon.reload_left = 0
	view.kick = 1.0
	view.update_view(pawn, 1.0, 0.2)
	var first := view.lens.transform
	view.update_view(pawn, 1.0, DT)
	var travel := first.origin.z - view.lens.position.z
	check(travel > 0.0 and view.kick == 0.0, "One impulse survives a slow frame")
	var angles := first.basis.get_euler() - view.lens.rotation
	check(is_equal_approx(angles.x, 0.025228125) and is_equal_approx(angles.z, -0.0273125)
		and is_equal_approx(travel, 0.023), "Rifle ADS lifts without adding roll or rearward travel")
	view.update_view(pawn, 0.0, 0.25)
