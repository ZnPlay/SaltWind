extends "res://tests/suite.gd"


func run() -> bool:
	var yard := PracticeYard.new()
	tree.root.add_child(yard)
	var actor := SaltActor.new()
	actor.configure(0, Tuning.CT, "移動測試", false)
	yard.add_child(actor)
	actor.spawn(Vector3(-14, 0.002, 12), 0)
	var prefs := Preferences.new()
	prefs.transient = true
	prefs.apply(tree.root, false)
	var control := PlayerController.new(prefs)
	await frames(2)
	actor.simulate(control.sample(), 1.0 / Tuning.HZ)
	var start := actor.position
	var clock := Time.get_ticks_usec()
	var frame := Engine.get_process_frames()
	Input.action_press("sw_right")
	for i in 5 * Tuning.HZ:
		await tree.physics_frame
		actor.simulate(control.sample(), 1.0 / Tuning.HZ)
	Input.action_release("sw_right")
	var elapsed := (Time.get_ticks_usec() - clock) / 1000000.0
	var distance := actor.position.x - start.x
	print("MOVE cap=%d frames=%d wall=%.3fs ticks=300 distance=%.6fm" % [
		Engine.max_fps, Engine.get_process_frames() - frame, elapsed, distance])
	check(absf(distance - Tuning.SPEED * 5.0) <= 0.01, "Five-second flat displacement")
	check(is_equal_approx(actor.position.z, start.z), "Straight movement")
	await _bot_motion(actor)
	await _weapon_paces(actor)
	yard.queue_free()
	await tree.process_frame
	return true


func _bot_motion(actor: SaltActor) -> void:
	actor.spawn(Vector3(-12, 0.002, 11), 0.0)
	var dt := 1.0 / Tuning.HZ
	var cmd := ActorCommand.new()
	cmd.move = Vector3.RIGHT
	var last := 0.0
	var smooth := true
	for i in 12:
		await tree.physics_frame
		actor.simulate(cmd, dt, true)
		var speed := actor.velocity.x
		smooth = smooth and speed >= last and speed - last <= Tuning.BOT_ACCELERATION * dt + 0.001
		last = speed
	check(smooth and is_equal_approx(last, Tuning.SPEED), "Bot accelerates to the same top speed")
	cmd.move = Vector3.LEFT
	await tree.physics_frame
	actor.simulate(cmd, dt, true)
	check(actor.velocity.x > 0 and actor.velocity.x < last, "Bot brakes before reversing")
	cmd.clear()
	cmd.interact = true
	await tree.physics_frame
	actor.simulate(cmd, dt, true)
	check(is_zero_approx(actor.velocity.x), "Objective hold cancels travel without drifting")


func _weapon_paces(actor: SaltActor) -> void:
	var speeds := PackedFloat32Array()
	for kind in Weapons.Kind.size():
		actor.weapon.primary = Weapons.Kind.SNIPER if kind == Weapons.Kind.SNIPER else Weapons.Kind.RIFLE
		actor.spawn(Vector3(-12, 0.002, 11), 0.0)
		var cmd := ActorCommand.new()
		for step in 4:
			await tree.physics_frame
			actor.simulate(cmd, 1.0 / Tuning.HZ)
		cmd.slot = maxi(0, kind - 1)
		cmd.move = Vector3(1, 0, -1)
		var scale: float = Weapons.MOVE_SCALE[kind]
		var valid := true
		for tick in 32:
			await tree.physics_frame
			cmd.walk = tick == 1
			cmd.crouch = tick == 2
			cmd.sprint = tick >= 17
			var before := actor.position
			actor.simulate(cmd, 1.0 / Tuning.HZ)
			cmd.slot = -1
			var delta := actor.position - before
			var speed := Vector2(delta.x, delta.z).length() * Tuning.HZ
			if tick == 0:
				speeds.append(speed)
				if kind != Weapons.Kind.KNIFE:
					var moving_cone: float = Weapons.HIP_CONE[kind] + Weapons.MOVING_CONE[kind]
					valid = valid and absf(actor.weapon.spread - moving_cone) < 0.001
				valid = valid and actor.weapon.kind == kind and absf(speed - Tuning.SPEED * scale) < 0.001
			elif tick == 1:
				valid = valid and absf(speed - Tuning.WALK_SPEED * scale) < 0.001
			elif tick == 2:
				valid = valid and absf(speed - Tuning.LOW_SPEED * scale) < 0.001
			elif tick == 31:
				valid = valid and actor.sprinting and absf(speed - Tuning.SPRINT_SPEED * scale) < 0.001
		check(valid, "Equipped stride, walk, crouch and diagonal sprint " + Weapons.CODES[kind])
	check(speeds[1] < speeds[0] and speeds[0] < speeds[2] and speeds[2] < speeds[3], "Distinct weapon handling speeds")
