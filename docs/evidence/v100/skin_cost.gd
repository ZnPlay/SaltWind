extends SceneTree

# Standalone CPU diagnostic for nine fully posed uniforms. No FPS estimate.
# Use the same script on each PCK with --headless --fixed-fps 30 or 60.
const WARM := 240
const STEPS := 2400
var rigs: Array[RunnerModel] = []
var ticks := 0
var draw_skin := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if DisplayServer.get_name() != "headless" or args.size() != 1 or args[0] not in ["front", "split"]:
		quit(2)
		return
	_run.call_deferred(args[0])


func _drive() -> void:
	ticks += 1
	for i in rigs.size():
		var step := (ticks + i * 17) % 180
		var distance := 0.04 if step >= 96 else 0.08
		rigs[i].pose(distance, step >= 96, step * 0.004, step % 7, false, -0.025,
			maxi(0, 60 - step), step >= 86 and step < 96, Vector3.FORWARD * distance)


func _run(view: String) -> void:
	for i in 9:
		var model := RunnerModel.new()
		root.add_child(model)
		model.position = Vector3(i, 0, 10 if view == "split" and i < 4 else -10)
		model.build(i % 2, 0)
		draw_skin = model.has_method("present")
		if draw_skin:
			model.set("batch_skin", true)
		rigs.append(model)
	var start := 0
	var first_tick := 0
	var presents := 0
	physics_frame.connect(_drive)
	while not first_tick or ticks - first_tick < STEPS:
		await process_frame
		if draw_skin:
			for rig in rigs:
				rig.call("present", Transform3D.IDENTITY)
		# Godot's initial process frame can contain a partial batch. Start
		# measurement at the first complete frame after warm-up.
		if not first_tick and ticks >= WARM:
			first_tick = ticks
			start = Time.get_ticks_usec()
		elif first_tick:
			presents += 1
	var elapsed := Time.get_ticks_usec() - start
	physics_frame.disconnect(_drive)
	if start == 0 or ticks - first_tick != STEPS or presents not in [600, 1200, 2400]:
		printerr("Unexpected step count ", ticks, " ", presents)
		quit(1)
		return
	var signature := []
	for rig in rigs:
		if draw_skin:
			rig.call("present", Transform3D(Basis.IDENTITY, Vector3(0, 0, 20)))
		signature.append(rig.carried.transform)
		for i in rig.get_bone_count():
			signature.append(rig.get_bone_pose(i))
		rig.queue_free()
	print("SKIN ", JSON.stringify({"game": ProjectSettings.get_setting("application/config/version"),
		"view": view, "first_tick": first_tick, "steps": STEPS, "presents": presents, "final_pose": hash(signature),
		"cpu_us_per_step": float(elapsed) / STEPS}))
	await process_frame
	quit(0)
