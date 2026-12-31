extends "res://tests/suite.gd"

const ID := 17
const DT := 1.0 / Tuning.HZ


func run() -> bool:
	var market: MarketMap = preload("res://game/maps/whitewell.tscn").instantiate()
	tree.root.add_child(market)
	await frames(4)
	_schedule(market)
	await _movement(market)
	await _handoff(market)
	await _escort(market)
	market.queue_free()
	await tree.process_frame
	await _play()
	return true


func _schedule(market: MarketMap) -> void:
	var layout := market.layout
	var space := market.get_world_3d().direct_space_state
	var teams := PackedInt32Array([Tuning.CT, Tuning.T])
	var rooms := {}
	var first := {}
	var valid := true
	var idle := PackedInt32Array([-1, -1])
	var inactive: Array[SaltActor] = [null, null]
	for seed_index in 48:
		var r := HostageRules.new(ID, teams, layout, seed_value + seed_index)
		var copy := HostageRules.new(ID, teams, layout, seed_value + seed_index)
		var seen := {}
		first[r.captive] = true
		for i in 9:
			var point := r.captive
			var ray := PhysicsRayQueryParameters3D.create(point + Vector3.UP, point + Vector3.UP * 3.4, Tuning.WORLD)
			var room := layout.building_at(point)
			valid = valid and room == r.shelter and not seen.has(point) and layout.fits(point) \
				and not space.intersect_ray(ray).is_empty() and copy.captive == point
			rooms[point] = true
			seen[point] = true
			for rules in [r, copy]:
				# Alternate timeout and elimination to exercise the full nine-round draw.
				if i % 2:
					rules.record_exit(ID, i + 1, rules.last_tick + 1, 1, i + 1, 0)
				rules.finish_tick(ID, i + 1, rules.deadline, idle, inactive)
				valid = valid and rules.next_round() == (i < 8)
	check(valid and rooms.size() == 23 and first.size() >= 16, "All 23 seeded rescue positions have a roof and a clear floor")
	check(rooms.has(layout.buildings[0].room(true)), "Upper floor included in the draw")


func _movement(market: MarketMap) -> void:
	var runner := SaltActor.new()
	runner.configure(0, Tuning.CT, "Rescue", false)
	market.add_child(runner)
	var cmd := ActorCommand.new()
	for bot in [false, true]:
		for kind in Weapons.Kind.size():
			for action in ["run", "sprint", "focus", "walk", "crouch"]:
				var measured := PackedFloat32Array()
				for burden in [false, true]:
					runner.weapon.primary = Weapons.Kind.SNIPER if kind == Weapons.Kind.SNIPER else Weapons.Kind.RIFLE
					runner.spawn(market.layout.center("CT") + Vector3.BACK * 2, 0)
					runner.carrying_hostage = burden
					cmd.clear()
					if kind >= Weapons.Kind.PISTOL:
						runner.weapon.draw(Weapons.Slot.SIDEARM if kind == Weapons.Kind.PISTOL else Weapons.Slot.BLADE)
					for i in 16:
						await tree.physics_frame
						runner.simulate(cmd, DT, bot)
					cmd.move = Vector3.FORWARD
					if action != "run":
						cmd.set(action, true)
					var start := runner.position
					for i in 29:
						await tree.physics_frame
						runner.simulate(cmd, DT, bot)
					measured.append(start.z - runner.position.z)
				check(measured[0] > 0.5 and absf(measured[1] / measured[0] - 0.5) < 0.0004,
					"Half actual distance bot=%s %s %s %s" % [bot, Weapons.CODES[kind], action, measured])
	runner.eliminate()
	check(not runner.carrying_hostage, "Elimination clears the speed modifier")
	runner.queue_free()
	await tree.process_frame


func _handoff(market: MarketMap) -> void:
	var teams := PackedInt32Array([Tuning.CT, Tuning.CT, Tuning.T])
	var r := HostageRules.new(ID, teams, market.layout, seed_value)
	var home := r.captive
	var actors: Array[SaltActor] = []
	for side in teams:
		var runner := SaltActor.new()
		runner.configure(actors.size(), side, "Hold", actors.is_empty())
		market.add_child(runner)
		runner.spawn(home + Vector3.RIGHT * (actors.size() - 1) + Vector3.UP * 0.002, 0)
		actors.append(runner)
	for i in 4:
		await tree.physics_frame
		for actor in actors:
			actor.simulate(ActorCommand.new(), DT)
	var wall := StaticBody3D.new()
	wall.collision_layer = Tuning.WORLD
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.06, 2.4, 1.8)
	shape.shape = box
	wall.add_child(shape)
	wall.position = home + Vector3(-0.5, 1.2, 0)
	market.add_child(wall)
	await tree.physics_frame
	check(not r.can_secure(actors[0]) and r.can_secure(actors[1]),
		"A wall blocks interaction with a nearby hostage")
	wall.queue_free()
	await tree.process_frame
	await tree.physics_frame
	var holds := PackedInt32Array([0, 0, 0])
	for tick in range(1, Tuning.SECURE):
		r.finish_tick(ID, 1, tick, holds, actors)
	check(r.carrier == -1 and r.progress == PackedInt32Array([119, 119, 0]), "Two independent CT holds, T cannot secure")
	check(not r.finish_tick(ID, 1, Tuning.SECURE - 1, holds, actors) and r.carrier == -1, "Reject duplicate tick")
	r.finish_tick(ID, 1, Tuning.SECURE, holds, actors)
	check(r.carrier == 0 and actors[0].carrying_hostage and not actors[1].carrying_hostage, "Stable winner on same-tick hold")
	var view := RescueView.new()
	market.add_child(view)
	view.build(r.extraction)
	view.place(r)
	var worker := view.get_node("MarketWorker") as MeshInstance3D
	check(worker.visible and worker.mesh != null and worker.position == home, "Hostage is visible in the assigned room")
	view.follow(actors[0], actors[0])
	check(not worker.visible, "Carrier and first-person spectators have an unobstructed view")
	var crouch := ActorCommand.new()
	crouch.crouch = true
	for step in 24:
		actors[0].simulate(crouch, DT)
		view.follow(actors[0], actors[1])
	check(worker.visible and actors[0].zones.stance == 1.0
		and worker.position.y + worker.mesh.get_aabb().position.y >= actors[0].position.y,
		"The carried pose clears the floor when crouching")
	actors[0].position = r.extraction
	actors[0].eliminate()
	r.record_exit(ID, 1, Tuning.SECURE + 1, 0, 1, 2)
	r.finish_tick(ID, 1, Tuning.SECURE + 1, holds, actors)
	check(r.carrier == -1 and r.reason == 0 and r.captive == home and r.progress[1] == 1,
		"Carrier death before extraction restores the same indoor hostage")
	view.place(r)
	check(worker.visible and worker.position == home, "Restored hostage returns to the room")
	view.queue_free()
	for tick in range(Tuning.SECURE + 2, 2 * Tuning.SECURE + 1):
		r.finish_tick(ID, 1, tick, holds, actors)
	check(r.carrier == 1 and actors[1].carrying_hostage, "A surviving teammate can take over")
	actors[1].position = r.extraction + Vector3.RIGHT * (Tuning.EXTRACTION_RADIUS + 0.05)
	r.finish_tick(ID, 1, 2 * Tuning.SECURE + 1, holds, actors)
	check(r.reason == 0, "Outside extraction does not end the round")
	actors[1].position = r.extraction + Vector3.RIGHT * Tuning.EXTRACTION_RADIUS
	check(r.finish_tick(ID, 1, r.deadline, holds, actors) and r.winner == Tuning.CT and r.reason == HostageRules.Reason.RESCUED
		and r.rescues == 1, "Boundary extraction on the last tick")
	check(r.next_round() and r.carrier == -1 and r.deadline == Tuning.ROUND_TICKS * 2, "Fresh rescue clock and objective")
	check(not r.finish_tick(ID, 1, r.deadline, holds, actors) and r.reason == 0, "Reject stale round")
	check(r.finish_tick(ID, 2, r.deadline, holds, actors) and r.winner == Tuning.T and r.reason == HostageRules.Reason.TIME,
		"A timeout belongs to the guards")
	for actor in actors:
		actor.queue_free()
	await tree.process_frame


func _escort(market: MarketMap) -> void:
	var actor := SaltActor.new()
	actor.configure(0, Tuning.CT, "Escort", false)
	market.add_child(actor)
	var actors: Array[SaltActor] = [actor, null]
	var layout := market.layout
	var bot := BotController.new(actor, layout.goals, seed_value)
	var team: Array[BotController] = [bot]
	var visited := {}
	for seed_index in 400:
		var r := HostageRules.new(ID, PackedInt32Array([Tuning.CT, Tuning.T]), layout, seed_value + seed_index)
		if visited.has(r.captive):
			continue
		visited[r.captive] = true
		var director := RescueDirector.new(layout, r, team)
		actor.spawn(r.extraction, PI * 0.5)
		bot.reset()
		await frames(2)
		director.deploy(0)
		var intents := PackedInt32Array([-1, -1])
		var secured := 0
		for tick in range(1, 80 * Tuning.HZ):
			await tree.physics_frame
			var cmd := bot.sample(tick)
			actor.simulate(cmd, DT, true)
			intents[0] = 0 if cmd.interact else -1
			var previous := r.carrier
			if r.finish_tick(ID, 1, tick, intents, actors):
				break
			if previous != r.carrier:
				secured = tick
			director.update(tick, previous != r.carrier)
		print("ESCORT ", layout.location(r.captive), " ticks=", r.last_tick, " pickup=", secured, " final=", actor.position)
		check(secured > Tuning.SECURE and r.reason == HostageRules.Reason.RESCUED, "AI extraction from " + layout.location(r.captive))
		if visited.size() == 23:
			break
	check(visited.size() == 23, "AI visits every floor")
	actor.queue_free()
	await tree.process_frame


func _play() -> void:
	var main := (load("res://game/main.tscn") as PackedScene).instantiate()
	tree.root.add_child(main)
	main.prefs.data.mode = Tuning.HOSTAGE
	main.prefs.data.allies = false
	# Choose a two-storey draw for the separation check below.
	var draw := seed_value
	var layout := MarketLayout.new()
	layout.read()
	while not HostageRules.new(ID, PackedInt32Array([Tuning.CT, Tuning.T]), layout, draw).shelter.upstairs:
		draw += 1
	main.start_match(Tuning.CT, false, draw)
	var game: MatchController = main.arena
	await frames(6)
	var r := game.hostage
	check(r != null and game.rounds == r and game.actors.size() == 6 and not game.market.get_node("Zones").visible,
		"Solo rescue loads with five guards and no bombs")
	var cmd := ActorCommand.new()
	game.pilot = func(_game): return cmd
	game.ready_left = 1
	var across := r.shelter.room(r.captive.y == 0)
	game.player.spawn(across, 0)
	await frames(5)
	cmd.interact = true
	await frames(4)
	check(r.progress[0] == 0, "Cannot free someone through the floor")
	game.player.spawn(r.captive + Vector3.UP * 0.002, 0)
	await frames(30)
	check(r.progress[0] > 0, "Hold starts after reaching the room")
	main.pause_game()
	check(tree.paused and r.progress[0] == 0, "Pause clears an incomplete rescue")
	main.resume_game()
	await frames(5)
	cmd.interact = false
	await frames(1)
	check(r.progress[0] == 0, "Releasing the use key clears progress")
	cmd.interact = true
	await frames(5)
	cmd.move = Vector3.RIGHT
	await frames(1)
	check(r.progress[0] == 0, "Moving cancels the interaction")
	cmd.move = Vector3.ZERO
	await frames(12)
	cmd.fire = true
	await frames(1)
	check(r.progress[0] == 0, "Firing cancels the interaction")
	cmd.fire = false
	await frames(10)
	cmd.jump = true
	await frames(1)
	check(r.progress[0] == 0, "Jumping cancels the interaction")
	cmd.jump = false
	await frames(17)
	check(r.progress[0] == 0, "Cannot secure while airborne")
	await frames(Tuning.SECURE + Tuning.HZ)
	check(game.player.carrying_hostage and r.carrier == 0, "A full hold starts escort")
	game.player.position = r.extraction
	await frames(2)
	check(game.phase == MatchController.Phase.ROUND_END and r.reason == HostageRules.Reason.RESCUED
		and not game.player.carrying_hostage, "Extraction awards the round exactly once")
	game.round_left = 1
	await frames(3)
	check(game.phase == MatchController.Phase.READY and r.round_id == 2 and r.carrier == -1 and game.player.hp == Tuning.HP,
		"New round returns the player to full speed and resets the objective")
	main.queue_free()
	await tree.process_frame
