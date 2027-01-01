extends "res://tests/suite.gd"

# One normal 60 Hz match per row. Do not shortcut movement, clocks, damage, or objective holds.
const LONGEST_ROUND := maxi(Tuning.HOSTAGE_TICKS, Tuning.ROUND_TICKS + Tuning.ACTIVE_TICKS)
const MAX_STEPS := 9 * (Tuning.READY_TICKS + LONGEST_ROUND + Tuning.ROUND_BREAK) + 180
const DIRECTORY := "user://reports"
var offset: int
var end: int
var resume: bool
var signals := 0
var signature: String


func configure(start: int, count: int, continue_batch: bool) -> void:
	offset = start
	end = start + count
	resume = continue_batch


# First 90: both squads use the selected level. Final 480: hold each seed and
# actor index fixed while swapping the two adjacent skill profiles.
func _spec(index: int) -> Dictionary:
	if index < 90:
		var side := (index / 15) % 2
		var level := (index / 3) % 5
		var levels := [level, level]
		return {"index": index, "group": "play", "mode": index / 30, "side": side,
			"levels": levels, "seed": seed_value + index % 3}
	var slot := index - 90
	var lower := (slot / 40) % 4
	var high_side := slot % 2
	return {"index": index, "group": "pair", "mode": slot / 160, "side": Tuning.CT,
		"levels": [lower + 1 - high_side, lower + high_side], "seed": seed_value + (slot / 2) % 20}


func _signature() -> String:
	var files := PackedStringArray(["res://tests/matches.gd", "res://project.godot", MarketLayout.PATH])
	for dir: String in ["res://game/match", "res://game/bots", "res://game/actors", "res://game/maps", "res://data"]:
		for file in DirAccess.get_files_at(dir):
			if file.ends_with(".gd") or file == "whitewell.tscn":
				files.append(dir.path_join(file))
	files.sort()
	var text: String = Engine.get_version_info().string
	for file in files:
		text += FileAccess.get_sha256(file)
	return text.sha256_text()


func _completed(path: String) -> Dictionary:
	var done := {}
	if resume and FileAccess.file_exists(path):
		var old := FileAccess.open(path, FileAccess.READ)
		if old:
			var parser := JSON.new()
			while old.get_position() < old.get_length():
				var line := old.get_line()
				if line.strip_edges().is_empty():
					continue
				# An interrupted write is incomplete. Replay that match instead
				# of reporting a JSON engine error or counting a partial row.
				if parser.parse(line) != OK:
					push_warning("Ignoring an incomplete match record in " + path)
					continue
				var row: Variant = parser.data
				if row is Dictionary and row.get("signature") == signature and row.get("ok") == true:
					var index: int = int(row.get("index", -1))
					if index >= offset and index < end and row.get("seed") == _spec(index).seed:
						done[index] = true
	return done


func run() -> bool:
	if DisplayServer.get_name() != "headless":
		check(false, "Run batch simulations with --headless --fixed-fps 60")
		return false
	signature = _signature()
	var path := DIRECTORY + "/matches-%d-%d-%d.jsonl" % [seed_value, offset, end - offset]
	DirAccess.make_dir_recursive_absolute(DIRECTORY)
	var done := _completed(path)
	var append := resume and FileAccess.file_exists(path)
	var file := FileAccess.open(path, FileAccess.READ_WRITE if append else FileAccess.WRITE)
	if not file:
		check(false, "Cannot write " + path)
		return false
	if append and file.get_length() > 0:
		file.seek_end(-1)
		if file.get_8() != 10:
			file.store_string("\n") # Separate an interrupted line from the next result.
	print("BATCH ", JSON.stringify({"path": ProjectSettings.globalize_path(path), "signature": signature}))
	var main := (load("res://game/main.tscn") as PackedScene).instantiate()
	tree.root.add_child(main)
	for index in range(offset, end):
		if done.has(index):
			check(true, "Resume verified row %d" % index)
			continue
		var spec := _spec(index)
		last_event = "Simulating %d seed %d" % [index, spec.seed]
		var row := await _play(main, spec)
		row.signature = signature
		var line := JSON.stringify(row)
		file.store_line(line)
		file.flush()
		print("MATCH ", line)
		check(row.ok and file.get_error() == OK, "Match %d seed %d" % [index, spec.seed])
		if not failures.is_empty():
			break
	main.queue_free()
	file.close()
	await tree.process_frame
	return true


func _ended(_id: int) -> void:
	signals += 1


func _play(main: Node, spec: Dictionary) -> Dictionary:
	main.prefs.data.mode = spec.mode
	main.prefs.data.team = spec.side
	main.prefs.data.difficulty = spec.levels[1 - spec.side]
	main.start_match(spec.side, false, spec.seed)
	var game: MatchController = main.arena
	game.automated_player = true
	if spec.group == "pair":
		game.levels = PackedInt32Array(spec.levels)
	signals = 0
	game.ended.connect(_ended)
	# Instrument actual visits at 1 Hz, independent of the intended route.
	var visited := [{}, {}]
	var inside := [0, 0]
	var upper := [0, 0]
	for i in MAX_STEPS:
		await tree.physics_frame
		if not is_instance_valid(game) or game.phase == MatchController.Phase.RESULTS:
			break
		if i % Tuning.HZ == 0 and game.phase == MatchController.Phase.PLAYING:
			for actor in game.actors:
				if actor.hp <= 0:
					continue
				var house := game.market.layout.building_at(actor.position)
				if house:
					visited[actor.team][house.title] = true
					inside[actor.team] += 1
					upper[actor.team] += int(house.upstairs and actor.position.y >= MarketBuilding.RISE - 0.1)
	spec.rooms = [visited[0].keys(), visited[1].keys()]
	spec.indoors = inside
	spec.upstairs = upper
	spec.ok = false
	if not is_instance_valid(game) or not game.rules:
		spec.error = "Map load failed"
		return spec
	var result := game.rules
	var repaths := 0
	var replans := 0
	var roster_ok := game.actors.size() == 10 and game.bots.size() == 9 and game._controllers.size() == 10
	for bot in game._controllers:
		repaths += bot.navigator.repaths
		replans += bot.lost_paths
		roster_ok = roster_ok and bot.brain.level == spec.levels[bot.actor.team]
	var kills := [0, 0]
	var shots := [0, 0]
	var hits := [0, 0]
	var heads := [0, 0]
	var head_hits := [0, 0]
	for actor in game.actors:
		var team := actor.team
		var id := actor.actor_id
		kills[team] += result.eliminations[id]
		shots[team] += result.pulses[id]
		hits[team] += result.hits[id]
		heads[team] += result.headshots[id]
		head_hits[team] += result.head_hits[id]
		roster_ok = (roster_ok and result.headshots[id] <= result.eliminations[id]
			and result.headshots[id] <= result.head_hits[id] and result.head_hits[id] <= result.hits[id]
			and result.hits[id] <= result.pulses[id])
	spec.shots = shots
	spec.hits = hits
	spec.headshots = heads
	spec.head_hits = head_hits
	var valid_result := false
	if game.rounds:
		var r := game.rounds
		valid_result = (r.match_over() and r.round_id == r.history.size() and r.round_id <= 9
			and r.score[0] + r.score[1] == r.round_id and r.score[r.winner] == Tuning.ROUND_LIMIT)
		spec.rounds = r.history
		if game.demolition:
			spec.activations = game.demolition.activations
			spec.disarms = game.demolition.disarms
			spec.handoffs = game.director.handoffs
			spec.expired_tasks = game.director.expired_tasks
			spec.rotations = game.director.rotations
		elif game.hostage:
			spec.rescues = game.hostage.rescues
	else:
		valid_result = (Array(result.score) == kills and game.tdm.pending.is_empty()
			and game.tick <= Tuning.GAME_TICKS and (game.tick == Tuning.GAME_TICKS
			or result.score[0] >= Tuning.SCORE_LIMIT or result.score[1] >= Tuning.SCORE_LIMIT))
	spec.merge({"score": Array(result.score), "winner": result.winner, "reason": result.reason_text(),
		"kills": kills, "tick": game.tick, "signals": signals, "repaths": repaths, "replans": replans,
		"expanded": game.spawns.fallback_count, "recovery": game.recovery_count, "players": game.actors.size()})
	spec.ok = (roster_ok and valid_result and game.phase == MatchController.Phase.RESULTS
		and signals == 1 and main.results != null and game.recovery_count == 0)
	if not spec.ok:
		spec.error = "Invalid roster, clock, recovery, score or completion"
	main.show_menu()
	await frames(3)
	return spec
