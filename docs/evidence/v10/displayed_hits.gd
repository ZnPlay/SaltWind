extends SceneTree

# Read an unlit fiducial on the actual animated head back from the frame.
# Fire one ideal ray per displayed pose on the next physics step. Compare
# the production snapshot with the former end-of-tick trace in the same run.
const FRAME := preload("res://game/match/shot_frame.gd")
const OFFSETS := [-0.19, -0.07, 0.0, 0.07, 0.19]
const DT := 1.0 / Tuning.HZ
var shooter := SaltActor.new()
var target := SaltActor.new()
var actors: Array[SaltActor] = [shooter, target]
var shown := FRAME.new()
var view := Camera3D.new()
var cmd := ActorCommand.new()
var tick := 0
var sample := Vector2.ZERO
var sampled := -1
var samples := 0
var before := 0
var after := 0
var errors := 0
var scale := 0.0
var discrepancy := 0.0
var csv: FileAccess


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or DisplayServer.get_name() == "headless":
		printerr("Run with a real viewport and pass a CSV path after --.")
		quit(2)
		return
	csv = FileAccess.open(args[0], FileAccess.WRITE)
	if not csv:
		printerr(error_string(FileAccess.get_open_error()))
		quit(2)
		return
	csv.store_line("frame_tick,shot_tick,x_px,y_px,offset_cm,expected_head,after_movement,presented")
	_start.call_deferred()


func _start() -> void:
	var yard := PracticeYard.new()
	root.add_child(yard)
	shooter.configure(0, Tuning.CT, "Shooter", false)
	target.configure(1, Tuning.T, "Target", true)
	yard.add_child(shooter)
	yard.add_child(target)
	shooter.spawn(Vector3(13, 0.002, 14), 0.0)
	target.spawn(Vector3(9.7, 0.002, 2), PI)
	yard.add_child(view)
	view.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	view.fov = 18.0
	view.current = true
	view.global_position = shooter.eye()
	var sun := DirectionalLight3D.new()
	yard.add_child(sun)
	sun.rotation = Vector3(-0.61, -0.33, 0)
	_marker()
	cmd.yaw = PI
	cmd.move = Vector3.RIGHT
	process_frame.connect(_capture)
	RenderingServer.frame_post_draw.connect(_read_pixels)
	physics_frame.connect(_step)


func _marker() -> void:
	var mount := BoneAttachment3D.new()
	target.model.add_child(mount)
	mount.bone_idx = OperatorRig.Joint.HEAD
	var dot := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.052
	mesh.height = 0.104
	var mat := StandardMaterial3D.new()
	mat.no_depth_test = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.render_priority = 99
	mat.albedo_color = Color.GREEN
	mesh.material = mat
	dot.mesh = mesh
	mount.add_child(dot)


func _capture() -> void:
	shown.capture(actors, view.global_position, tick)


func _read_pixels() -> void:
	if tick < 21 or tick >= 53:
		return
	var image := root.get_texture().get_image()
	var size := image.get_size()
	var factor := Vector2(size) / root.get_visible_rect().size
	var sum := Vector2.ZERO
	var count := 0
	# Read the central strip, independently of the collision shapes.
	for y in range(size.y / 2 - 26, size.y / 2 + 26):
		for x in size.x:
			var c := image.get_pixel(x, y)
			if c.g > 0.74 and c.r < 0.18 and c.b < 0.18:
				count += 1
				sum += Vector2(x + 0.5, y + 0.5)
	if not count:
		printerr("Missing marker at tick ", tick)
		errors += 1
		return
	sample = sum / count
	sampled = tick
	var bone := target.model.get_bone_global_pose(OperatorRig.Joint.HEAD).origin
	var center := target.model.get_global_transform_interpolated() * bone
	var point := view.unproject_position(center)
	discrepancy = maxf(discrepancy, (point * factor).distance_to(sample))
	# Convert metres on this depth plane to logical viewport coordinates.
	scale = view.unproject_position(center + Vector3.RIGHT).x - point.x
	sample /= factor


func _step() -> void:
	tick += 1
	if tick > 53:
		process_frame.disconnect(_capture)
		RenderingServer.frame_post_draw.disconnect(_read_pixels)
		physics_frame.disconnect(_step)
		shooter.get_parent().queue_free()
		await process_frame
		csv.close()
		print("Views ", samples, " center hits before ", before, " after ", after,
			" max marker error px ", discrepancy, " failures ", errors)
		quit(1 if samples == 0 or after != samples or discrepancy > 1.0 or errors else 0)
		return
	if tick < 22 or sampled != tick - 1:
		target.simulate(cmd, DT)
		return
	if not shown.applies(shooter, tick):
		printerr("Missing displayed frame ", tick)
		errors += 1
		return
	var rays := PackedVector3Array()
	var hits: Array[bool] = []
	for offset: float in OFFSETS:
		var ray := view.project_ray_normal(sample + Vector2.RIGHT * offset * scale)
		rays.append(ray)
		hits.append(shown.trace(shooter, actors, ray).headshot)
	target.simulate(cmd, DT)
	samples += 1
	var px := sample * Vector2(root.size) / root.get_visible_rect().size
	for i in OFFSETS.size():
		var old: bool = shooter.trace(rays[i]).headshot
		var cm := roundi(100 * OFFSETS[i])
		var expect := absi(cm) in [0, 7]
		if hits[i] != expect:
			errors += 1
		if OFFSETS[i] == 0.0:
			before += int(old)
			after += int(hits[i])
		csv.store_csv_line(PackedStringArray([sampled, tick, "%.3f" % px.x, "%.3f" % px.y,
			cm, int(expect), int(old), int(hits[i])]))
