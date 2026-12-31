extends RefCounted

# A local click refers to the last frame, including interpolation. Keep only
# that frame, never a history of possible poses or an enlarged target.
var tick := -1
var eye := Vector3.ZERO
var _poses: Array[Transform3D] = []
var _lives := PackedInt32Array()
var _hostage: HostageZones
var _worker_pose := Transform3D.IDENTITY


func capture(actors: Array[SaltActor], origin: Vector3, at: int, worker: HostageZones = null) -> void:
	tick = at
	eye = origin
	_hostage = worker
	if _hostage:
		_worker_pose = _hostage.get_global_transform_interpolated()
	if actors.size() != _poses.size():
		_poses.resize(actors.size())
		_lives.resize(actors.size())
	for actor in actors:
		_lives[actor.actor_id] = actor.life
		if actor.hp > 0 and actor.actor_id != 0:
			_poses[actor.actor_id] = actor.zones.get_global_transform_interpolated()


func applies(player: SaltActor, now: int) -> bool:
	return tick >= 0 and tick == now - 1 and player.life == _lives[player.actor_id] \
		and player.weapon.kind != Weapons.Kind.KNIFE


func trace(player: SaltActor, actors: Array[SaltActor], direction: Vector3) -> Dictionary:
	# Only the non-monitoring shot areas participate. The static map and the
	# movement capsules never move. Restore before the next actor simulates.
	# At this point bots still have the stance shown in the sampled frame.
	for actor in actors:
		if actor != player and actor.hp > 0 and actor.life == _lives[actor.actor_id]:
			PhysicsServer3D.area_set_transform(actor.zones.get_rid(), _poses[actor.actor_id])
	if _hostage:
		PhysicsServer3D.area_set_transform(_hostage.get_rid(), _worker_pose)
	var result := player.trace_from(eye, direction)
	if _hostage:
		PhysicsServer3D.area_set_transform(_hostage.get_rid(), _hostage.global_transform)
	for actor in actors:
		if actor != player and actor.hp > 0 and actor.life == _lives[actor.actor_id]:
			PhysicsServer3D.area_set_transform(actor.zones.get_rid(), actor.zones.global_transform)
	return result
