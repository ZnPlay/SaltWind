extends SceneTree

# Sample the animated joint on a real strafing character. An older sample
# represents tracking error, not measured display or input latency.
const STEPS := 32
const REPEATS := 4
const FIRST := 98143
const WARMUP := 18
const DT := 1.0 / Tuning.HZ
const LEVELS := ["low", "medium", "high"]
const LABELS := ["now", "past_1", "past_2", "past_3", "project_2"]
var shooter := SaltActor.new()
var target := SaltActor.new()
var output: FileAccess
var samples := 0
var errors := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or DisplayServer.get_name() != "headless":
		printerr("Pass a CSV output path after -- in headless mode.")
		quit(2)
		return
	output = FileAccess.open(args[0], FileAccess.WRITE)
	if not output:
		printerr(error_string(FileAccess.get_open_error()))
		quit(2)
		return
	output.store_line("tier,metres,metres_per_second,direction,aim,attempts,head,body,miss")
	_run.call_deferred()


func _run() -> void:
	var yard := PracticeYard.new()
	root.add_child(yard)
	shooter.configure(0, Tuning.CT, "Shooter", false)
	target.configure(5, Tuning.T, "Runner", true)
	yard.add_child(shooter)
	yard.add_child(target)
	shooter.spawn(Vector3(13, 0.002, 14), 0.0)
	for level in LEVELS.size():
		target.model.apply_quality(level)
		for metres: int in [8, 16, 28]:
			for speed: float in [Tuning.LOW_SPEED, Tuning.WALK_SPEED, Tuning.SPEED]:
				for direction: int in [-1, 1]:
					await _cross(level, metres, speed, direction)
			output.flush()
		print("Tracking ", LEVELS[level], " samples=", samples, " errors=", errors)
	output.close()
	yard.free()
	quit(1 if errors or samples != 3 * 3 * 3 * 2 * LABELS.size() * STEPS * REPEATS else 0)


func _cross(level: int, metres: int, speed: float, direction: int) -> void:
	var cmd := ActorCommand.new()
	cmd.yaw = PI
	cmd.walk = speed == Tuning.WALK_SPEED
	cmd.crouch = speed == Tuning.LOW_SPEED
	cmd.move = Vector3.RIGHT * direction
	var at := shooter.position + Vector3.FORWARD * metres
	target.spawn(at - cmd.move * speed * DT * (WARMUP + (STEPS + 1) * 0.5), PI)
	var history: Array[Vector3] = []
	var heads := PackedInt32Array([0, 0, 0, 0, 0])
	var bodies := heads.duplicate()
	for step in WARMUP + STEPS:
		await physics_frame
		var previous := target.position
		target.simulate(cmd, DT)
		var bone := target.model.get_bone_global_pose(OperatorRig.Joint.HEAD)
		history.push_front(target.model.to_global(bone.origin))
		if history.size() > 4:
			history.pop_back()
		if step < WARMUP:
			continue
		if not target.is_on_floor() or absf((target.position.x - previous.x) * direction / DT - speed) > 0.001:
			printerr("Runner left the course or changed pace at step ", step)
			errors += 1
		var center := shooter.trace(shooter.eye().direction_to(history[0]))
		if center.target != target or not center.headshot:
			printerr("Missed the current animated head at step ", step)
			errors += 1
		var first := FIRST + (0 if direction < 0 else STEPS * REPEATS) + (step - WARMUP) * REPEATS
		for i in LABELS.size():
			var point := history[i] if i < 4 else history[2] + 2.0 * (history[2] - history[3])
			for repeat in REPEATS:
				var hit := _shot(point, first + repeat)
				if hit.target == target:
					if hit.headshot:
						heads[i] += 1
					else:
						bodies[i] += 1
	for i in LABELS.size():
		var n := STEPS * REPEATS
		output.store_csv_line(PackedStringArray([LEVELS[level], metres, speed, direction,
			LABELS[i], n, heads[i], bodies[i], n - heads[i] - bodies[i]]))


func _shot(at: Vector3, shot_seed: int) -> Dictionary:
	var aim := ActorCommand.new()
	aim.face(at - shooter.eye())
	aim.focus = true
	var gear := shooter.weapon
	gear.reset(shot_seed)
	for t in 36:
		gear.advance(aim, 0.0, false, true)
	aim.trigger = true
	aim.fire = true
	if not gear.advance(aim, 0.0, false, true) or gear.kind != Weapons.Kind.RIFLE:
		printerr("Expected the first round of the AR-30")
		errors += 1
		return {"target": null}
	samples += 1
	return shooter.trace(gear.shot_direction)
