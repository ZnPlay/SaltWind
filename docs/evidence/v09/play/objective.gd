extends SceneTree

# Diagnostic only. This driver loads the unmodified player PCK in a Godot 4.8 editor.
# The requested keys are sent by another process through the real window.
var main
var game: MatchController
var ct := false
var first := 0
var hold := -1
var state := 0
var key_down := false
var marker := "T"
var passed := false


func _initialize() -> void:
	boot.call_deferred()


func boot() -> void:
	main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	ct = OS.get_cmdline_user_args().has("--ct")
	marker = "CT" if ct else "T"
	main.prefs.data.mode = Tuning.DEMOLITION
	main.prefs.data.difficulty = 1
	main.start_match(Tuning.CT if ct else Tuning.T, false, 42001)
	game = main.arena
	physics_frame.connect(watch)
	while game.phase == MatchController.Phase.LOADING:
		await physics_frame
	game.player.spawn(Vector3(64.46, 0.02, 65) if ct else Vector3(66.54, 0.02, 14), 0.0)
	game.controls.reset(0.0)
	if ct:
		game.demolition._activate(5, 1, 0)
	print(
		"CASE ",
		marker,
		" actors=",
		game.actors.size(),
		" bots=",
		game.bots.size(),
		" initial_site=",
		game.demolition.site
	)
	while game.phase == MatchController.Phase.READY:
		await physics_frame
	print("SEND ADS")
	while true:
		await process_frame
		if passed:
			break
		if game.controls.aim == 1.0 and state == 0:
			state = 1
			print(
				"CENTERED fov=",
				game.camera.fov,
				" equipment=",
				game.equipment.visible,
				" tick=",
				game.tick
			)
		if state == 2 and game.controls.aim == 0.0:
			state = 3
			print("CLOSED fov=", game.camera.fov, " tick=", game.tick)
	var end_tick := game.tick
	print(
		"COMPLETE ",
		marker,
		" zone=",
		game.demolition.site,
		" actor=",
		game.demolition.disarmed_by if ct else game.demolition.activated_by,
		" tick=",
		end_tick,
		" reason=",
		game.demolition.reason_text()
	)
	for n in 16:
		await process_frame
	main.show_menu()
	main.queue_free()
	await process_frame
	await process_frame
	quit(0)


func watch() -> void:
	if not game or passed or game.tick < 1:
		return
	var r := game.demolition
	var n: int = r.progress[0]
	if n > 0 and not key_down:
		key_down = true
		hold = game.tick - n
		print("HOLD ", marker, " tick=", game.tick, " offset=", hold, " duration=", r.duration())
		if state == 1:
			state = 2
	var done := r.disarmed_by == 0 if ct else r.activated_by == 0
	if done:
		var duration := 300 if ct else 180
		var ok: bool = game.player.crouched and game.tick - hold == duration and first > 0 and state >= 3
		ok = ok and game.controls.aim == 0.0 and game.actors.size() == 10 and game.bots.size() == 9
		ok = (
			ok
			and (
				(ct and r.site == 1 and r.winner == Tuning.CT and r.disarmed_by == 0)
				or (
					not ct
					and r.site == 0
					and r.activated_by == 0
					and r.deadline - game.tick == 2100
				)
			)
		)
		print(
			"RESULT ",
			marker,
			" ticks=",
			game.tick - hold,
			" reset_after=",
			first,
			" site=",
			r.site,
			" left=",
			r.deadline - game.tick,
			" crouched=",
			game.player.crouched,
			" valid=",
			ok
		)
		if not ok:
			quit(5)
		passed = true
	elif n == 0 and key_down:
		first = game.tick - 1 - hold
		key_down = false
		print("RELEASE reset=", n, " held_before=", first, " tick=", game.tick)
	elif game.tick >= 600 or game.player.hp == 0 or r.winner >= 0:
		print("CASE FAILED tick=", game.tick, " hp=", game.player.hp, " aim=", game.controls.aim)
		quit(6)
