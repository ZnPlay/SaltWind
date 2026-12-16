class_name PracticeYard
extends Node3D

# A small repeatable course for the controller, ray and clearance tests.
var geometry := MeshBatch.new()
var body := StaticBody3D.new()


func _ready() -> void:
	add_child(body)
	_solid(Vector3(0, -0.2, 0), Vector3(48, 0.4, 36), Color("efd2a1"))
	for side: int in [-1, 1]:
		_solid(Vector3(24.25 * side, 2, 0), Vector3(0.5, 4, 36), Color("e7bc8a"))
		_solid(Vector3(0, 2, 18.25 * side), Vector3(48, 4, 0.5), Color("eed6b3"))
		geometry.box(Vector3(0, 3.68, 18 * side), Vector3(48, 0.47, 0.14), Color("227a83"))
	_solid(Vector3(-6, 1.4, 0), Vector3(4, 2.8, 0.6), Color("b96c40"))
	_solid(Vector3(7, 1.65, 0), Vector3(4, 0.6, 4), Color("388188"))
	for x in range(-22, 23, 2):
		geometry.box(Vector3(x, 0.001, 12), Vector3(0.045, 0.004, 2), Color("866546"))
	geometry.attach(self, "Course")


func _solid(center: Vector3, size: Vector3, color: Color) -> void:
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	collision.shape = box
	collision.position = center
	body.add_child(collision)
	geometry.box(center, size, color)
