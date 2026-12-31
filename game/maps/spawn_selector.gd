class_name SpawnSelector
extends RefCounted

const CLEARANCE := 1.16
var layout: MarketLayout
var rng := RandomNumberGenerator.new()
var space: PhysicsDirectSpaceState3D
var navigation: RID
var probe := PhysicsShapeQueryParameters3D.new()
var fallback_count := 0
var _candidates := PackedVector3Array()


func _init(market: MarketMap, random_seed: int) -> void:
	layout = market.layout
	rng.seed = random_seed
	space = market.get_world_3d().direct_space_state
	navigation = market.get_world_3d().navigation_map
	var capsule := CapsuleShape3D.new()
	capsule.radius = Tuning.RADIUS
	capsule.height = Tuning.STAND
	probe.shape = capsule
	probe.collision_mask = Tuning.WORLD
	for point in layout.candidates:
		if _clear_ground(point):
			_candidates.append(point)


func _clear_ground(point: Vector3) -> bool:
	if not layout.fits(point):
		return false
	probe.transform = Transform3D(Basis.IDENTITY, point + Vector3.UP * (Tuning.STAND * 0.5 + 0.012))
	if not space.intersect_shape(probe, 1).is_empty():
		return false
	var probe_floor := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 0.2, point - Vector3.UP * 0.2, Tuning.WORLD)
	if space.intersect_ray(probe_floor).is_empty():
		return false
	var nearest := NavigationServer3D.map_get_closest_point(navigation, point)
	return nearest.distance_squared_to(point) < 0.01


func vacant(point: Vector3, actors: Array[SaltActor], reserved: PackedVector3Array, skip_id := -1) -> bool:
	for other in actors:
		if other.hp <= 0 or other.actor_id == skip_id:
			continue
		var gap := point - other.position
		if absf(gap.y) < Tuning.STAND and gap.x * gap.x + gap.z * gap.z < CLEARANCE * CLEARANCE:
			return false
	for previous in reserved:
		if previous.distance_squared_to(point) < CLEARANCE * CLEARANCE:
			return false
	return true


func choose(side: int, actors: Array[SaltActor], reserved: PackedVector3Array) -> Vector3:
	var choice := _rank(_candidates, side, actors, reserved)
	if choice.is_finite():
		return choice
	fallback_count += 1
	print("SPAWN_EXPAND team=", side, " candidates=", _candidates.size(), " reserved=", reserved.size())
	# Search in rings only when every valid anchor is occupied.
	for distance in [1.5, 2.25, 3.0]:
		var extra := PackedVector3Array()
		for point in layout.candidates:
			for d in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
				var p: Vector3 = point + d * distance
				if vacant(p, actors, reserved) and _clear_ground(p):
					extra.append(p)
		choice = _rank(extra, side, actors, reserved)
		if choice.is_finite():
			return choice
	return Vector3.INF


func _rank(points: PackedVector3Array, side: int, actors: Array[SaltActor],
		reserved: PackedVector3Array) -> Vector3:
	var best := Vector3.INF
	var best_hidden := false
	var best_distance := -1.0
	var ties := 0
	for point in points:
		if not vacant(point, actors, reserved):
			continue
		var hidden := true
		var nearest := INF
		for other in actors:
			if other.hp <= 0 or other.team == side:
				continue
			var gap := point - other.position
			nearest = minf(nearest, gap.x * gap.x + gap.z * gap.z)
			if hidden:
				var eye := point + Vector3.UP * Tuning.EYE
				var ray := PhysicsRayQueryParameters3D.create(other.eye(), eye, Tuning.WORLD)
				hidden = not space.intersect_ray(ray).is_empty()
		if best_hidden and not hidden:
			continue
		if (hidden and not best_hidden) or nearest > best_distance:
			best = point
			best_distance = nearest
			best_hidden = hidden
			ties = 1
		elif nearest == best_distance:
			ties += 1
			if rng.randi_range(1, ties) == 1:
				best = point
	return best


func facing_at(point: Vector3) -> float:
	# Face the central exit. Adjust points near north/south corners towards the room.
	var direction := layout.center("M") - point
	return atan2(-direction.x, -direction.z)
