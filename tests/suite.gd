extends RefCounted

var tree: SceneTree
var seed_value: int
var checks := 0
var failures: Array[String] = []
var last_event := "start"


func check(condition: bool, event: String) -> void:
	checks += 1
	last_event = event
	if not condition:
		failures.append(event)
		printerr("FAIL ", event)
	else:
		print("PASS ", event)


func frames(count: int) -> void:
	for i in count:
		await tree.physics_frame
