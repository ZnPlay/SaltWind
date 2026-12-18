extends SceneTree

# Replay the regulation TDM case that ends above the 50-point threshold.
# Watch the ordinary controllers. The score and feed are never modified.
const Matches := preload("res://tests/matches.gd")
const INDEX := 57
var main: Node
var last_tick := 0
var previous := [0, 0]
var closing := {}


func _initialize() -> void:
	if DisplayServer.get_name() != "headless" or Engine.physics_ticks_per_second != 60:
		printerr("Use --headless --fixed-fps 60")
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
	var row: Dictionary = await suite._play(main, suite._spec(INDEX))
	physics_frame.disconnect(_sample)
	row.signature = suite._signature()
	main.queue_free()
	await process_frame
	if not row.ok or closing.is_empty() or row.tick != last_tick or row.score != [25, 51] \
			or closing.before != [25, 49] or closing.events.size() != 2 \
			or closing.events[0].victim == closing.events[1].victim:
		printerr("Unexpected finish ", row, " ", closing)
		quit(1)
		return
	print("LAST ", JSON.stringify({"match": row, "finish": closing}))
	quit(0)


func _sample() -> void:
	var game: MatchController = main.arena
	if not is_instance_valid(game) or not game.tdm or game.tick <= last_tick:
		return
	last_tick = game.tick
	if game.phase == MatchController.Phase.RESULTS:
		closing = {"before": previous, "events": []}
		for entry in game.feed:
			if entry.expires == last_tick + 4 * Tuning.HZ:
				closing.events.append({"source": entry.source, "victim": entry.victim,
					"life": game.actors[entry.victim].life, "headshot": entry.headshot})
	elif game.rules.score[0] != previous[0] or game.rules.score[1] != previous[1]:
		previous = Array(game.rules.score)
