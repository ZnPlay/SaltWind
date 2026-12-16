extends "res://tests/suite.gd"

# Reproduce the stall observed at (16.59991, 0.001893, 42.9994) in the first
# playtest and mirror it across the two corners of all six spawn exits.
const MAP := preload("res://game/maps/whitewell.tscn")
const RADII := [0.802, 0.86, 1.0, 1.15, 1.45, 2.2]
const LIMIT := 6 * Tuning.HZ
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
	check(attempted - before == 152 and passed == 152,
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
