extends SceneTree

# Independently seeded same-level matches. Use the normal ten-controller
# harness and swap the player slot across both teams for every seed.
const Matches = preload("res://tests/matches.gd")
const FIRST := 44001


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if DisplayServer.get_name() != "headless" or Engine.physics_ticks_per_second != 60 \
			or args.size() != 3:
		printerr("Use --headless --fixed-fps 60 --script <path>/peers.gd -- MODE LEVEL PAIRS")
		quit(2)
		return
	var mode := int(args[0])
	var level := int(args[1])
	var pairs := int(args[2])
	if mode not in [Tuning.TDM, Tuning.DEMOLITION] or level < 0 or level > 3 or pairs <= 0:
		quit(2)
		return
	var suite := Matches.new()
	suite.tree = self
	var main := (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	main.prefs.data.primary = Weapons.Kind.RIFLE
	print("SIGNATURE ", suite._signature())
	for n in range(FIRST, FIRST + pairs):
		for side in [Tuning.CT, Tuning.T]:
			var row: Dictionary = await suite._play(main, {
				"group": "pair", "mode": mode, "side": side, "seed": n, "levels": [level, level]})
			row.group = "peers"
			print("MATCH ", JSON.stringify(row))
			if not row.ok:
				quit(1)
				return
	main.queue_free()
	await process_frame
	quit(0)
