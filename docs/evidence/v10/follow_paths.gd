extends SceneTree

# Observe path retries and simultaneous kills without changing navigation.
# "peers" selects the original corner case plus the remaining matches with
# retries from the same-difficulty sample. Each tuple is [seed, player side].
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


func _peer_cases() -> Array[Dictionary]:
	var cases: Array[Dictionary] = [{"group": "pair", "mode": Tuning.TDM, "side": Tuning.T,
		"seed": 44004, "levels": [0, 0]}]
	var trials := [
		[[44005, 1], [44011, 0], [44011, 1], [44015, 0], [44016, 0], [44017, 0]],
		[[44001, 0], [44002, 0], [44006, 1]],
	]
	for level in trials.size():
		for pair in trials[level]:
			cases.append({"group": "pair", "mode": Tuning.DEMOLITION, "side": pair[1],
				"seed": pair[0], "levels": [level, level]})
	return cases


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var peers := args == PackedStringArray(["peers"])
	if not args.is_empty() and not peers:
		printerr("Use no arguments for the standard sample, or -- peers")
		quit(2)
		return
	var suite := Matches.new()
	suite.tree = self
	suite.seed_value = 42001
	main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	main.prefs.data.primary = Weapons.Kind.RIFLE
	physics_frame.connect(_sample)
	var cases: Array[Dictionary] = []
	if peers:
		cases = _peer_cases()
		print("SIGNATURE ", suite._signature())
	else:
		for n in [21, 159, 180, 261]:
			cases.append(suite._spec(n))
	for spec in cases:
		index = spec.get("index", -1)
		last_tick = 0
		previous.resize(10)
		previous.fill(0)
		paths.clear()
		trade.clear()
		var row: Dictionary = await suite._play(main, spec)
		if peers:
			row.group = "peers"
		else:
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
		if pawn.life != event.life:
			printerr("Lost the last sample of the original life")
			quit(1)
			return
		if pawn.hp == 0:
			event.outcome = "eliminated"
		elif start.distance_squared_to(pawn.position) > 0.49:
			event.outcome = "moved"
		elif game.demolition and game.demolition.reason != DemolitionRules.Reason.NONE:
			# Stop here. The next playing tick is on the next round's spawn.
			event.outcome = "round_end"
		elif last_tick - event.tick >= 2 * Tuning.HZ:
			event.outcome = "still"
		if event.has("outcome"):
			event.after = last_tick - event.tick
			event.end = pawn.position
