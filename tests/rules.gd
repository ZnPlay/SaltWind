extends "res://tests/suite.gd"


func run() -> bool:
	_scoring()
	await _session()
	return true


func _scoring() -> void:
	var sides := PackedInt32Array([0, 1, 0, 1])
	var rules := DeathmatchRules.new(7, sides)
	rules.score = PackedInt32Array([49, 49])
	check(rules.record_exit(7, 1, 300, 1, 1, 0) and rules.record_exit(7, 1, 300, 0, 1, 1), "R01 accept both exits")
	check(rules.finish_tick(300) and rules.score == PackedInt32Array([50, 50]) and rules.winner == -1, "R01 same-tick draw")
	check(not rules.finish_tick(301) and rules.pending.is_empty(), "R01 commit once and clear scheduled respawns")
	check(not rules.record_exit(7, 1, 301, 3, 1, 0), "Ignore post-match event")
	rules = DeathmatchRules.new(8, sides)
	check(not rules.record_exit(7, 1, 10, 1, 1, 0) and not rules.record_exit(8, 0, 10, 1, 1, 0), "Ignore stale match/round")
	check(not rules.record_exit(8, 1, 10, 2, 1, 0), "Reject friendly score")
	rules.record_exit(8, 1, 10, 1, 1, 0)
	check(not rules.record_exit(8, 1, 10, 1, 1, 0) and rules.score[0] == 1, "R02 duplicate eliminated life")
	check(rules.due(189).is_empty() and rules.due(190) == [1], "Respawn after exactly 180 ticks")
	rules.record_exit(8, 1, Tuning.GAME_TICKS - 1, 3, 1, -1)
	check(rules.score == PackedInt32Array([1, 0]) and rules.deaths[3] == 1, "Out of bounds gives no point")
	check(not rules.finish_tick(Tuning.GAME_TICKS - 1), "Still playing at 28799")
	check(rules.finish_tick(28800) and rules.reason == DeathmatchRules.Reason.TIME and rules.winner == 0, "Timeout at 8 min")
	check(rules.due(29000).is_empty(), "R02 pending respawns cancelled")
	rules = DeathmatchRules.new(9, sides)
	check(rules.finish_tick(Tuning.GAME_TICKS) and rules.winner == -1, "Timeout draw")
	rules = DeathmatchRules.new(10, sides)
	rules.score = PackedInt32Array([23, 49])
	rules.record_exit(10, 1, Tuning.GAME_TICKS, 0, 1, 1)
	check(rules.finish_tick(Tuning.GAME_TICKS) and rules.reason == DeathmatchRules.Reason.LIMIT and rules.winner == 1,
		"Limit reached exactly on deadline")


func _session() -> void:
	var main := (load("res://game/main.tscn") as PackedScene).instantiate()
	tree.root.add_child(main)
	main.start_match(0, false, seed_value)
	var game: MatchController = main.arena
	for i in 120:
		await tree.physics_frame
		if game.phase == MatchController.Phase.READY:
			break
	check(game.phase == MatchController.Phase.READY and game.ready_left == 180, "Ready only after sync")
	if game.phase != MatchController.Phase.READY:
		main.queue_free()
		return
	check(game.spawns._candidates.size() == 40, "First load has all 40 synced candidates")
	var reserved := PackedVector3Array()
	for i in 10:
		var p := game.spawns.choose(i % 2, game.actors, reserved)
		if p.is_finite() and not reserved.has(p):
			reserved.append(p)
	check(reserved.size() == 10, "Reserve simultaneous spawns")
	var all_reserved := game.market.layout.candidates.duplicate()
	var extra := game.spawns.choose(0, game.actors, all_reserved)
	check(extra.is_finite() and not all_reserved.has(extra) and game.spawns.fallback_count == 1,
		"Occupied set expands to nearby valid ground")
	var options := PackedVector3Array([Vector3(34, 0, 40), Vector3(12, 0, 24)])
	var enemy := game.actors[5]
	var enemies: Array[SaltActor] = [enemy]
	var empty := PackedVector3Array()
	enemy.spawn(Vector3(15, 0, 40), 0)
	check(game.spawns._rank(options, 0, enemies, empty) == options[1], "Closer hidden spawn preferred to a farther visible one")
	var visible := PackedVector3Array([Vector3(9, 0, 40), Vector3(12, 0, 40)])
	check(game.spawns._rank(visible, 0, enemies, empty) == visible[0], "All seen, use farthest")
	var seed_a := SpawnSelector.new(game.market, seed_value)
	var seed_b := SpawnSelector.new(game.market, seed_value)
	var nobody: Array[SaltActor] = []
	check(seed_a.choose(0, nobody, empty) == seed_b.choose(0, nobody, empty), "Seeded tie")
	game.ready_left = 1
	await frames(1)
	for id in [0, 1, 2]:
		game.actors[id].eliminate()
		game._record_exit(game.actors[id], enemy)
	check(game.rules.score[1] == 3 and game.tdm.pending.size() == 3, "Three pending")
	await frames(1)
	var tick := game.tick
	var point := enemy.position
	main.pause_game()
	await frames(600)
	check(game.tick == tick and game.tdm.pending.size() == 3 and enemy.position == point, "R08 respawn, physics and bot paused 600 ticks")
	main.resume_game()
	await frames(178)
	check(game.tick == 179 and game.player.hp == 0, "No early respawn")
	await frames(1)
	check(game.player.life == 2 and game.player.hp == 100 and game.player.protection == 89, "Spawn and first protected tick")
	check(game.actors[1].life == 2 and game.actors[2].life == 2 and game.actors.size() == 10, "Reuse actor nodes")
	check(not game.player.take_hit(enemy, 25), "Protection blocks hits")
	var cmd := ActorCommand.new()
	cmd.fire = true
	check(game.actors[1].simulate(cmd, 1.0 / 60) and game.actors[1].protection == 0, "Pulse cancels protection")
	await frames(88)
	check(game.player.protection == 1, "Protection before last step")
	await frames(1)
	check(game.player.protection == 0, "Protection ends after 90 steps")
	game.player.position = Vector3(-5, -6, -2)
	game.player.last_safe = game.spawns.choose(0, game.actors, empty)
	check(game._inside_or_recover(game.player) and game.market.layout.fits(game.player.position, 0.38), "Recover to last safe spot")
	game.player.position = Vector3(-5, -6, -2)
	game.player.last_safe = game.market.layout.center("M")
	var before := game.rules.score.duplicate()
	await frames(1)
	check(game.player.hp == 0 and game.rules.score == before, "Failed recovery no opponent score")
	game.tick = Tuning.GAME_TICKS - 1
	await frames(2)
	check(game.phase == MatchController.Phase.RESULTS and game.rules.reason == DeathmatchRules.Reason.TIME,
		"Live session reaches timeout results")
	check(game.tick == Tuning.GAME_TICKS and game.tdm.pending.is_empty(), "Time frozen and pending cleared")
	main.show_menu()
	await _last_tick_duel(main)
	main.queue_free()
	await tree.process_frame


func _last_tick_duel(main: Node) -> void:
	main.start_match(0, false, seed_value)
	await frames(8)
	var game: MatchController = main.arena
	game.ready_left = 4
	game.rules.score = PackedInt32Array([49, 49])
	var enemy := game.bots[4]
	game.player.spawn(Vector3(26, 0, 40), -PI * 0.5)
	enemy.actor.spawn(Vector3(33, 0, 40), PI * 0.5)
	game.player.hp = Weapons.DAMAGE[Weapons.Kind.RIFLE]
	enemy.actor.hp = Weapons.DAMAGE[Weapons.Kind.RIFLE]
	# Synchronize the teleported fixtures with the physics broad phase before firing.
	await frames(4)
	enemy.reset()
	enemy.brain.perceive({"id": 0, "point": game.player.eye(), "tick": 0}, Vector3.INF, 0)
	enemy.brain.response_at = 0
	enemy.brain.error = Vector2.ZERO
	game.controls.reset(game.player.yaw)
	game.controls.queued_shot = true
	# Tick 2 avoids the next scheduled perception of actor 5.
	game.tick = 1
	await frames(1)
	print("DUEL tick=", game.tick, " hits=", game.rules.hits, " score=", game.rules.score)
	check(game.player.hp == 0 and enemy.actor.hp == 0 and game.rules.hits[0] == 1
		and game.rules.hits[5] == 1, "R01 two physical contacts committed in one tick")
	check(main.results and game.rules.score == PackedInt32Array([50, 50])
		and game.rules.winner == -1 and game.tdm.pending.is_empty(), "R01 live game draws on simultaneous 50")
	await frames(Tuning.RESPAWN + 1)
	check(game.tick == 2 and game.player.hp == 0 and enemy.actor.hp == 0 and game.actors.size() == 10,
		"R02 no respawn after results")
