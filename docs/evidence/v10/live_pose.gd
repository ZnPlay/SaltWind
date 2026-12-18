extends SceneTree

# Give nine bots their in-game rigs in four headless batch replays. Do not
# drive the skeleton from a recorded path or replace the live controllers.
const Matches := preload("res://tests/matches.gd")
const J := OperatorRig.Joint
var main: Node
var previous := -1
var ready := false
var report: Dictionary
var output: FileAccess


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if DisplayServer.get_name() != "headless" or args.size() != 1:
		printerr("Supply a JSONL target in headless mode.")
		quit(2)
		return
	output = FileAccess.open(args[0], FileAccess.WRITE)
	if not output:
		printerr(error_string(FileAccess.get_open_error()))
		quit(2)
		return
	_run.call_deferred()


func _run() -> void:
	main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	main.prefs.data.primary = Weapons.Kind.RIFLE
	var suite := Matches.new()
	suite.seed_value = 42001
	suite.tree = self
	physics_frame.connect(_observe)
	for index in [9, 30, 27, 42]:
		report = {"poses": 0, "grounded": 0, "invalid": 0, "sloped": 0, "tilt_limit": 0,
			"knee_min": 1.0, "sole_min": 1.0, "head_max": 0.0, "head_out": 0, "transitions": 0,
			"instant_max": 0.0, "instant_out": 0,
			"changing_max": 0.0, "changing_out": 0, "moving": 0, "low": 0, "levels": [0, 0, 0]}
		ready = false
		previous = -1
		var row: Dictionary = await suite._play(main, suite._spec(index))
		row.signature = suite._signature()
		if not ready or not row.ok or previous != row.tick or report.poses == 0 or report.invalid:
			printerr("Missing or invalid samples ", row)
			quit(1)
			return
		print("Pose check ", index, " ", report)
		output.store_line(JSON.stringify({"match": row, "measurements": report}))
		output.flush()
	physics_frame.disconnect(_observe)
	output.close()
	main.queue_free()
	await process_frame
	quit(0)


func _observe() -> void:
	var game: MatchController = main.arena
	if not is_instance_valid(game):
		return
	if not ready and game.phase == MatchController.Phase.READY:
		for bot in game.bots:
			var actor := bot.actor
			var tier := (actor.actor_id - 1) % 3
			if actor.model == null:
				actor.model = RunnerModel.new()
				actor.add_child(actor.model)
				actor.model.build(actor.team, tier)
			actor.model.apply_quality(tier)
			actor.model.respawn(actor.yaw)
		ready = true
	if not ready or game.tick == previous:
		return
	previous = game.tick
	if game.phase != MatchController.Phase.PLAYING or previous == 0:
		return
	for bot in game.bots:
		var actor := bot.actor
		if actor.hp and actor.model:
			_sample(actor)


func _sample(actor: SaltActor) -> void:
	var rig := actor.model
	report.poses += 1
	report.levels[rig._quality] += 1
	if actor.crouched:
		report.low += 1
	if Vector2(actor.velocity.x, actor.velocity.z).length() > 0.1:
		report.moving += 1
	var head := rig.get_bone_global_pose(J.HEAD).origin
	var delta := head - actor.zones.head.position
	# Distance to the short line segment at the centre of the head capsule.
	var axis := HitZones.HEAD_HEIGHT * 0.5 - HitZones.HEAD_RADIUS
	var outside := (delta - Vector3.UP * clampf(delta.y, -axis, axis)).length() > HitZones.HEAD_RADIUS
	if not head.is_finite():
		report.invalid += 1
	if rig.gait.drop != float(actor.crouched):
		# Check the old, instantaneous target position against this very same
		# rendered skeleton. Keep live collision volumes and gameplay untouched.
		var instant := head - HitZones.head_offset(actor.crouched)
		var nearest := Vector3.UP * clampf(instant.y, -axis, axis)
		report.instant_max = maxf(report.instant_max, instant.length())
		report.instant_out += int(instant.distance_to(nearest) > HitZones.HEAD_RADIUS)
		report.transitions += 1
		report.changing_max = maxf(report.changing_max, delta.length())
		report.changing_out += int(outside)
	else:
		report.head_max = maxf(report.head_max, delta.length())
		report.head_out += int(outside)
	if not actor.is_on_floor():
		return
	report.grounded += 1
	var normal := actor.get_floor_normal()
	if normal.y < 0.7:
		report.tilt_limit += 1
		return
	if normal.y < 0.999:
		report.sloped += 1
		normal = normal.rotated(Vector3.UP, -actor.yaw)
	else:
		normal = Vector3.UP
	# Report clearance above the local contact plane of the movement capsule.
	# A sole crossing a ramp edge can encounter two different surface normals.
	var lift := Tuning.RADIUS * (1.0 - normal.y)
	for i in 2:
		var knee := rig.get_bone_global_pose(J.KNEE_L + i)
		var boot := rig.get_bone_global_pose(J.FOOT_L + i)
		if not boot.is_finite() or not knee.is_finite():
			report.invalid += 1
		var toe := normal.dot(boot * OperatorGait.TOE)
		var heel := normal.dot(boot * OperatorGait.HEEL)
		report.sole_min = minf(report.sole_min, minf(toe, heel) + lift)
		report.knee_min = minf(report.knee_min, normal.dot(knee.origin) + lift)
