class_name HitZones
extends Area3D

# Query-only shapes. The wider locomotion capsule never awards a hit.
# The head follows the facing, not the camera's ADS blend or the render mesh.
const HEAD_RADIUS := 0.134
const HEAD_HEIGHT := 0.314
const BODY_RADIUS := 0.263
const LEAN_ROLL := deg_to_rad(12.0)
const REACH := 0.34

var stance := 0.0
var head := CollisionShape3D.new()
var body := CollisionShape3D.new()


func _init() -> void:
	name = "HitZones"
	collision_layer = 0
	collision_mask = 0
	monitorable = false
	monitoring = false
	input_ray_pickable = false
	head.name = "Head"
	var skull := CapsuleShape3D.new()
	skull.radius = HEAD_RADIUS
	skull.height = HEAD_HEIGHT
	head.shape = skull
	add_child(head)
	body.name = "Body"
	var trunk := CapsuleShape3D.new()
	trunk.radius = BODY_RADIUS
	body.shape = trunk
	add_child(body)
	set_stance(0.0)


static func head_offset(low: bool) -> Vector3:
	return Vector3(0, Tuning.LOW_EYE + 0.017, -0.131) if low else Vector3(0, Tuning.EYE + 0.024, -0.105)


static func center(amount: float) -> Vector3:
	return head_offset(false).lerp(head_offset(true), amount)


static func lean_offset(amount: float, lean: float) -> Vector3:
	var reach := lerpf(REACH, 0.29, amount)
	return Vector3(lean * reach, -absf(lean) * reach * 0.23, 0.0)


func set_stance(amount: float, lean := 0.0) -> void:
	stance = amount
	var offset := lean_offset(amount, lean)
	head.position = center(amount) + offset
	head.rotation.z = -lean * LEAN_ROLL
	# Pivot the torso around the lower cap. Feet and movement stay in cover.
	var height := head.position.y - 0.102
	var axis := Vector2(offset.x * 0.66, height - 2.0 * BODY_RADIUS)
	(body.shape as CapsuleShape3D).height = height if lean == 0.0 else 2.0 * BODY_RADIUS + axis.length()
	body.rotation.z = 0.0 if lean == 0.0 else -atan2(axis.x, axis.y)
	body.position = Vector3(axis.x, height, 0.0) * 0.5


func ray(start: Vector3, end: Vector3) -> PhysicsRayQueryParameters3D:
	var query := PhysicsRayQueryParameters3D.create(start, end, Tuning.WORLD | Tuning.HIT | Tuning.HOSTAGE_HIT, [get_rid()])
	query.collide_with_areas = true
	return query


func is_head(index: int) -> bool:
	return shape_owner_get_owner(shape_find_owner(index)) == head
