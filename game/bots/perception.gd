class_name BotPerception
extends RefCounted

static func scheduled(actor_id: int, tick: int) -> bool:
	return (tick + actor_id) % Tuning.THINK_EVERY == 0


# Only this sensor sees other bodies. A contact is a snapshot, never a live node.
static func observe(observer: SaltActor, actors: Array[SaltActor], now: int) -> Dictionary:
	var eye := observer.eye()
	var facing := Vector3.FORWARD.rotated(Vector3.UP, observer.yaw)
	var best := INF
	var contact := {}
	var space := observer.get_world_3d().direct_space_state
	for other in actors:
		if other.team == observer.team or other.hp == 0:
			continue
		var point := other.global_position + Vector3.UP * (0.80 if other.crouched else 1.20)
		var toward := point - eye
		var distance := toward.length_squared()
		if distance >= best:
			continue
		if facing.dot(Vector3(toward.x, 0, toward.z).normalized()) < Tuning.VIEW_COS:
			continue
		var query := PhysicsRayQueryParameters3D.create(eye, point, Tuning.WORLD | Tuning.BODY, [observer.get_rid()])
		var hit := space.intersect_ray(query)
		if hit.get("collider") is StaticBody3D and not other.crouched:
			# A low crate may screen the chest but leave the head exposed.
			point = other.eye()
			query.to = point
			hit = space.intersect_ray(query)
		if hit.get("collider") != other:
			continue
		best = distance
		contact = {"id": other.actor_id, "point": point, "tick": now}
	return contact


static func listen(observer: SaltActor, sounds: Array[Dictionary], now: int) -> Vector3:
	for i in range(sounds.size() - 1, -1, -1):
		var sound := sounds[i]
		if now - sound.tick > Tuning.THINK_EVERY or sound.team == observer.team:
			continue
		var p: Vector3 = sound.point
		if observer.position.distance_squared_to(p) <= sound.radius * sound.radius:
			return p.snapped(Vector3(2.0, 1.0, 2.0))
	return Vector3.INF
