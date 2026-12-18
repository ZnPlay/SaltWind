extends SceneTree

# Observe the five path retries and the simultaneous last kills from the
# completed Linux batch. Do not issue commands or change navigation state.
const Matches := preload("res://tests/matches.gd")
var main: Node
var index := 0
var previous := PackedInt32Array()
var last_tick := 0
var paths := []
var trade := {}


func _initialize() -> void:
	if DisplayServer.get_name() != "headless" or Engine.physics_ticks_per_second != 60:
		printerr("Run with --headless --fixed-fps 60")
		quit(2)
		return
	_run.call_deferred()


func _run() -> void:
	var suite := Matches.new()
	suite.tree = self
	suite.seed_value = 42001
	main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	main.prefs.data.primary = Weapons.Kind.RIFLE
	physics_frame.connect(_sample)
	for n in [21, 159, 180, 261]:
		index = n
		last_tick = 0
		previous.resize(10)
		previous.fill(0)
		paths.clear()
		trade.clear()
		var row: Dictionary = await suite._play(main, suite._spec(index))
		row.signature = suite._signature()
		if not row.ok or row.tick != last_tick or paths.size() != row.repaths:
			printerr("Missing samples ", row)
			quit(1)
			return
		print("FOLLOW ", JSON.stringify({"match": row, "paths": paths, "trade": trade}))
	physics_frame.disconnect(_sample)
	main.queue_free()
	await process_frame
	quit(0)


func _sample() -> void:
	var game: MatchController = main.arena
	if not is_instance_valid(game) or game.tick <= last_tick:
		return
	last_tick = game.tick
	if index == 261:
		if last_tick in [5365, 5366]:
			var sample := {"alive": [], "kills": [], "site": game.demolition.site}
			for actor in game.actors:
				if actor.hp > 0:
					sample.alive.append(actor.actor_id)
			for item in game.feed:
				if item.expires == last_tick + 4 * Tuning.HZ:
					sample.kills.append([item.source, item.victim, item.headshot])
			trade[str(last_tick)] = sample
		return
	for controller in game._controllers:
		var pawn := controller.actor
		var i := pawn.actor_id
		var nav := controller.navigator
		if nav.repaths > previous[i]:
			previous[i] = nav.repaths
			paths.append({"tick": last_tick, "actor": i, "life": pawn.life,
				"origin": pawn.position, "goal": nav.goal, "visible": controller.brain.visible})
	for event in paths:
		if event.has("outcome"):
			continue
		var pawn := game.actors[event.actor]
		var start: Vector3 = event.origin
		if pawn.hp == 0 or pawn.life != event.life:
			event.outcome = "eliminated"
		elif start.distance_squared_to(pawn.position) > 0.49:
			event.outcome = "moved"
		elif last_tick - event.tick >= 2 * Tuning.HZ:
			event.outcome = "still"
		if event.has("outcome"):
			event.after = last_tick - event.tick
			event.end = pawn.position
