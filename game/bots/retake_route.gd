class_name RetakeRoute
extends RefCounted

# Whitewell's navigation mesh ends at the terrace. Each route starts on
# that mesh, followed by pairs of takeoff and landing points. The narrow
# wall and the far crate both require a second jump from the tall crate.
const A_CRATE := [Vector3(70.5, 1.68, 8), Vector3(70.5, 1.68, 9.95), Vector3(70.5, 2.12, 13)]
const B_CRATE := [Vector3(60.5, 1.68, 71), Vector3(60.5, 1.68, 69.05), Vector3(60.5, 2.12, 66)]
const ROUTES := {
	Vector2i(70, 12): A_CRATE,
	Vector2i(64, 13): [Vector3(65.2, 1.68, 8), Vector3(65.2, 1.68, 9.95), Vector3(65, 1.26, 14)],
	Vector2i(69, 17): A_CRATE + [Vector3(70.5, 2.12, 14.8), Vector3(70.5, 1.26, 17.5)],
	Vector2i(66, 9): A_CRATE + [Vector3(70.01, 2.12, 12.01), Vector3(68.7, 2.9, 9.55)],
	Vector2i(59, 64): B_CRATE,
	Vector2i(65, 63): [Vector3(66, 1.68, 71), Vector3(66, 1.68, 69.05), Vector3(66, 1.26, 65)],
	Vector2i(59, 61): B_CRATE + [Vector3(60.5, 2.12, 64.2), Vector3(60.5, 1.26, 61.5)],
	Vector2i(62, 69): B_CRATE + [Vector3(60.99, 2.12, 66.99), Vector3(62.3, 2.9, 69.45)],
}

var _points: PackedVector3Array
var _next := 0


static func for_panel(layout: MarketLayout, device: Vector3) -> PackedVector3Array:
	for piece in layout.cover:
		if absf(device.y - piece.base - piece.height) > 0.15:
			continue
		if Rect2(piece.rect).grow(Tuning.RADIUS).has_point(Vector2(device.x, device.z)):
			return PackedVector3Array(ROUTES.get(piece.rect.position, []))
	return PackedVector3Array()


func _init(points: PackedVector3Array) -> void:
	_points = points


# Issue normal movement commands only. Never move the body directly or
# mark the panel as reachable before the actor has landed and can use it.
func advance(actor: SaltActor, navigator: SaltNavigator, cmd: ActorCommand, device: Vector3) -> bool:
	if _next == 0 and (not navigator.finished or actor.position.distance_squared_to(_points[0]) > 1.44):
		return false
	var target := _points[_next] if _next < _points.size() else device
	if actor.is_on_floor():
		if absf(actor.position.y - target.y) > 0.2:
			# A collision interrupted the jump. Go back up the ramp.
			_next = 0
			navigator.intend(_points[0])
			return false
		if _next < _points.size() and actor.position.distance_squared_to(target) < 0.14 ** 2:
			cmd.jump = _next % 2 == 1
			_next += 1
			target = _points[_next] if _next < _points.size() else device
	var step := target - actor.position
	step.y = 0.0
	cmd.slot = Weapons.Slot.BLADE
	cmd.move = (step * 5.0).limit_length()
	if not step.is_zero_approx():
		cmd.yaw = rotate_toward(cmd.yaw, atan2(-step.x, -step.z), Tuning.TURN_PER_TICK)
	return true
