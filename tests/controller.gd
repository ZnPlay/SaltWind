extends "res://tests/suite.gd"

const DT := 1.0 / Tuning.HZ


func run() -> bool:
	var main := (load("res://game/main.tscn") as PackedScene).instantiate()
	tree.root.add_child(main)
	main.start_match(Tuning.CT, true)
	await frames(3)
	var game: MatchController = main.arena
	var actor := game.player
	var ready_before := game.ready_left
	Input.action_press("sw_right")
	main._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await frames(600)
	check(tree.paused and game.ready_left == ready_before, "R08 Ready frozen for 600 steps")
	main.resume_game()
	check(not Input.is_action_pressed("sw_right"), "Focus loss clears held actions")
	await frames(1)
	check(game.ready_left == ready_before - 1, "Resume without catching up")
	var motion := InputEventMouseMotion.new()
	motion.screen_relative = Vector2(120, 5000)
	game.controls.handle(motion, true)
	check(is_equal_approx(game.controls.command.yaw, -deg_to_rad(14.4)), "120 mouse pixels at the default 0.120 degrees per pixel")
	check(game.controls.command.pitch == -Tuning.PITCH_LIMIT, "Pitch clamp")
	game.controls.reset(0)
	game.ready_left = 1
	await frames(3)
	check(game.phase == MatchController.Phase.PLAYING, "Ready to Playing")
	var snap := actor.position
	Input.action_press("sw_fire")
	await frames(1)
	var ammo := actor.weapon.ammo
	main._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	var tick := game.tick
	await frames(60)
	check(tree.paused and game.tick == tick and ammo == Weapons.CAPACITY[Weapons.Kind.RIFLE] - 1, "Pause stops play clock")
	main.resume_game()
	await frames(20)
	check(actor.weapon.ammo == ammo and actor.position.distance_to(snap) < 0.025, "No stale fire or movement")
	game.set_physics_process(false)
	await _movement(actor)
	await _lean(actor)
	await _shots(game)
	main.start_match(Tuning.T, true)
	await frames(2)
	check(main.arena.match_id == 2 and main.arena.team == 1 and main.arena.player.hp == 100, "Reset with T")
	main.show_menu()
	await frames(2)
	check(main.arena == null and main.menu.visible and not tree.paused, "Exit to home")
	main.queue_free()
	await tree.process_frame
	return true


func _movement(actor: SaltActor) -> void:
	var cmd := ActorCommand.new()
	actor.spawn(Vector3(0, 0.001, 8), 0)
	cmd.move = Vector3(1, 0, -1)
	for i in 60:
		await tree.physics_frame
		actor.simulate(cmd, DT)
	check(absf(Vector2(actor.position.x, actor.position.z - 8).length() - 5.5) < 0.01, "Diagonal normalized")
	cmd.move = Vector3.RIGHT
	cmd.walk = true
	cmd.jump = true
	var begin := actor.position.x
	var peak := 0.0
	for i in 60:
		await tree.physics_frame
		actor.simulate(cmd, DT)
		cmd.jump = false
		peak = maxf(peak, actor.position.y)
	check(peak > 0.8 and actor.is_on_floor(), "Jump and land")
	check(absf(actor.position.x - begin - 3.0) < 0.01, "Walk speed")
	cmd.clear()
	cmd.crouch = true
	cmd.move = Vector3.FORWARD
	actor.spawn(Vector3(7, 0.001, 3), 0)
	for i in 60:
		await tree.physics_frame
		actor.simulate(cmd, DT)
	check(actor.crouched and absf(actor.position.z - 1.0) < 0.01, "Crouch 2 m/s under canopy")
	cmd.crouch = false
	await tree.physics_frame
	actor.simulate(cmd, DT)
	check(actor.crouched and not actor.can_stand(), "Cannot stand under low ceiling")
	for i in 115:
		await tree.physics_frame
		actor.simulate(cmd, DT)
	check(not actor.crouched and actor.eye_height == Tuning.EYE, "Stands on reaching clearance")
	actor.spawn(Vector3(-6, 0.001, 4), 0)
	for i in 90:
		await tree.physics_frame
		actor.simulate(cmd, DT)
	check(actor.position.z >= 0.69 and actor.position.z < 0.73, "Wall collision")


func _lean(actor: SaltActor) -> void:
	var cmd := ActorCommand.new()
	actor.spawn(Vector3(2, 0.002, 8), 0)
	var offsets := PackedFloat32Array([0.0])
	for step in SaltActor.LEAN_TICKS * 2:
		cmd.lean = -1 if step < SaltActor.LEAN_TICKS else 0
		await tree.physics_frame
		actor.simulate(cmd, DT)
		offsets.append(actor.eye().x - actor.position.x)
	var mirror := offsets.duplicate()
	mirror.reverse()
	check(offsets == mirror and is_equal_approx(offsets[SaltActor.LEAN_TICKS], -HitZones.REACH),
		"Equal lean and return timing with no foot movement")
	for block in ["sprint", "interact", "loot", "carry", "jump"]:
		cmd.lean = 1
		actor.carrying_hostage = block == "carry"
		cmd.move = Vector3.FORWARD if block == "sprint" else Vector3.ZERO
		cmd.sprint = block == "sprint"
		cmd.interact = block == "interact"
		cmd.loot = block == "loot"
		cmd.jump = block == "jump"
		await tree.physics_frame
		actor.simulate(cmd, DT)
		check(actor.lean == 0.0 and cmd.lean == 0, "Clear latched lean during " + block)
	actor.spawn(Vector3(2, 0.002, 8), 0)
	check(actor.lean == 0.0 and actor.rendered_lean() == 0.0, "Respawn clears lean interpolation")


func _shots(game: MatchController) -> void:
	var a := game.player
	var b := game.actors[1]
	var c := game.actors[2]
	a.spawn(Vector3(-6, 0.002, 4), 0)
	await frames(2)
	game.emit_attack(a, Vector3.FORWARD)
	game.resolve_attacks()
	check(c.hp == 100 and a.trace(Vector3.FORWARD).target == null, "World occludes target")
	a.spawn(Vector3(0, 0.002, 8), 0)
	c.team = a.team
	var hp_before_cover := b.hp
	c.spawn(Vector3(0, 0.002, 1), 0)
	await frames(2)
	game.emit_attack(a, Vector3.FORWARD)
	game.resolve_attacks()
	check(c.hp == 100 and b.hp == hp_before_cover and a.trace(Vector3.FORWARD).target == c, "Ally blocks without damage")
	c.eliminate()
	b.spawn(Vector3(0, 0.01, -4), PI)
	await frames(2)
	var cmd := ActorCommand.new()
	cmd.fire = true
	var shots: Array[int] = []
	for i in 25:
		await tree.physics_frame
		if a.simulate(cmd, DT):
			shots.append(i)
			game.emit_attack(a, a.eye().direction_to(b.position + Vector3.UP * 1.1))
			game.resolve_attacks()
			check(b.hp == 100 - 25 * shots.size(), "Hit %d HP %d" % [shots.size(), b.hp])
	check(shots == [0, 8, 16, 24] and a.weapon.ammo == 26, "Rifle interval of eight ticks")
	check(b.hp == 0 and b.collision_layer == 0 and b.shape.disabled, "Immediate elimination")
	cmd.fire = false
	cmd.reload_weapon = true
	a.simulate(cmd, DT)
	cmd.reload_weapon = false
	for i in 113:
		await tree.physics_frame
		a.simulate(cmd, DT)
	check(a.weapon.ammo == 26 and a.weapon.reload_left == 1, "Reload incomplete at 113 ticks")
	a.simulate(cmd, DT)
	check(a.weapon.ammo == 30 and a.weapon.reserve == 86 and a.weapon.reload_left == 0, "Transfer at 114 ticks")
	a.weapon.magazines[Weapons.Kind.RIFLE] = 0
	cmd.fire = true
	check(not a.simulate(cmd, DT) and a.weapon.reload_left == 114, "Trigger with empty magazine reloads")
