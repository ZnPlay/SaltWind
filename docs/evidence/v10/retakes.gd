extends SceneTree

# Replay the two fully coordinated groups from squad_pairs.gd. Observe after
# damage and objective progress have settled. Never issue orders or inputs.
const Matches := preload("res://tests/matches.gd")
var main: Node
var last_tick := 0
var rounds: Array[Dictionary] = []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if DisplayServer.get_name() != "headless" or Engine.physics_ticks_per_second != 60 \
			or args.size() != 1 or args[0] not in ["2", "3"]:
		printerr("Use --headless --fixed-fps 60 --script <path>/retakes.gd -- LEVEL")
		quit(2)
		return
	_run.call_deferred(int(args[0]))


func _run(level: int) -> void:
	var suite := Matches.new()
	suite.tree = self
	main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	main.prefs.data.primary = Weapons.Kind.RIFLE
	print("SIGNATURE ", suite._signature())
	physics_frame.connect(_sample)
	for n in range(46001, 46021):
		last_tick = 0
		rounds.clear()
		var row: Dictionary = await suite._play(main, {"group": "pair", "mode": Tuning.DEMOLITION,
			"side": Tuning.CT, "seed": n, "levels": [level, level]})
		row.group = "controls"
		row.advanced = 2
		if not row.ok or rounds.size() != row.rounds.size() or last_tick != row.tick:
			printerr("Incomplete retake observation for seed ", n)
			quit(1)
			return
		print("RETAKE ", JSON.stringify({"match": row, "observations": rounds}))
	physics_frame.disconnect(_sample)
	main.queue_free()
	await process_frame
	quit(0)


func _sample() -> void:
	var game: MatchController = main.arena
	if not is_instance_valid(game) or not game.demolition or game.tick <= last_tick:
		return
	last_tick = game.tick
	var rules := game.demolition
	if rules.round_id > rounds.size():
		rounds.append({"plan": game.director.chosen, "armed": -1, "entry": -1, "hold": -1, "peak": 0})
	if rules.site < 0:
		return
	var record := rounds[-1]
	if record.armed < 0:
		record.armed = last_tick
		record.alive = Array(rules.remaining)
	for actor in game.actors:
		if actor.team != Tuning.CT or actor.hp <= 0:
			continue
		if record.entry < 0 and game.market.layout.zone_index(actor.position) == rules.site:
			record.entry = last_tick
			record.entry_alive = Array(rules.remaining)
		var amount := rules.progress[actor.actor_id]
		if amount > 0:
			if record.hold < 0:
				record.hold = last_tick
				record.hold_alive = Array(rules.remaining)
			record.peak = maxi(record.peak, amount)
