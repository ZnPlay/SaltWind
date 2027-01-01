class_name BotPerception
extends RefCounted

static func scheduled(actor_id: int, tick: int) -> bool:
	return (tick + actor_id) % Tuning.THINK_EVERY == 0


# Watch the intended line, including recoil but never the random spread.
# No extra queries between shots or outside Hostage Rescue.
static func hostage_in_line(observer: SaltActor, cmd: ActorCommand) -> bool:
	if observer.carrying_hostage:
		return false
	var start := observer.eye()
	var blade := observer.weapon.kind == Weapons.Kind.KNIFE
	var reach := Weapons.REACH if blade else Tuning.MAP_LIMIT
	var kick := Vector2.ZERO if blade else observer.weapon.recoil
	var axis := Basis.from_euler(Vector3(cmd.pitch + kick.y, cmd.yaw + kick.x, 0))
	var query := observer.zones.ray(start, start - axis.z * reach)
	return observer.get_world_3d().direct_space_state.intersect_ray(query).get("collider") is HostageZones


# Only this sensor sees other bodies. A contact is a snapshot, never a live node.
static func observe(observer: SaltActor, actors: Array[SaltActor], now: int, detailed := false) -> Dictionary:
	var eye := observer.eye()
	var facing := Vector3.FORWARD.rotated(Vector3.UP, observer.yaw)
	var best := INF
	var contact := {}
	var selected: SaltActor
	var space := observer.get_world_3d().direct_space_state
	for other in actors:
		if other.team == observer.team or other.hp == 0:
			continue
		var point := other.global_position + Vector3.UP * lerpf(1.20, 0.80, other.zones.stance)
		if other.lean != 0.0:
			point += HitZones.lean_offset(other.zones.stance, other.lean).rotated(Vector3.UP, other.yaw) * 0.6
		var toward := point - eye
		var distance := toward.length_squared()
		if distance >= best:
			continue
		if facing.dot(Vector3(toward.x, 0, toward.z).normalized()) < Tuning.VIEW_COS:
			continue
		var query := observer.zones.ray(eye, point)
		var hit := space.intersect_ray(query)
		if hit.get("collider") != other.zones:
			# A low crate may screen the chest but leave the head exposed.
			point = other.zones.head.global_position
			query.to = point
			hit = space.intersect_ray(query)
		if hit.get("collider") != other.zones:
			continue
		best = distance
		selected = other
		contact = {"id": other.actor_id, "point": point, "tick": now}
	# Do not derive a hidden head from a visible torso. At most one extra
	# ray is sent, and only for the selected opponent of a tactical bot.
	if selected and detailed:
		var point := selected.zones.head.global_position
		var result := space.intersect_ray(observer.zones.ray(eye, point))
		if result.get("collider") == selected.zones and selected.zones.is_head(result.shape):
			contact.head = point
	return contact


# Retain only one audible event. A nearby footstep can outweigh a distant
# shot. Limit the wall test to the selected cue, never a ray per sound.
static func listen(observer: SaltActor, sounds: Array[Dictionary], now: int, level := Tuning.MEDIUM) -> Vector3:
	if sounds.is_empty():
		return Vector3.INF
	var best := INF
	var point := Vector3.INF
	var reach: float = Tuning.SOUND_RANGE[level]
	var radius := 0.0
	for i in range(sounds.size() - 1, -1, -1):
		var sound := sounds[i]
		var age: int = now - sound.tick
		if age < 0 or age > Tuning.THINK_EVERY or sound.team == observer.team:
			continue
		var limit: float = sound.radius * reach
		var distance := observer.position.distance_squared_to(sound.point)
		if limit <= 0 or distance > limit * limit:
			continue
		var cost := distance / (limit * limit) + age * 0.04
		if cost < best:
			best = cost
			point = sound.point
			radius = limit
	if not point.is_finite():
		return Vector3.INF
	var precision: float = Tuning.SOUND_GRID[level]
	var query := PhysicsRayQueryParameters3D.create(observer.eye(), point + Vector3.UP * 0.8, Tuning.WORLD)
	if not observer.get_world_3d().direct_space_state.intersect_ray(query).is_empty():
		if observer.position.distance_squared_to(point) > radius * radius * 0.64:
			return Vector3.INF
		precision *= 1.5
	return point.snapped(Vector3(precision, minf(1.0, precision), precision))
