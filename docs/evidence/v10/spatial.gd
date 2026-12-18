extends SceneTree

# Exercise the actual local and spatial voice pools using a fixed camera and sample timing.
var listener := SaltActor.new()
var other := SaltActor.new()
var feedback := MatchFeedback.new()
var camera := Camera3D.new()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	listener.configure(0, 0, "Listener", false)
	other.configure(5, 1, "Opponent", false)
	root.add_child(listener)
	root.add_child(other)
	root.add_child(camera)
	root.add_child(feedback)
	listener.spawn(Vector3.ZERO, 0.0)
	camera.position = listener.eye()
	camera.current = true
	for i in 410:
		await physics_frame
		if i not in [30, 90, 150, 210, 270, 330, 390]:
			continue
		var emitter := listener if i == 150 else other
		var point := Vector3(-4.0 if i in [30, 210] else 4.0, 0.0, -2.0)
		if i == 330:
			point = Vector3(-30.0, 0.0, -2.0)
		other.spawn(point, 0.0)
		emitter.stepped = i in [210, 270]
		var mark := feedback._world_index
		if i != 390:
			feedback.movement(emitter, listener, not emitter.stepped, 0)
		var spatial := feedback._world_index != mark
		print("FRAME ", Engine.get_frames_drawn(), " test=", i, " spatial=", spatial, " step=", emitter.stepped)
		if spatial != (i in [30, 90, 210, 270]):
			quit(1)
			return
	for i in 40:
		await physics_frame
	# As in the normal game teardown, remove feedback and let active voices drain.
	for child in [feedback, camera, other, listener]:
		child.queue_free()
	for i in 8:
		await process_frame
	quit(0)
