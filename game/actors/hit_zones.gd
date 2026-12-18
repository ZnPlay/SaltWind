class_name HitZones
extends Area3D

# Query-only shapes. The wider locomotion capsule never awards a hit.
# The head follows the facing, not the camera's ADS blend or the render mesh.
const HEAD_RADIUS := 0.134
const HEAD_HEIGHT := 0.314
const BODY_RADIUS := 0.263
const LEAN := 0.105
const LOW_LEAN := 0.131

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
	set_low(false)


static func head_offset(low: bool) -> Vector3:
	return Vector3(0, Tuning.LOW_EYE + 0.017, -LOW_LEAN) if low else Vector3(0, Tuning.EYE + 0.024, -LEAN)


func set_low(low: bool) -> void:
	head.position = head_offset(low)
	var height := head.position.y - 0.102
	(body.shape as CapsuleShape3D).height = height
	body.position.y = height * 0.5


func ray(start: Vector3, end: Vector3) -> PhysicsRayQueryParameters3D:
	var query := PhysicsRayQueryParameters3D.create(start, end, Tuning.WORLD | Tuning.HIT, [get_rid()])
	query.collide_with_areas = true
	return query


func is_head(index: int) -> bool:
	return shape_owner_get_owner(shape_find_owner(index)) == head
