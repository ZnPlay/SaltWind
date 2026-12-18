extends SceneTree

# Test-only demolition comparison. Keep shooting skill, spawn order, map and
# seed fixed. Swap the side with advanced orders, or use the same order
# system for both teams to isolate changes against an identical opponent.
const Matches := preload("res://tests/matches.gd")
const FIRST := 46001
const NEITHER := -1
const BOTH := 2
var main: Node
var advanced: int
var prepared := false
var level: int


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if DisplayServer.get_name() != "headless" or Engine.physics_ticks_per_second != 60 \
			or args.size() not in [2, 3] or args[0] not in ["2", "3"] or int(args[1]) <= 0 \
			or (args.size() == 3 and args[2] != "controls"):
		printerr("Use --headless --fixed-fps 60 --script <path>/squad_pairs.gd -- LEVEL PAIRS [controls]")
		quit(2)
		return
	level = int(args[0])
	var controls := args.size() == 3
	var configurations := [NEITHER, BOTH] if controls else [Tuning.CT, Tuning.T]
	var suite := Matches.new()
	suite.tree = self
	main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	main.prefs.data.primary = Weapons.Kind.RIFLE
	print("SIGNATURE ", suite._signature())
	physics_frame.connect(_prepare)
	for n in range(FIRST, FIRST + int(args[1])):
		for side in configurations:
			advanced = side
			prepared = false
			var row: Dictionary = await suite._play(main, {"group": "pair",
				"mode": Tuning.DEMOLITION, "side": Tuning.CT, "seed": n, "levels": [level, level]})
			row.group = "controls" if controls else "squads"
			row.advanced = advanced
			row.ok = row.ok and prepared and (_enabled(Tuning.CT) or row.rotations == 0)
			print("MATCH ", JSON.stringify(row))
			if not row.ok:
				quit(1)
				return
	physics_frame.disconnect(_prepare)
	main.queue_free()
	await process_frame
	quit(0)


func _enabled(team: int) -> bool:
	return advanced == BOTH or advanced == team


func _prepare() -> void:
	if prepared:
		return
	var game: MatchController = main.arena
	if not is_instance_valid(game) or game.phase != MatchController.Phase.READY:
		return
	var director := game.director
	if game.tick != 0 or game._controllers.size() != 10 or director.reserve == null:
		printerr("Missing opening assignment before the first tick")
		quit(1)
		return
	# Keep the same director, operator and hidden site. Never reset the
	# route of a squad that already has the intended orders.
	for team in [Tuning.CT, Tuning.T]:
		if _enabled(team):
			continue
		if team == Tuning.CT:
			director.reserve = null
		for bot: BotController in director.squads[team]:
			bot.radio = null
			bot.navigator.stop()
		director._position_team(team)
	for bot in game._controllers:
		if bot.brain.level != level or (bot.radio != null) != _enabled(bot.actor.team) \
				or not bot.post.is_finite() or not bot.navigator.goal.is_finite():
			printerr("Incorrect squad or weapon difficulty")
			quit(1)
			return
	prepared = true
