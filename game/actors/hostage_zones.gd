class_name HostageZones
extends Area3D

# The offline mesh baker and both collision poses use the same landmarks.
# Coordinates are relative to the floor or the carrier's feet.
class Pose:
	var hip: Vector3
	var lean: Basis
	var head: Vector3
	var carried: bool

	func _init(on_back: bool) -> void:
		carried = on_back
		hip = Vector3(0, 0.86, 0.327) if carried else Vector3(0, 0.32, 0.142)
		lean = Basis(Vector3.RIGHT, -0.28 if carried else -0.16)
		head = hip + lean * Vector3(-0.105 if carried else 0.0, 0.746, -0.035)

	func shoulder(s: float) -> Vector3:
		return hip + lean * Vector3(0.17 * s, 0.492, 0)

	func elbow(s: float) -> Vector3:
		return hip + (Vector3(0.266 * s, 0.55, -0.396) if carried else Vector3(0.225 * s, 0.21, -0.13))

	func wrist(s: float) -> Vector3:
		return hip + (Vector3(0.123 * s, 0.423, -0.57) if carried else Vector3(0.043 * s, 0.14, -0.329))

	func knee(s: float) -> Vector3:
		return Vector3(0.289 * s, 0.758, 0.016) if carried else Vector3(0.154 * s, 0.103, -0.194)

	func ankle(s: float) -> Vector3:
		return Vector3(0.256 * s, 0.562, 0.334) if carried else Vector3(0.135 * s, 0.098, 0.198)


var _carried := false
var _head: CollisionShape3D


func _init() -> void:
	name = "HostageZones"
	collision_mask = 0
	collision_layer = 0
	monitoring = false
	monitorable = false
	input_ray_pickable = false
	_fit(false)


# Capsules only change on pickup and release. Movement never builds shapes.
func _fit(on_back: bool) -> void:
	_carried = on_back
	var pose := Pose.new(on_back)
	var up := pose.lean.y
	_head = _capsule("Head", pose.head - up * 0.02, pose.head + up * 0.05, 0.101)
	_capsule("Neck", pose.hip + up * 0.53, pose.head - up * 0.06, 0.074)
	for s: float in [-1, 1]:
		var side := "Left" if s < 0 else "Right"
		var base := pose.hip + Vector3.RIGHT * (0.061 * s)
		_capsule(side + "Torso", base, base + up * 0.476, 0.13)
		_capsule(side + "Arm", pose.shoulder(s), pose.elbow(s), 0.071)
		_capsule(side + "Forearm", pose.elbow(s), pose.wrist(s) + Vector3(-0.024 * s, -0.05, -0.03), 0.054)
		_capsule(side + "Thigh", pose.hip + Vector3.RIGHT * (0.098 * s), pose.knee(s), 0.098)
		_capsule(side + "Calf", pose.knee(s), pose.ankle(s), 0.079)
		var foot := pose.ankle(s) + Vector3(0, -0.026, -0.056 if on_back else 0.07)
		_capsule(side + "Boot", foot - Vector3.BACK * 0.065, foot + Vector3.BACK * 0.065, 0.072)


func _capsule(label: String, a: Vector3, b: Vector3, radius: float) -> CollisionShape3D:
	var part := get_node_or_null(label) as CollisionShape3D
	if not part:
		part = CollisionShape3D.new()
		part.name = label
		part.shape = CapsuleShape3D.new()
		add_child(part)
	var shape := part.shape as CapsuleShape3D
	shape.radius = radius
	shape.height = a.distance_to(b) + 2.0 * radius
	part.transform = Transform3D(Basis(Quaternion(Vector3.UP, a.direction_to(b))), (a + b) * 0.5)
	return part


func is_head(index: int) -> bool:
	return shape_owner_get_owner(shape_find_owner(index)) == _head


static func seated_pose(rules: HostageRules) -> Transform3D:
	return Transform3D(Basis.looking_at(rules.shelter.along), rules.captive)


static func carried_pose(actor: SaltActor) -> Transform3D:
	# Use the same stance and stride clock on screen and in headless matches.
	var low := actor.zones.stance
	var weight := minf(1.0, Vector2(actor.velocity.x, actor.velocity.z).length() / 2.0)
	var beat := (actor.step_cycle - 0.5) * PI
	var offset := Vector3(-0.021 * cos(beat) * weight,
		-OperatorGait.LOWER * low + (0.018 * cos(beat * 2.0) - 0.042) * weight * (1.0 - 0.76 * low),
		0.145 * low - 0.016 * weight)
	var facing := Basis(Vector3.UP, actor.yaw)
	return Transform3D(facing, actor.position + facing * offset)


func place(rules: HostageRules) -> void:
	if _carried:
		_fit(false)
	transform = seated_pose(rules)
	collision_layer = Tuning.HOSTAGE_HIT
	force_update_transform()
	reset_physics_interpolation()


func follow(actor: SaltActor) -> void:
	var pickup := not _carried
	if pickup:
		_fit(true)
	transform = carried_pose(actor)
	force_update_transform()
	if pickup:
		reset_physics_interpolation()
