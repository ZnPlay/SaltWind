extends "res://tests/suite.gd"

const MAP := preload("res://game/maps/whitewell.tscn")
var market: MarketMap
var layout: MarketLayout


func run() -> bool:
	market = MAP.instantiate()
	tree.root.add_child(market)
	layout = market.layout
	if not market.valid:
		var reason := layout.error if not layout.error.is_empty() else "Scene hash mismatch, rebuild the map"
		check(false, reason)
		market.queue_free()
		await tree.process_frame
		return false
	check(layout.ground.count(1) == 4576 and layout.safe.count(1) == 3444, "Grid baseline and scene hash")
	check(layout.rooms.size() == 11 and layout.source.paths.size() == 18, "11 rooms and 18 paths")
	check(layout.candidates.size() == 40 and market.get_node("Starts").get_child_count() == 10, "10 starts / 40 candidates")
	check(not market.get_node("Zones").visible and market.get_node("Zones").get_child_count() == 2, "Two hidden zones")
	check(layout.in_zone(layout.center("B") + Vector3(4, 2, 0), "B")
		and not layout.in_zone(layout.center("B") + Vector3(4.01, 0, 0), "B"), "Foot projection includes boundary")
	check(not layout.fits(layout.center("M")), "Well solid")
	_bad_maps()
	for i in 120:
		await tree.physics_frame
		if market.navigation_ready():
			break
	check(market.navigation_ready(), "Region synced")
	if not market.navigation_ready():
		market.queue_free()
		return false
	_geometry()
	await _replanning()
	var longest := 0
	for side in 2:
		for i in 5:
			for zone: String in layout.source.zones:
				var label := "%s%d to %s" % [Tuning.TEAM_CODES[side], i, zone]
				last_event = label
				var duration: int = await _route(layout.starts[side][i], layout.center(zone), side)
				longest = maxi(duration, longest)
				check(duration > 0 and duration <= 35 * Tuning.HZ, "%s %.3fs" % [label, duration / 60.0])
	print("NAVIGATION runs=20 slowest=%.3fs" % (longest / 60.0))
	market.queue_free()
	await tree.process_frame
	return true


func _geometry() -> void:
	var space := market.get_world_3d().direct_space_state
	var shape := CapsuleShape3D.new()
	shape.height = Tuning.STAND
	shape.radius = Tuning.RADIUS
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = Tuning.WORLD
	var clear := 0
	for at in layout.candidates:
		query.transform = Transform3D(Basis.IDENTITY, at + Vector3.UP * (0.5 * Tuning.STAND + 0.02))
		if space.intersect_shape(query, 1).is_empty():
			clear += 1
	check(clear == 40, "Physical clearance %d/40" % clear)
	var blocked := 0
	for ct in layout.starts[0]:
		for t in layout.starts[1]:
			var eye := Vector3.UP * Tuning.EYE
			var ray := PhysicsRayQueryParameters3D.create(ct + eye, t + eye, Tuning.WORLD)
			if not space.intersect_ray(ray).is_empty():
				blocked += 1
	check(blocked == 25, "Actual 1.6 m eye rays blocked %d/25" % blocked)
	var well := layout.center("M")
	var probe := PhysicsRayQueryParameters3D.create(well + Vector3.UP * 6, well, Tuning.WORLD)
	var hit := space.intersect_ray(probe)
	check(not hit.is_empty() and absf(hit.position.y - 2.5) < 0.001, "2.5 m well collision")
	var hits := 0
	for z in layout.size.y:
		for x in layout.size.x:
			var point := Vector3(x + 0.5, 0, z + 0.5)
			var floor_ray := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 0.2, point - Vector3.UP * 0.2, Tuning.WORLD)
			var floor_hit := space.intersect_ray(floor_ray)
			if not floor_hit.is_empty() and absf(floor_hit.position.y) < 0.0001 and layout.walkable(x, z):
				hits += 1
	check(hits == 4576, "3D floor coverage %d/4576" % hits)


func _bad_maps() -> void:
	var check_layout := MarketLayout.new()
	var broken := layout.source.duplicate(true)
	broken.id = 1
	check(not check_layout.parse(broken) and not check_layout.error.is_empty(), "Reject non-string map ID with a diagnostic")
	broken = layout.source.duplicate(true)
	broken.paths[0][0] = "Missing"
	check(not check_layout.parse(broken), "Reject unknown room")
	broken = layout.source.duplicate(true)
	broken.paths[0][1][0] += 1
	check(not check_layout.parse(broken), "Reject diagonal segment")
	broken = layout.source.duplicate(true)
	broken.rooms.A[1] = 0
	check(not check_layout.parse(broken), "Reject out-of-range room")
	broken = layout.source.duplicate(true)
	broken.team_spawn_offsets[1] = [0, 0]
	check(not check_layout.parse(broken), "Reject duplicate spawn")
	broken = layout.source.duplicate(true)
	broken.team_spawn_offsets[1] = [88, -80]
	check(not check_layout.parse(broken), "Reject out-of-range spawn")


func _route(from: Vector3, to: Vector3, side: int) -> int:
	var actor := SaltActor.new()
	actor.configure(0, side, "Route", false)
	market.add_child(actor)
	actor.spawn(from, 0)
	var nav := SaltNavigator.new(actor)
	await frames(2)
	nav.intend(to)
	var cmd := ActorCommand.new()
	var duration := -1
	for i in 35 * Tuning.HZ:
		await tree.physics_frame
		cmd.move = nav.next_direction()
		actor.simulate(cmd, 1.0 / Tuning.HZ)
		if not layout.fits(actor.position, 0.385) or absf(actor.position.y) > 0.05:
			printerr("Invalid route position ", actor.position, " at ", i)
			break
		if actor.position.distance_to(to) < 0.57:
			duration = i + 1
			break
		if nav.finished:
			break
	if duration < 0:
		printerr("Stopped at ", actor.position, " target ", to, " replans ", nav.repaths)
	actor.queue_free()
	await tree.process_frame
	return duration


func _replanning() -> void:
	var actor := SaltActor.new()
	actor.configure(0, 0, "Replan", false)
	market.add_child(actor)
	actor.spawn(layout.center("W"), 0)
	var bot := BotController.new(actor, layout.goals, seed_value)
	var nav := bot.navigator
	await frames(2)
	nav.intend(layout.center("A"))
	nav.intend(layout.center("A"))
	check(nav.requests == 1, "R09 stable destination keeps current path")
	nav.intend(layout.center("B"))
	check(nav.requests == 2 and nav.agent.target_position == layout.center("B"), "R09 new destination replaces path")
	# Intentionally withhold movement while advancing the real navigation agent.
	for i in Tuning.REPATH_TICKS - 1:
		await tree.physics_frame
		nav.next_direction()
	check(nav.requests == 2 and not nav.finished, "R09 no retries before two seconds")
	await tree.physics_frame
	nav.next_direction()
	check(nav.requests == 3 and nav.repaths == 1, "R09 one retry after two seconds")
	for i in Tuning.REPATH_TICKS:
		await tree.physics_frame
		nav.next_direction()
	check(nav.failed and nav.finished, "R09 second stall invalidates route")
	bot.sample(4 * Tuning.HZ)
	check(bot.lost_paths == 1 and not nav.finished and nav.goal != layout.center("B")
		and layout.fits(nav.goal), "R09 log failure and select reachable destination")
	actor.queue_free()
	await tree.process_frame
