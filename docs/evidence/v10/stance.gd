extends SceneTree

# Sample the same flat-ground skeleton trajectories in 0.9.0 and 0.10.0.
# Units in the CSV are metres in the unrotated, root-relative skeleton.
const J := OperatorRig.Joint
const PROFILES := [
	["walk", Vector3.FORWARD * 3.0], ["run", Vector3.FORWARD * 5.5],
	["back", Vector3.BACK * 5.5], ["strafe", Vector3.RIGHT * 5.5],
	["sneak", Vector3.FORWARD * 2.0]
]


func _initialize() -> void:
	_measure.call_deferred()


func _measure() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1:
		quit(2)
		return
	var out := FileAccess.open(args[0], FileAccess.WRITE)
	if not out:
		printerr(error_string(FileAccess.get_open_error()))
		quit(2)
		return
	var model := RunnerModel.new()
	root.add_child(model)
	model.build(Tuning.CT)
	out.store_line("profile,tick,foot,x,y,z,toe_y,heel_y,tilt,head_error")
	for spec in PROFILES:
		model.respawn(0)
		var motion: Vector3 = spec[1] / 60.0
		var crouch: bool = spec[0] == "sneak"
		var expected := Vector3(0, 1.017, -0.131) if crouch else Vector3(0, 1.624, -0.105)
		for t in 240:
			model.pose(motion.length(), crouch, 0, 0, false, 0, 0, false, motion)
			var head := model.get_bone_global_pose(J.HEAD).origin
			for side in 2:
				var foot := model.get_bone_global_pose(J.FOOT_L + side)
				var toe := foot * Vector3(0, -0.098, -0.193)
				var heel := foot * Vector3(0, -0.098, 0.095)
				out.store_line("%s,%d,%d,%.7f,%.7f,%.7f,%.7f,%.7f,%.7f,%.7f" % [
					spec[0], t, side, foot.origin.x, foot.origin.y, foot.origin.z,
					toe.y, heel.y, -foot.basis.z.y, head.distance_to(expected)])
	model.free()
	out.close()
	quit()
