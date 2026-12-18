extends SceneTree

# Observe four of the normal "play" rows, without issuing any commands or
# consuming radio messages. Confirm the final scores against matches-linux.jsonl.
const Matches := preload("res://tests/matches.gd")
const STEP := 12
var main: Node
var level: int
var last_tick := 0
var rounds := []
var previous := PackedInt32Array()
var pauses := PackedInt32Array()
var rotations := 0
var output: FileAccess


func _initialize() -> void:
	if DisplayServer.get_name() != "headless" or Engine.physics_ticks_per_second != 60 \
			or OS.get_cmdline_user_args().size() != 1:
		printerr("Use --headless --fixed-fps 60 --script <path>/squad_trace.gd -- OUTPUT.jsonl")
		quit(2)
		return
	_run.call_deferred()


func _run() -> void:
	output = FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	if not output:
		printerr(error_string(FileAccess.get_open_error()))
		quit(2)
		return
	var suite := Matches.new()
	suite.tree = self
	suite.seed_value = 42001
	main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	main.prefs.data.primary = Weapons.Kind.RIFLE
	physics_frame.connect(_sample)
	for index in [30, 33, 42, 45]:
		var spec := suite._spec(index)
		level = spec.levels[1 - spec.side]
		last_tick = 0
		rotations = 0
		previous.resize(10)
		previous.fill(0)
		pauses.resize(10)
		pauses.fill(0)
		rounds.clear()
		var row: Dictionary = await suite._play(main, spec)
		row.signature = suite._signature()
		if not row.ok or last_tick != row.tick or rounds.size() != row.rounds.size():
			printerr("Missing samples ", row)
			quit(1)
			return
		output.store_line(JSON.stringify({"match": row, "frames": rounds, "step": STEP}))
		output.flush()
		print("TRACE ", row.index, " score=", row.score, " rounds=", rounds.size(),
			" rotations=", row.rotations, " shots=", row.shots)
	physics_frame.disconnect(_sample)
	output.close()
	main.queue_free()
	await process_frame
	quit(0)


func _sample() -> void:
	var game: MatchController = main.arena
	if not is_instance_valid(game) or not game.demolition or game.tick == last_tick:
		return
	last_tick = game.tick
	var director := game.director
	if game.demolition.round_id > rounds.size():
		rounds.append({"start": last_tick - 1, "site": director.chosen, "roles": {},
			"positions": [], "rotate": [], "shots": 0, "bursts": 0, "elevated": 0})
		for bot in game._controllers:
			if bot.brain.level != level:
				continue
			var role := "guard"
			if bot.operator:
				role = "operator"
			elif director.reserve == bot:
				role = "reserve"
			elif bot.via.is_finite():
				role = "flank"
			elif bot.actor.team == Tuning.T:
				role = "decoy" if bot.objective != game.market.layout.zone_center(director.chosen) else "escort"
			rounds[-1].roles[bot.actor.actor_id] = role
	var r: Dictionary = rounds[-1]
	var relative: int = last_tick - r.start
	if director.rotations != rotations:
		rotations = director.rotations
		r.rotate.append([relative, game.market.layout.zone_index(director.reserve.objective)])
	if relative % STEP == 1:
		var points := []
		for actor in game.actors:
			var p := actor.position
			points.append([roundi(10 * p.x), roundi(10 * p.z)] if actor.hp > 0 else null)
		r.positions.append(points)
	for bot in game._controllers:
		if bot.brain.level != level:
			continue
		var id := bot.actor.actor_id
		if game.rules.pulses[id] == previous[id]:
			continue
		previous[id] = game.rules.pulses[id]
		r.shots += 1
		if bot.brain.resume_fire > last_tick and bot.brain.resume_fire > pauses[id]:
			pauses[id] = bot.brain.resume_fire
			r.bursts += 1
		if bot.actor.is_on_floor() and bot.actor.position.y > 1.0:
			r.elevated += 1
