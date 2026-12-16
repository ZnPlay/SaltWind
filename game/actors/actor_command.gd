class_name ActorCommand
extends RefCounted

# Horizontal movement in world space. Input adapters own and reuse one command each.
var move := Vector3.ZERO
var yaw := 0.0
var pitch := 0.0
var jump := false
var crouch := false
var walk := false
var fire := false
var charge := false
var interact := false
var focus := false


func clear() -> void:
	move = Vector3.ZERO
	jump = false
	crouch = false
	walk = false
	fire = false
	charge = false
	interact = false
	focus = false


func face(direction: Vector3) -> void:
	yaw = atan2(-direction.x, -direction.z)
	pitch = asin(clampf(direction.normalized().y, -1.0, 1.0))


func forward() -> Vector3:
	return Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))
