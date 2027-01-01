extends "res://tests/suite.gd"

const ID := 17
const LOCATIONS := 16
const DT := 1.0 / Tuning.HZ


func run() -> bool:
	var market: MarketMap = preload("res://game/maps/whitewell.tscn").instantiate()
	tree.root.add_child(market)
	await frames(4)
	_schedule(market)
	_guard_positions(market)
	_casualty(market.layout)
	await _movement(market)
	await _handoff(market)
	await _escort(market)
	market.queue_free()
	await tree.process_frame
	await _damage()
	await _defense()
	await _play()
	return true


func _schedule(market: MarketMap) -> void:
	var layout := market.layout
	var space := market.get_world_3d().direct_space_state
	var teams := PackedInt32Array([Tuning.CT, Tuning.T])
	var rooms := {}
	var ct_clear := true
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
			# Whitewell's CT rectangle is [95,109] x [32,48]. An upper
			# storey must not earn extra distance just for its elevation.
			var delta := (Vector2(point.x, point.z) - Vector2(102, 40)).abs() - Vector2(7, 8)
			ct_clear = ct_clear and delta.max(Vector2.ZERO).length() >= 40.0
			for start in layout.starts[Tuning.CT]:
				ct_clear = ct_clear and Vector2(point.x - start.x, point.z - start.z).length() >= 40.0
			rooms[point] = true
			seen[point] = true
			for rules in [r, copy]:
				# Alternate timeout and a guard casualty foul for all nine rounds.
				if i % 2:
					rules.take_hit(ID, i + 1, rules.deadline, 1, Tuning.HP)
				rules.finish_tick(ID, i + 1, rules.deadline, idle, inactive)
				valid = valid and rules.next_round() == (i < 8)
	check(ct_clear and layout.shelters.size() == 10, "All rescue floors clear the entire CT spawn by at least 40 m")
	check(valid and rooms.size() == LOCATIONS and first.size() >= 10, "All rescue positions have a roof and a clear floor")
	check(rooms.has(layout.buildings[0].room(true)), "Upper floor included in the draw")


func _guard_positions(market: MarketMap) -> void:
	var spawns := SpawnSelector.new(market, seed_value)
	var tested := 0
	for house in market.layout.shelters:
		for upper in [false, true] if house.upstairs else [false]:
			var captive := house.room(upper)
			var occupied := PackedVector3Array([captive])
			var valid := true
			for i in 5:
				var slot := house.guard_start(captive, i)
				var sight := PhysicsRayQueryParameters3D.create(slot + Vector3.UP * Tuning.EYE,
					captive + Vector3.UP * 0.86, Tuning.WORLD)
				valid = valid and market.layout.building_at(slot) == house and slot.y == captive.y \
					and slot.distance_to(captive) < 3.1 and spawns._clear_ground(slot) \
					and spawns.space.intersect_ray(sight).is_empty()
				for other in occupied:
					valid = valid and other.distance_to(slot) >= 1.0
				occupied.append(slot)
				tested += 1
			check(valid, "Five clear guard starts near the hostage in " + market.layout.location(captive))
			check(_screened(spawns, occupied), "The CT spawn cannot see the hostage or guards in " + market.layout.location(captive))
	check(tested == LOCATIONS * 5, "Checked both floors of every rescue building")


func _screened(spawns: SpawnSelector, group: PackedVector3Array) -> bool:
	for start in spawns.layout.starts[Tuning.CT]:
		var eye := start + Vector3.UP * Tuning.EYE
		for i in group.size():
			for height in [0.4, 0.86, 1.05] if i == 0 else [0.8, 1.2, Tuning.EYE]:
				var ray := PhysicsRayQueryParameters3D.create(eye, group[i] + Vector3.UP * height, Tuning.WORLD)
				if spawns.space.intersect_ray(ray).is_empty():
					return false
	return true


func _casualty(layout: MarketLayout) -> void:
	var sides := PackedInt32Array([Tuning.CT, Tuning.T])
	var idle := PackedInt32Array([-1, -1])
	var actors: Array[SaltActor] = [null, null]
	for killer in 2:
		var r := HostageRules.new(ID, sides, layout, seed_value)
		check(not r.take_hit(ID + 1, 1, 1, killer, 100) and not r.take_hit(ID, 1, 0, killer, 100)
			and not r.take_hit(ID, 1, 1, -1, 100) and not r.take_hit(ID, 1, 1, killer, -10)
			and r.hp == Tuning.HP, "Reject stale or invalid hostage damage")
		r.take_hit(ID, 1, 1, 1 - killer, 75)
		check(not r.finish_tick(ID, 1, 1, idle, actors) and r.hp == 25 and r.killed_by < 0,
			"Nonlethal hit does not award a round")
		r.record_exit(ID, 1, r.deadline, 1 - killer, 1, killer)
		check(r.take_hit(ID, 1, r.deadline, killer, 200)
			and not r.take_hit(ID, 1, r.deadline, 1 - killer, 100) and r.hp == 0,
			"First lethal contact owns the casualty, even with overkill")
		check(r.finish_tick(ID, 1, r.deadline, idle, actors) and r.winner == 1 - killer
			and r.reason == HostageRules.Reason.KILLED and r.history[0].killer_team == killer
			and r.reason_text().begins_with(Tuning.TEAM_NAMES[killer]),
			"Hostage death overrides a simultaneous wipe and timeout for side %d" % killer)
		check(not r.finish_tick(ID, 1, r.deadline, idle, actors)
			and not r.take_hit(ID, 1, r.deadline + 1, 1 - killer, 100)
			and r.history.size() == 1 and r.score[1 - killer] == 1, "One loss per casualty")
		check(r.next_round() and r.hp == Tuning.HP and r.killed_by == -1
			and not r.take_hit(ID, 1, r.last_tick + 1, killer, 100), "Reset HP and reject a previous round's shot")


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
	r.take_hit(ID, 1, Tuning.SECURE + 1, 2, 34)
	actors[0].eliminate()
	r.record_exit(ID, 1, Tuning.SECURE + 1, 0, 1, 2)
	r.finish_tick(ID, 1, Tuning.SECURE + 1, holds, actors)
	check(r.carrier == -1 and r.reason == 0 and r.captive == home and r.progress[1] == 1 and r.hp == 66,
		"Carrier death restores the same indoor hostage without healing")
	view.place(r)
	check(worker.visible and worker.position == home, "Restored hostage returns to the room")
	view.queue_free()
	for tick in range(Tuning.SECURE + 2, 2 * Tuning.SECURE + 1):
		r.finish_tick(ID, 1, tick, holds, actors)
	check(r.carrier == 1 and actors[1].carrying_hostage, "A surviving teammate can take over")
	r.record_exit(ID, 1, 2 * Tuning.SECURE + 1, 2, 1, 1)
	actors[1].position = r.extraction + Vector3.RIGHT * (Tuning.EXTRACTION_RADIUS + 0.05)
	r.finish_tick(ID, 1, 2 * Tuning.SECURE + 1, holds, actors)
	check(r.remaining[Tuning.T] == 0 and r.reason == 0 and r.carrier == 1,
		"Eliminating the guards outside extraction does not end the escort")
	actors[1].position = r.extraction + Vector3.RIGHT * Tuning.EXTRACTION_RADIUS
	check(r.finish_tick(ID, 1, r.deadline, holds, actors) and r.winner == Tuning.CT and r.reason == HostageRules.Reason.RESCUED
		and r.rescues == 1, "Boundary extraction on the last tick")
	check(r.next_round() and r.carrier == -1 and r.deadline == 2 * 300 * Tuning.HZ, "Fresh rescue clock and objective")
	check(not r.finish_tick(ID, 1, r.deadline, holds, actors) and r.reason == 0, "Reject stale round")
	r.record_exit(ID, 2, r.deadline, 2, 2, 1)
	check(r.finish_tick(ID, 2, r.deadline, holds, actors) and r.winner == Tuning.T and r.reason == HostageRules.Reason.TIME,
		"The guards win on timeout even if the last guard dies on the deadline")
	r.next_round()
	r.carrier = 1
	r.record_exit(ID, 3, r.deadline - 1, 2, 3, 1)
	check(r.finish_tick(ID, 3, r.deadline + 1, holds, actors) and r.winner == Tuning.T
		and r.reason == HostageRules.Reason.TIME and r.rescues == 1, "Late arrival cannot rescue after a wipe")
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
		if visited.size() == LOCATIONS:
			break
	check(visited.size() == LOCATIONS, "AI visits every floor")
	actor.queue_free()
	await tree.process_frame


func _damage() -> void:
	var main := (load("res://game/main.tscn") as PackedScene).instantiate()
	tree.root.add_child(main)
	main.prefs.data.mode = Tuning.HOSTAGE
	main.start_match(Tuning.CT, false, seed_value)
	var game: MatchController = main.arena
	await frames(6)
	game.set_physics_process(false)
	var r := game.hostage
	var zones := game._hostage_zones
	var ct := game.player
	var guard := game.bots[-1].actor
	var view := RescueView.new()
	game.market.add_child(view)
	view.build(r.extraction)
	game._rescue_view = view
	view.place(r)
	var mesh := view.get_node("MarketWorker") as MeshInstance3D
	var fx := MatchFeedback.new()
	game.add_child(fx)
	var pose := HostageZones.Pose.new(false)
	var head := zones.to_global(pose.head)
	var chest := zones.to_global(pose.hip + pose.lean.y * 0.39)
	ct.spawn(r.captive + r.shelter.along * 1.05, 0)
	var cmd := ActorCommand.new()
	cmd.face(chest - ct.eye())
	check(guard.team == Tuning.T and mesh.transform == zones.transform and ct.trace(cmd.forward()).hostage
		and BotPerception.hostage_in_line(ct, cmd), "Visible civilian blocks an AI firing line")
	var ceiling := ct.trace_from(head + Vector3.UP * 3.8, Vector3.DOWN)
	check(not ceiling.hostage and not ceiling.target and not ceiling.normal.is_zero_approx(),
		"Ceiling above the captive stops fire")
	game.tick = 1
	game.emit_attack(ct, cmd.forward())
	game.resolve_attacks()
	game._resolve_objective()
	check(r.hp == 75 and r.reason == 0 and r.hits[0] == 0 and game.hit_ticks == 0,
		"Rifle hit removes 25 HP without combat credit")
	game.tick += 1
	ct.weapon.kind = Weapons.Kind.KNIFE
	game.emit_attack(ct, cmd.forward())
	game.resolve_attacks()
	check(r.hp == 20, "An in-range blade inflicts its normal damage")
	ct.weapon.kind = Weapons.Kind.PISTOL
	var head_contact := ct.trace(ct.eye().direction_to(head))
	check(head_contact.hostage and head_contact.headshot and head_contact.damage == 68,
		"The seated head uses the weapon's head damage")
	game._queue_contact(ct, head_contact)
	game.feedback = fx
	game.resolve_attacks()
	game._resolve_objective()
	check(r.hp == 0 and game.phase == MatchController.Phase.ROUND_END and r.winner == Tuning.T
		and r.eliminations[0] == 0 and r.headshots[0] == 0 and game.feed.is_empty()
		and not mesh.visible and zones.collision_layer == 0, "Player casualty loses the round without a kill or a drop")
	check(fx._local[0].stream == MatchFeedback.DEFEAT and fx._device.stream == null,
		"Hostage loss has no defusal confirmation")
	game._next_round()
	game.feedback = null
	check(r.hp == 100 and zones.collision_layer == Tuning.HOSTAGE_HIT and mesh.visible,
		"Fresh objective restores collision and mesh")

	# Fire down the escort's back from the extraction zone. The worker
	# shields the carrier, but never obstructs the carrier's own view.
	ct.spawn(r.extraction, 0.0)
	for n in 4:
		await tree.physics_frame
		ct.simulate(ActorCommand.new(), DT)
	ct.carrying_hostage = true
	r.carrier = ct.actor_id
	zones.follow(ct)
	view.follow(ct, guard)
	guard.spawn(ct.position + Vector3.BACK * 2.6, 0.0)
	var back := zones.to_global(HostageZones.Pose.new(true).hip + Vector3.UP * 0.25)
	var aim := guard.eye().direction_to(back)
	check(ct.is_on_floor() and mesh.visible and mesh.transform == zones.transform
		and not ct.trace(ct.eye().direction_to(back)).hostage and guard.trace(aim).hostage,
		"Carried collision matches the worker and ignores the escort's own attack")
	game.tick += 1
	guard.weapon.kind = Weapons.Kind.SNIPER
	game.emit_attack(guard, aim)
	game.resolve_attacks()
	game.feedback = fx
	var voice := fx._local_index
	game._resolve_objective()
	check(r.winner == Tuning.CT and r.killed_by == guard.actor_id and r.rescues == 0
		and r.reason == HostageRules.Reason.KILLED and ct.hp == Tuning.HP and not ct.carrying_hostage,
		"A guard killing a carried hostage loses before extraction")
	check(fx._local[voice].stream == MatchFeedback.VICTORY and fx._device.stream == null,
		"CT victory plays the round cue, never a defusal")
	# Fixed FPS advances faster than the audio thread can drain new voices.
	var playback: WeakRef = weakref(fx._local[voice].get_stream_playback())
	main.queue_free()
	await tree.process_frame
	var deadline := Time.get_ticks_msec() + 2000
	while playback.get_ref() and Time.get_ticks_msec() < deadline:
		await tree.process_frame
	check(not playback.get_ref(), "Rescue result playback released")


func _defense() -> void:
	var main := (load("res://game/main.tscn") as PackedScene).instantiate()
	tree.root.add_child(main)
	main.prefs.data.mode = Tuning.HOSTAGE
	for allies in [false, true]:
		main.prefs.data.allies = allies
		main.start_match(Tuning.T, false, seed_value)
		var game: MatchController = main.arena
		await frames(6)
		var r := game.hostage
		var last := Vector3.INF
		for turn: int in [1, 2]:
			check(r.deadline - game.tick == 18_000 and game.clock_text() == "05:00", "Five minutes each rescue round")
			var valid := r.captive != last and r.round_id == turn and game.phase == MatchController.Phase.READY
			var count := [0, 0]
			for actor in game.actors:
				var side := actor.team
				var slot: int = count[side]
				var expected := game.market.layout.starts[side][slot]
				if side == Tuning.T:
					expected = r.shelter.guard_start(r.captive, slot)
				valid = valid and actor.position == expected and actor.life == turn and actor.last_safe == expected
				count[side] += 1
			check(valid and count == [5, 5 if allies else 1] and game.controls.command.yaw == game.player.yaw,
				"Human T and AI guard the current room, allies=%s round=%d" % [allies, turn])
			last = r.captive
			game.phase = MatchController.Phase.PLAYING
			if turn == 1:
				game.tick += 1
				var ct := game.actors[count[Tuning.T]]
				game.player.eliminate()
				game._record_exit(game.player, ct)
				game._resolve_objective()
				if allies:
					check(game.watching > 0 and game.view_actor().team == Tuning.T and not game.watching_rescue(),
						"Living teammates take precedence over objective spectating")
					game.tick += 1
					for guard in game.actors:
						if guard.team == Tuning.T and guard.hp > 0:
							guard.eliminate()
							game._record_exit(guard, ct)
					game._resolve_objective()
				check(game.watching_rescue() and game.watching == -1 and game.phase == MatchController.Phase.PLAYING
					and main.hud._objective_caption().contains("等待"), "Spectate the captive after the last guard falls")
				game.tick += 1
				ct.position = r.captive
				r.carrier = ct.actor_id
				ct.carrying_hostage = true
				game._resolve_objective()
				game.switch_view(1)
				check(game.view_actor() == ct and game.watching_rescue(), "Follow the escort until the objective is resolved")
			game.tick = r.deadline - 120 * Tuning.HZ
			game._resolve_objective()
			check(game.phase == MatchController.Phase.PLAYING and game.clock_text() == "02:00",
				"Rescue remains active after the former deadline, with or without guards")
			game.tick = r.deadline
			game._resolve_objective()
			check(r.winner == Tuning.T and r.reason == HostageRules.Reason.TIME, "An unfinished escort loses on time")
			game._next_round()
			check(game.watching == -1 and not game.watching_rescue(), "New guard squad leaves the spectator camera")
		main.show_menu()
		await frames(3)
	main.queue_free()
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
	for guard in game.bots:
		guard.actor.eliminate()
		game._record_exit(guard.actor, game.player)
	var cmd := ActorCommand.new()
	game.pilot = func(_game): return cmd
	game.ready_left = 1
	var across := r.shelter.room(r.captive.y == 0)
	game.player.spawn(across, 0)
	await frames(5)
	check(game.phase == MatchController.Phase.PLAYING and r.remaining[Tuning.T] == 0 and r.score[Tuning.CT] == 0
		and main.hud._objective_caption().contains("仍須"), "No automatic victory after killing the guards")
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
