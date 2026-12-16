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
	yard.queue_free()
	await tree.process_frame
	return true
