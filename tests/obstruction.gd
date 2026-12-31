extends "res://tests/suite.gd"

# Reproduce the stall observed at (16.59991, 0.001893, 42.9994) in the first
# playtest and mirror it across the two corners of all six spawn exits.
const MAP := preload("res://game/maps/whitewell.tscn")
const RADII := [0.802, 0.86, 1.0, 1.15, 1.45, 2.2]
const LIMIT := 6 * Tuning.HZ
# Recorded bottom-center of a grounded capsule during match 44004.
# Rounding the coordinates to six decimals can hide the contact.
const CONTACT := Vector3(72.39971923828125, 0.0018908845959231257, 15.000377655029297)
const STEP := 1.0 / Tuning.HZ
var market: MarketMap
var longest := 0
var attempted := 0
var retries := 0


func run() -> bool:
	market = MAP.instantiate()
	tree.root.add_child(market)
	for i in 120:
		await tree.physics_frame
		if market.navigation_ready():
			break
	if not market.navigation_ready():
		check(false, "Navigation region not ready")
		market.queue_free()
		return false
	await _well_contact()
	await _cover_edges()
	await _crossing()
	for x: float in [10.0, 102.0]:
		var inward := 1.0 if x == 10.0 else -1.0
		for shift: float in [-2.9994, 2.9994]:
			var start := Vector3(x + inward * 6.59991, 0.001893, 40 + shift)
			var goal := market.layout.center("SE" if shift > 0 else "NE")
			if x == 102.0:
				goal = market.layout.center("SW" if shift > 0 else "NW")
			await _corner(start, goal, Vector3.RIGHT * inward)
			for z: float in [-1.0, 1.0]:
				start = Vector3(x + shift, 0.001893, 40 + z * 7.59991)
				goal = Vector3(x, 0, 65 if z > 0 else 15)
				await _corner(start, goal, Vector3.BACK * z)
	check(attempted == 1833, "All valid street and indoor placements around the six exits")
	print("OBSTRUCTION trials=%d slowest=%d ticks stall_retries=%d" % [attempted, longest, retries])
	market.queue_free()
	await tree.process_frame
	return true


func _actor(id: int, at: Vector3) -> SaltActor:
	var body := SaltActor.new()
	body.configure(id, Tuning.T, "Runner", false)
	market.add_child(body)
	body.spawn(at, 0.0)
	return body


# Grazing the east face of the well could snap a capsule 14 cm into
# solid pavement despite a valid floor normal. Probe both input paths.
func _well_contact() -> void:
	var passed := 0
	for bot in [false, true]:
		for y: float in [0.001636, 0.000331, -0.000907, 0.001]:
			for x: float in [57.42081, 57.40826, 57.40825, 57.409, 57.417, 57.41, 57.405, 57.4]:
				var runner := _actor(7, Vector3(x, y, 39.5475))
				var cmd := ActorCommand.new()
				cmd.move = Vector3(-0.348078, 0, -0.07335)
				runner.velocity = Vector3(-1.887367, 0, -0.538946)
				var stable := true
				for i in 23:
					await tree.physics_frame
					if i == 18:
						cmd.move = Vector3.RIGHT
					runner.simulate(cmd, STEP, bot)
					stable = stable and absf(runner.position.y) < 0.01
				if stable and runner.position.x > 57.56 and runner.is_on_floor():
					passed += 1
				runner.queue_free()
				await tree.process_frame
	check(passed == 64, "Well contact and walk-away without sinking %d/64" % passed)


func _corner(start: Vector3, goal: Vector3, axis: Vector3) -> void:
	var before := attempted
	var passed := 0
	for radius: float in RADII:
		for angle in range(0, 360, 10):
			var point := start + Vector3.LEFT.rotated(Vector3.UP, deg_to_rad(angle)) * radius
			if not market.layout.fits(point, Tuning.RADIUS - 0.001):
				continue
			attempted += 1
			if await _pass_blocker(start, point, goal, axis):
				passed += 1
	# New walkable shops adjoin a few exits. Keep the original coverage
	# minimum and require every additional legal placement to pass too.
	check(attempted - before >= 152 and passed == attempted - before,
		"R09 spawn exit %s passed %d/%d in six seconds" % [start, passed, attempted - before])


func _pass_blocker(start: Vector3, point: Vector3, goal: Vector3, axis: Vector3) -> bool:
	var blocker := _actor(0, point)
	var runner := _actor(1, start)
	var cmd := ActorCommand.new()
	var nav := SaltNavigator.new(runner)
	await frames(2)
	nav.intend(goal)
	var passed := false
	for i in LIMIT:
		await tree.physics_frame
		cmd.move = nav.next_direction()
		runner.simulate(cmd, 1.0 / Tuning.HZ)
		if nav.finished or not market.layout.fits(runner.position, 0.385):
			break
		if axis.dot(runner.position - start) > 3.4:
			longest = maxi(longest, i + 1)
			passed = true
			break
	if not passed:
		printerr("Blocked by ", point, " stopped at ", runner.position, " target ", goal)
	retries += nav.repaths
	blocker.queue_free()
	runner.queue_free()
	await tree.process_frame
	return passed


func _crossing() -> void:
	var a := _actor(0, Vector3(13, 0, 40))
	var b := _actor(1, Vector3(25, 0, 40))
	var nav_a := SaltNavigator.new(a)
	var nav_b := SaltNavigator.new(b)
	await frames(2)
	nav_a.intend(b.position)
	nav_b.intend(a.position)
	var cmd_a := ActorCommand.new()
	var cmd_b := ActorCommand.new()
	var closest := INF
	for i in LIMIT:
		await tree.physics_frame
		cmd_a.move = nav_a.next_direction()
		cmd_b.move = nav_b.next_direction()
		a.simulate(cmd_a, 1.0 / Tuning.HZ)
		b.simulate(cmd_b, 1.0 / Tuning.HZ)
		closest = minf(closest, a.position.distance_to(b.position))
		if nav_a.finished and nav_b.finished:
			break
	check(a.position.x > 24.4 and b.position.x < 13.6 and closest >= 2.0 * Tuning.RADIUS - 0.01
		and nav_a.repaths == 0 and nav_b.repaths == 0, "R09 two opposing runners pass without overlap")
	a.queue_free()
	b.queue_free()
	await tree.process_frame


# Mirror the observed contact around all street-level cover. Directions include
# walking away, following the edge, pressing into it and a blocked exit.
func _cover_edges() -> void:
	var offset := CONTACT - Vector3(72, 0, 15)
	for block in market.layout.cover:
		if block.base > 0.0:
			continue
		var passes := 0
		for x: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				var corner := Vector3(block.rect.end.x if x > 0 else block.rect.position.x,
					offset.y, block.rect.end.y if z > 0 else block.rect.position.y)
				var outward := Vector3.RIGHT * x
				var along := Vector3.BACK * z
				var directions := [outward, along, outward + along, -along, outward - along,
					-outward, -outward - along, outward]
				for bias in range(-3, 4):
					var start := corner + outward * offset.x + along * (offset.z + bias * 0.00001)
					for index in directions.size():
						for speed: float in [Tuning.SPEED, Tuning.WALK_SPEED, Tuning.LOW_SPEED]:
							for rest in [false, true]:
								if await _leave_cover(start, directions[index].normalized(), speed,
										rest, index < 5, index == 7):
									passes += 1
		check(passes == 1344, "R09 cover %s corner motion %d/1344" % [block.rect.position, passes])


func _leave_cover(start: Vector3, direction: Vector3, speed: float, rest: bool,
		free_path: bool, occupied: bool) -> bool:
	var blocker := _actor(0, start + direction * 0.86) if occupied else null
	var runner := _actor(1, start)
	var cmd := ActorCommand.new()
	cmd.walk = speed == Tuning.WALK_SPEED
	cmd.crouch = speed == Tuning.LOW_SPEED
	await frames(2)
	if rest:
		for i in 2:
			runner.simulate(cmd, STEP)
			await tree.physics_frame
	cmd.move = direction
	var valid := true
	var budget := speed * STEP
	for i in 10:
		var before := runner.position
		runner.simulate(cmd, STEP)
		var delta := runner.position - before
		if Vector2(delta.x, delta.z).length() > budget + 0.003 \
				or not market.layout.fits(runner.position, Tuning.RADIUS - 0.004) \
				or (blocker and runner.position.distance_to(blocker.position) < 2 * Tuning.RADIUS - 0.004):
			valid = false
			break
		await tree.physics_frame
	# Allow two settling steps and 1 mm of collision/float tolerance.
	var advance := direction.dot(runner.position - start)
	if (free_path and advance < 8 * budget - 0.001) or (occupied and advance > 0.1):
		valid = false
	if not valid:
		printerr("Contact at ", start, " moving ", direction, " speed=", speed,
			" rest=", rest, " blocker=", occupied, " ended ", runner.position)
	if blocker:
		blocker.queue_free()
	runner.queue_free()
	await tree.process_frame
	return valid
