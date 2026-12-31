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
	check(layout.ground.count(1) == 10148 and layout.safe.count(1) == 6123 and layout.upper.count(1) == 524, "Grid baseline and scene hash")
	check(layout.rooms.size() == 21 and layout.source.paths.size() == 38, "21 rooms and 38 paths")
	check(layout.candidates.size() == 40 and market.get_node("Starts").get_child_count() == 10, "10 starts / 40 candidates")
	check(not market.get_node("Zones").visible and market.get_node("Zones").get_child_count() == 2, "Two hidden zones")
	check(layout.in_zone(layout.center("B") + Vector3(Tuning.PLANT_RADIUS, 2, 0), "B")
		and not layout.in_zone(layout.center("B") + Vector3(Tuning.PLANT_RADIUS + 0.01, 0, 0), "B"), "Foot projection includes boundary")
	check(Tuning.PLANT_RADIUS > 4.0 and layout.zone_index(Vector3(68, 1.68, 8)) == 0
		and layout.zone_index(Vector3(63, 1.68, 71)) == 1, "Expanded sites include both terraces")
	check(not layout.can_reach_device(Vector3(69.55, 0, 12.6), Vector3(70.6, 0, 11.55))
		and layout.can_reach_device(Vector3(69.55, 0, 12.6), Vector3(69.55, 0, 11.55)),
		"Retake requires access around the corner of the site crate")
	check(not layout.fits(layout.center("M")), "Well solid")
	check(not layout.fits(Vector3(16.8, 0, 35.1)) and layout.fits(Vector3(21.5, 0, 37.2)),
		"A street-side capsule can overlap a doorway but not a shop wall")
	_bad_maps()
	_site_draws()
	for i in 120:
		await tree.physics_frame
		if market.navigation_ready():
			break
	check(market.navigation_ready(), "Region synced")
	if not market.navigation_ready():
		market.queue_free()
		return false
	_geometry()
	await _buildings()
	await _terrain()
	await _retake_gaps()
	await _retake_cover()
	await _flanks()
	await _replanning()
	var longest := 0
	for side in 2:
		for i in 5:
			for pool: Array in layout.source.site_pools:
				for zone: String in pool:
					var label := "%s%d to %s" % [Tuning.TEAM_CODES[side], i, zone]
					last_event = label
					var duration: int = await _route(layout.starts[side][i], layout.center(zone), side)
					longest = maxi(duration, longest)
					check(duration > 0 and duration <= Tuning.ACTIVE_TICKS - Tuning.DISARM, "%s %.3fs" % [label, duration / 60.0])
	print("NAVIGATION runs=60 slowest=%.3fs" % (longest / 60.0))
	market.queue_free()
	await tree.process_frame
	return true


func _site_draws() -> void:
	var original := layout.active_sites.duplicate()
	var repeated := true
	var accessible := true
	var unique := true
	var openings := {}
	var schedules := {}
	for match_seed in 100:
		var seen := {}
		var last: Array[String] = []
		for round_id in range(1, 10):
			layout.select_sites(match_seed, round_id)
			var current := layout.active_sites.duplicate()
			var pair := "/".join(current)
			if round_id == 1:
				openings[pair] = true
			if not last.is_empty():
				unique = unique and current[0] != last[0] and current[1] != last[1]
			last = current
			seen[pair] = true
			for i in 2:
				for id: String in layout.source.site_pools[i]:
					var index := layout.zone_index(layout.center(id))
					accessible = accessible and index == (i if id == current[i] else -1)
			layout.select_sites(match_seed, round_id)
			repeated = repeated and current == layout.active_sites
		unique = unique and seen.size() == 9
		schedules[",".join(seen.keys())] = true
	check(unique and openings.size() == 9, "Both locations rotate, all nine distinct pairs are possible")
	check(schedules.size() > 60, "A new seed changes the order beyond a fixed three-site rotation")
	check(repeated, "Replays select the same sites from the match seed and round")
	check(accessible, "Inactive courtyards cannot accept an installation")
	layout.active_sites = original


func _retake_gaps() -> void:
	var actor := SaltActor.new()
	actor.configure(0, Tuning.CT, "Retake", false)
	market.add_child(actor)
	var bot := BotController.new(actor, layout.goals, seed_value)
	var squad: Array[BotController] = [bot]
	var director := ObjectiveDirector.new(layout, squad, seed_value)
	for device: Vector3 in [Vector3(71, 0, 16), Vector3(71, 0, 10.45), Vector3(60, 0, 68.55),
			Vector3(63.25, 0.002, 10.5), Vector3(72.75, 0.002, 10.5)]:
		var edge := director._disarm_approach(device)
		actor.spawn(edge + Vector3.UP * 0.002, 0)
		bot.reset()
		bot.assign_device(layout, device, edge)
		bot.navigator.stop()
		var reached := false
		for tick in Tuning.HZ:
			await tree.physics_frame
			var command := bot.sample(tick)
			actor.simulate(command, 1.0 / Tuning.HZ, true)
			if command.interact:
				reached = actor.is_on_floor() and layout.can_reach_device(actor.position, device)
				break
		check(reached, "Walk beyond the navigation inset to reach %s" % device)
	actor.queue_free()
	await tree.process_frame


func _retake_cover() -> void:
	var actor := SaltActor.new()
	actor.configure(0, Tuning.CT, "Climb", false)
	market.add_child(actor)
	var bot := BotController.new(actor, layout.goals, seed_value)
	var squad: Array[BotController] = [bot]
	var director := ObjectiveDirector.new(layout, squad, seed_value)
	for piece in layout.cover:
		var device := piece.center() + Vector3.UP * 0.002
		var site := layout.zone_index(device)
		if site < 0:
			continue
		actor.weapon.primary = Weapons.Kind.SNIPER if site == 0 else Weapons.Kind.RIFLE
		actor.spawn(layout.starts[Tuning.CT][0], PI * 0.5)
		bot.reset()
		director.start(0)
		director.update(site, 0, device)
		var held := 0
		var jumped := false
		for tick in Tuning.ACTIVE_TICKS:
			await tree.physics_frame
			var command := bot.sample(tick)
			jumped = jumped or command.jump
			actor.simulate(command, 1.0 / Tuning.HZ, true)
			director.update(site, tick, device)
			if command.interact and actor.is_on_floor() and layout.can_reach_device(actor.position, device):
				held += 1
				if held == Tuning.DISARM:
					break
			else:
				held = 0
		check(jumped and held == Tuning.DISARM and director.expired_tasks == 0,
			"Jump onto cover and hold at %s before the deadline" % device)
	actor.queue_free()
	await tree.process_frame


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
	# Both ends of A's terrace have a vertical lip beside a sloping surface.
	# The device is within reach from either side, but only one path is clear.
	for x: float in [63.25, 72.75]:
		var device := Vector3(x, 0.002, 10.5)
		var ramp := Vector3(x, layout.elevation(x, 9.25) + 0.034, 9.25)
		for feet: Vector3 in [ramp, Vector3(x, 0.002, 11.5)]:
			var reach := PhysicsRayQueryParameters3D.create(
				feet + Vector3.UP * 0.85, device + Vector3.UP * 0.09, Tuning.WORLD)
			var open := space.intersect_ray(reach).is_empty()
			check(feet.distance_to(device) < Tuning.DISARM_RADIUS and open == (feet != ramp)
				and layout.can_reach_device(feet, device) == open, "Device reach agrees with terrain from %s" % feet)
	var well := layout.center("M")
	var probe := PhysicsRayQueryParameters3D.create(well + Vector3.UP * 6, well, Tuning.WORLD)
	var hit := space.intersect_ray(probe)
	check(not hit.is_empty() and absf(hit.position.y - 2.5) < 0.001, "2.5 m well collision")
	var hits := 0
	for z in range(MarketLayout.NORTH, MarketLayout.NORTH + layout.size.y):
		for x in layout.size.x:
			var point := Vector3(x + 0.5, 0, z + 0.5)
			if layout.building_at(point):
				continue
			var expected := layout.elevation(point.x, point.z)
			for c in layout.cover:
				if c.rect.has_point(Vector2i(x, z)):
					expected = c.base + c.height
			var floor_ray := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 4, point - Vector3.UP * 0.2, Tuning.WORLD)
			var floor_hit := space.intersect_ray(floor_ray)
			if not floor_hit.is_empty() and absf(floor_hit.position.y - expected) < 0.005 and layout.walkable(x, z):
				hits += 1
	check(hits == 7755, "Outdoor floor coverage %d/7755" % hits)


func _buildings() -> void:
	var space := market.get_world_3d().direct_space_state
	var closed := layout.closed.size() + layout.landmarks.size()
	check(layout.buildings.size() == 24 and closed == 20 and layout.buildings.size() >= closed,
		"At least half the district opens, counting the tower, each kiln and vat as closed")
	check(not market.has_node("BakeFixtures") and market.get_node("Lightmap").light_data == null,
		"The common scene has neither bake-only lamps nor a direct lightmap dependency")
	var door_count := 0
	var window_count := 0
	var upper_count := 0
	var floors := 0
	for house in layout.buildings:
		var up := Vector3.UP
		var lower := house.room(false)
		var upper := house.room(true)
		var rooms := [lower]
		if house.upstairs:
			rooms.append(upper)
			upper_count += 1
			check(not layout.fits(house.at(7, 2)) and not layout.fits(house.at(11.07, 2, MarketBuilding.RISE))
				and layout.fits(house.at(11.07, 2)), "Closed wedge and upper guard wall in " + house.title)
		var clear := 0
		var total := 0
		for second in [false, true]:
			for x in house.width:
				for z in house.depth:
					var p := Vector2(x + 0.5, z + 0.5)
					if not house.navigable(p, second):
						continue
					total += 1
					var target := house.at(p.x, p.y, MarketBuilding.RISE if second else 0.0)
					target.y = house.floor_height(target)
					var ray := PhysicsRayQueryParameters3D.create(target + up, target - up * 0.2, Tuning.WORLD)
					var floor_hit := space.intersect_ray(ray)
					if not floor_hit.is_empty() and absf(floor_hit.position.y - target.y) < 0.005 and layout.fits(target):
						clear += 1
		floors += clear
		check(clear == total and total >= (92 if house.upstairs else 8),
			"Indoor floors and stair profiles at %s %d/%d" % [house.title, clear, total])
		for room: Vector3 in rooms:
			var floor_ray := PhysicsRayQueryParameters3D.create(room + up, room - up * 0.2, Tuning.WORLD)
			var ceiling := PhysicsRayQueryParameters3D.create(room + up, room + up * 3.5, Tuning.WORLD)
			var hit := space.intersect_ray(floor_ray)
			var roof := space.intersect_ray(ceiling)
			check(not hit.is_empty() and absf(hit.position.y - room.y) < 0.004
				and not roof.is_empty() and absf(roof.position.y - room.y - 3) < 0.01,
				"Floor and ceiling at " + layout.location(room))
		for window in house.windows:
			window_count += 1
			check(_passage(window, [1.0, 1.6, 2.8]) == [false, true, false],
				"Firing window, sill and header at %s %s" % [house.title, window.wall])
		for door in house.doors:
			door_count += 1
			var entry := door.street()
			check(_passage(door, [1.6, 2.85]) == [true, false], "Open doorway at %s %s" % [house.title, door.wall])
			check(await _route(entry, lower, Tuning.T) > 0, "Enter %s %s" % [house.title, door.wall])
			check(await _route(upper, entry, Tuning.CT) > 0, "Exit %s %s" % [house.title, door.wall])
		if house.upstairs:
			check(await _route(lower, upper, Tuning.CT) > 0, "Climb between aligned rooms in " + house.title)
		check(await _route(layout.center("CT"), upper, Tuning.CT) > 0, "Reach from CT in " + house.title)
		check(await _route(upper, layout.center("CT"), Tuning.CT) > 0, "Return to CT in " + house.title)
		check(await _route(house.doors[0].street(), house.doors[1].street(), Tuning.T, house) > 0,
			"Covered route crosses " + house.title)
	print("INTERIORS floors=", floors, " stairs=", upper_count, " doors=", door_count, " windows=", window_count)
	check(upper_count == 9 and door_count == 49 and window_count == 45, "Whitewell entrance and window inventory")


func _passage(cut: MarketBuilding.Opening, heights: Array) -> Array:
	var passage := []
	for height: float in heights:
		var origin := cut.street() + Vector3.UP * height
		var ray := PhysicsRayQueryParameters3D.create(origin, origin - cut.normal * 2.06, Tuning.WORLD)
		passage.append(market.get_world_3d().direct_space_state.intersect_ray(ray).is_empty())
	return passage


func _bad_maps() -> void:
	var check_layout := MarketLayout.new()
	check(check_layout.parse(layout.source) and check_layout.parse(layout.source),
		"Reloading an unchanged layout does not retain old room footprints")
	var broken := layout.source.duplicate(true)
	broken.buildings["香料商行"].corners = [10, 35, 25, 45]
	check(not check_layout.parse(broken), "Reject building over a spawn or street")
	broken = layout.source.duplicate(true)
	broken.buildings["藍帆公寓"].doors[0] = ["W", 2]
	check(not check_layout.parse(broken), "Reject overlapping windows and doors")
	broken = layout.source.duplicate(true)
	broken.buildings["藍帆公寓"].corners = [25, 1, 41, 7]
	check(not check_layout.parse(broken), "Reject a home too small for its plan")
	broken = layout.source.duplicate(true)
	broken.closed["西站"] = [5, 4, 12, 9]
	check(not check_layout.parse(broken), "Reject closed frontage over accessible rooms")
	broken = layout.source.duplicate(true)
	broken.cover[0] = [6, 5, 2, 1, 1.3]
	check(not check_layout.parse(broken), "Reject outdoor cover overlapping a hostage room")
	broken = layout.source.duplicate(true)
	broken.id = 1
	check(not check_layout.parse(broken) and not check_layout.error.is_empty(), "Reject non-string map ID with a diagnostic")
	broken = layout.source.duplicate(true)
	broken.paths[0][0] = "Missing"
	check(not check_layout.parse(broken), "Reject unknown room")
	broken = layout.source.duplicate(true)
	broken.paths[0][1][0] += 1
	check(not check_layout.parse(broken), "Reject diagonal segment")
	broken = layout.source.duplicate(true)
	broken.rooms.A[1] = MarketLayout.NORTH
	check(not check_layout.parse(broken), "Reject out-of-range room")
	broken = layout.source.duplicate(true)
	broken.team_spawn_offsets[1] = [0, 0]
	check(not check_layout.parse(broken), "Reject duplicate spawn")
	broken = layout.source.duplicate(true)
	broken.team_spawn_offsets[1] = [88, -80]
	check(not check_layout.parse(broken), "Reject out-of-range spawn")
	broken = layout.source.duplicate(true)
	broken.cover[0] = broken.cover[1].duplicate()
	check(not check_layout.parse(broken), "Reject overlapping cover")
	broken = layout.source.duplicate(true)
	broken.cover[2] = [61, 7, 2, 2, 1.2]
	check(not check_layout.parse(broken), "Reject cover straddling a ramp")
	broken = layout.source.duplicate(true)
	broken.terraces[0][5] = 2
	check(not check_layout.parse(broken), "Reject unwalkable grades")
	broken = layout.source.duplicate(true)
	broken.site_pools[0][2] = "A2"
	check(not check_layout.parse(broken), "Reject duplicate candidate sites")
	broken = layout.source.duplicate(true)
	broken.arcades.N[0] = -1
	check(not check_layout.parse(broken), "Reject invalid window location")
	broken = layout.source.duplicate(true)
	broken.terraces[0][4] = NAN
	check(not check_layout.parse(broken), "Reject nonfinite rise")


func _flanks() -> void:
	var space := market.get_world_3d().direct_space_state
	# Use collision rays at human eye height, below the sill and above
	# the opening. A painted window over a solid wall would fail.
	for id: String in ["N", "S"]:
		var counter := layout.cover[int(layout.source.arcades[id][0])]
		var passage := []
		for height in [Tuning.LOW_EYE, Tuning.EYE, 2.48]:
			var origin := counter.center()
			origin.y = height
			var span := Vector3.RIGHT * 1.62
			var cross := PhysicsRayQueryParameters3D.create(origin - span, origin + span, Tuning.WORLD)
			passage.append(space.intersect_ray(cross).is_empty())
		check(passage == [false, true, false], "Real service window and overhead cover " + id)
	for wing: String in ["L", "D", "N", "S"]:
		var side := Tuning.T if wing in ["L", "D"] else Tuning.CT
		var approach := layout.center("W" if side == Tuning.T else "E")
		var site := layout.center("A" if wing in ["L", "N"] else "B")
		var mid := layout.center(wing)
		check(await _route(approach, mid, side) > 0, "Reach flank " + wing)
		check(await _route(mid, site, side) > 0, "Exit flank toward site " + wing)
		check(layout.location(mid) == MarketLayout.LABELS[wing], "Radar label " + wing)


func _terrain() -> void:
	var space := market.get_world_3d().direct_space_state
	for c in layout.cover:
		var axis := Vector3.BACK if c.rect.size.x > c.rect.size.y else Vector3.RIGHT
		var flags := []
		for eye: float in [Tuning.LOW_EYE, Tuning.EYE]:
			var p := c.center() + Vector3.UP * (eye - c.height)
			var ray := PhysicsRayQueryParameters3D.create(p - axis * 1.9, p + axis * 1.9, Tuning.WORLD)
			flags.append(not space.intersect_ray(ray).is_empty())
		check(flags == [true, c.height > Tuning.EYE], "Cover blocks low and tall rays as modelled at %s" % c.center())
	for i in 2:
		await _screened_site(i)
	for i in layout.terraces.size():
		var deck := layout.terraces[i]
		var top := deck.center()
		for team in 2:
			var travel := await _route(layout.starts[team][0], top, team)
			check(travel > 0, "%s can climb to %s" % [Tuning.TEAM_CODES[team], top])
			var base := Vector3(deck.rect.position.x - 1 if team == 0 else deck.rect.end.x + 1, 0, top.z)
			travel = await _route(top, base, team)
			check(travel > 0, "Bot can descend to %s" % base)
		var actor := SaltActor.new()
		actor.configure(0, Tuning.T, "Slope", false)
		market.add_child(actor)
		var start := Vector3(deck.rect.position.x - 1, 0, top.z)
		actor.spawn(start, 0)
		var cmd := ActorCommand.new()
		cmd.move = Vector3.RIGHT
		var peak := 0.0
		var grounded := true
		var stood := false
		for step in 400:
			await tree.physics_frame
			var dx := actor.position.x - deck.rect.position.x
			cmd.crouch = dx > 0.5 and dx < 2
			actor.simulate(cmd, 1.0 / Tuning.HZ)
			if dx > 2.5 and dx < 3.5:
				stood = not actor.crouched
			if dx > 0 and not actor.is_on_floor():
				grounded = false
			peak = maxf(peak, actor.position.y)
			if actor.position.x > deck.rect.end.x + 0.7:
				break
		check(grounded and stood and absf(peak - top.y) < 0.045 and actor.position.y < 0.01
			and actor.position.x > deck.rect.end.x, "Crouch, stand and cross both ramps %d grounded=%s height=%.3f" % [i, grounded, peak])
		actor.queue_free()
		await tree.process_frame


# Stand at a legal activation point just behind the half wall. A guard
# sees the exposed head, loses sight on crouch and cannot shoot through it.
func _screened_site(i: int) -> void:
	var observer := SaltActor.new()
	var runner := SaltActor.new()
	var actors: Array[SaltActor] = [observer, runner]
	for n in 2:
		actors[n].configure(n, n, "Sight", false)
		market.add_child(actors[n])
	var center := layout.zone_center(i)
	var axis := Vector3.LEFT if i == 0 else Vector3.RIGHT
	observer.spawn(center + axis * 9, -PI * 0.5 if i == 0 else PI * 0.5)
	runner.spawn(center + axis * 1.46, 0)
	var cmd := ActorCommand.new()
	for j in 3:
		await tree.physics_frame
		runner.simulate(cmd, 1.0 / Tuning.HZ)
	var contact := BotPerception.observe(observer, actors, 0)
	check(contact.get("id") == 1 and observer.trace(-axis).target == runner, "Standing visible at site %d" % i)
	cmd.crouch = true
	for j in Stride.STANCE_TICKS:
		await tree.physics_frame
		runner.simulate(cmd, 1.0 / Tuning.HZ)
	var sight := (runner.eye() - observer.eye()).normalized()
	check(layout.zone_index(runner.position) == i and runner.is_on_floor()
		and BotPerception.observe(observer, actors, 8).is_empty() and observer.trace(sight).target == null,
		"Crouched activation screened from sight and fire at site %d" % i)
	for actor in actors:
		actor.queue_free()
	await tree.process_frame


func _route(from: Vector3, to: Vector3, side: int, via: MarketBuilding = null) -> int:
	var actor := SaltActor.new()
	actor.configure(0, side, "Route", false)
	market.add_child(actor)
	actor.spawn(from, 0)
	var nav := SaltNavigator.new(actor)
	await frames(2)
	# Some door pairs are also connected by a shorter exterior lane.
	# Use a covered waypoint when testing an intentional indoor flank.
	nav.intend(via.doors[0].inside() if via else to)
	var cmd := ActorCommand.new()
	var duration := -1
	var entered := not via
	for i in Tuning.ROUND_TICKS / 3:
		await tree.physics_frame
		cmd.move = nav.next_direction()
		actor.simulate(cmd, 1.0 / Tuning.HZ)
		var house := layout.building_at(actor.position)
		if not entered and house == via and actor.position.distance_to(nav.goal) < 0.56:
			entered = true
			nav.intend(to)
		var height := house.floor_height(actor.position) if house else layout.elevation(actor.position.x, actor.position.z)
		if not layout.fits(actor.position, 0.385) or absf(actor.position.y - height) > 0.065:
			printerr("Invalid route position ", actor.position, " at ", i)
			break
		if entered and actor.position.distance_to(to) < 0.57:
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
