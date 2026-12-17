extends SceneTree

# Independent seeds with both squads on medium. Only observe movement and the
# existing attack counters. The normal match suite controls all ten characters.
const MATCHES := preload("res://tests/matches.gd")
const FIRST_SEED := 43001
const SEEDS := 20
var main: Node
var previous: PackedInt32Array
var last_tick: int
var decks: Array[Rect2]
var counts: Array[Dictionary]


func _initialize() -> void:
	if DisplayServer.get_name() != "headless" or Engine.physics_ticks_per_second != 60:
		printerr("Use --headless --fixed-fps 60")
		quit(2)
		return
	_run.call_deferred()


func _run() -> void:
	var suite := MATCHES.new()
	suite.tree = self
	main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	main.prefs.data.primary = Weapons.Kind.RIFLE
	physics_frame.connect(_observe)
	print("SIGNATURE ", suite._signature())
	for mode in [Tuning.TDM, Tuning.DEMOLITION]:
		for seed_number in range(FIRST_SEED, FIRST_SEED + SEEDS):
			for side in [Tuning.CT, Tuning.T]:
				previous = PackedInt32Array()
				last_tick = 0
				decks.clear()
				counts.clear()
				for site in 2:
					counts.append({"ticks": [0, 0], "attacks": [0, 0]})
				var row: Dictionary = await suite._play(main, {
					"group": "play", "mode": mode, "side": side, "seed": seed_number,
					"levels": [Tuning.MEDIUM, Tuning.MEDIUM]})
				if not row.ok or row.tick != last_tick or decks.size() != 2:
					printerr("Incomplete match or sample ", row, " last tick ", last_tick)
					quit(1)
					return
				row.decks = counts
				print("MATCH ", JSON.stringify(row))
	physics_frame.disconnect(_observe)
	main.queue_free()
	await process_frame
	quit(0)


func _observe() -> void:
	var game: MatchController = main.arena
	if not is_instance_valid(game) or not game.rules or game.tick == last_tick:
		return
	if previous.is_empty():
		previous.resize(game.actors.size())
		for terrace in game.market.layout.terraces:
			decks.append(Rect2(terrace.deck()))
	last_tick = game.tick
	for actor in game.actors:
		var i := actor.actor_id
		var attacks := game.rules.pulses[i] - previous[i]
		previous[i] = game.rules.pulses[i]
		if not actor.is_on_floor() or (actor.hp <= 0 and attacks == 0):
			continue
		var feet := actor.position
		for site in decks.size():
			if (decks[site].has_point(Vector2(feet.x, feet.z))
					and absf(feet.y - game.market.layout.terraces[site].height) < 0.04):
				counts[site].ticks[actor.team] += 1
				counts[site].attacks[actor.team] += attacks
				break
