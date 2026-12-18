extends SceneTree

# Isolate numeric key selection at the sniper reload boundary from combat
# and respawns. Exercise the actual PCK, InputMap, controller and loadout.
var main: Node
var game: MatchController
var checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _key(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = down
		root.push_input(event)


func _run() -> void:
	main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	main.prefs.data.primary = Weapons.Kind.SNIPER
	main.start_match(Tuning.T, true, 42001)
	game = main.arena
	game.ready_left = 1
	for i in 5:
		await physics_frame
	if game.phase != MatchController.Phase.PLAYING:
		main._quit(2)
		return
	for offset in [-2, -1, 0, 1, 2]:
		for phase in 8:
			if not await _sequence(offset, phase):
				printerr("Unexpected switch at tick ", game.tick, " offset ", offset, " phase ", phase)
				main._quit(1)
				return
			checks += 1
	print("SWITCH ", JSON.stringify({"game": ProjectSettings.get_setting("application/config/version"),
		"steps": game.tick, "checks": checks, "offsets": [-2, -1, 0, 1, 2],
		"platform": OS.get_name(), "cap": roundi(1.0 / game.get_process_delta_time())}))
	main._quit(0)


func _sequence(offset: int, phase: int) -> bool:
	var actor := game.player
	actor.spawn(Vector3(0, 0.001, 8), 0)
	game.clear_input()
	for step in 2 + phase:
		await physics_frame
	var gear := actor.weapon
	if gear.kind != Weapons.Kind.SNIPER or gear.ammo != 5 or gear.reserve != 15:
		return false
	# Press and release in a single step so the input queue must hold it.
	for down in [true, false]:
		var fire := InputEventMouseButton.new()
		fire.button_index = MOUSE_BUTTON_LEFT
		fire.pressed = down
		root.push_input(fire)
	await physics_frame
	if gear.ammo != 4:
		return false
	_key(KEY_R)
	await physics_frame
	if gear.reload_left != Weapons.RELOAD[Weapons.Kind.SNIPER]:
		return false
	for step in Weapons.RELOAD[Weapons.Kind.SNIPER] + offset:
		await physics_frame
	_key(KEY_2)
	await physics_frame
	if gear.kind != Weapons.Kind.PISTOL or gear.ammo != 12 or gear.reload_left:
		return false
	for step in Weapons.DRAW[Weapons.Kind.PISTOL]:
		await physics_frame
	if gear.busy():
		return false
	_key(KEY_1)
	await physics_frame
	if gear.kind != Weapons.Kind.SNIPER or gear.ammo != (5 if offset >= 0 else 4):
		return false
	return gear.reserve + gear.ammo == 19 and actor.hp == 100
