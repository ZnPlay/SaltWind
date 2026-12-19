extends SceneTree

# Reproduce the rifle-to-pistol input sequence without enemy fire. Respawning
# must restore the rifle and starting ammunition, even after a cancelled reload.
var main: Node
var game: MatchController
var start: Vector3


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	main.prefs.data.primary = Weapons.Kind.RIFLE
	main.start_match(Tuning.CT, true, 42001)
	game = main.arena
	game.ready_left = 1
	for step in 5:
		await physics_frame
	if game.phase != MatchController.Phase.PLAYING:
		main._quit(2)
		return
	start = game.player.position
	var count := 0
	for offset in [-2, -1, 0, 1, 2]:
		for phase in 8:
			if not await _sequence(offset, phase):
				printerr("Unexpected rifle sequence at tick ", game.tick, " offset ", offset, " phase ", phase)
				main._quit(1)
				return
			count += 1
	print("RIFLE ", JSON.stringify({"game": ProjectSettings.get_setting("application/config/version"),
		"steps": game.tick, "checks": count, "offsets": [-2, -1, 0, 1, 2],
		"platform": OS.get_name(), "cap": roundi(1.0 / game.get_process_delta_time())}))
	main._quit(0)


func _key(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = down
		root.push_input(event)


func _click(button: MouseButton) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = button
		event.pressed = down
		root.push_input(event)


func _sequence(offset: int, phase: int) -> bool:
	var actor := game.player
	var gear := actor.weapon
	game.clear_input()
	for step in 2 + phase:
		await physics_frame
	if gear.kind != Weapons.Kind.RIFLE or gear.ammo != 30 or gear.reserve != 90:
		return false
	for shot in 3:
		_click(MOUSE_BUTTON_LEFT)
		for step in Weapons.INTERVAL[Weapons.Kind.RIFLE]:
			await physics_frame
	if gear.ammo != 27:
		return false
	_key(KEY_R)
	await physics_frame
	if gear.reload_left != Weapons.RELOAD[Weapons.Kind.RIFLE]:
		return false
	for step in Weapons.RELOAD[Weapons.Kind.RIFLE] + offset:
		await physics_frame
	_key(KEY_2)
	await physics_frame
	if gear.kind != Weapons.Kind.PISTOL or gear.reload_left or gear.ammo != 12:
		return false
	for step in Weapons.DRAW[Weapons.Kind.PISTOL]:
		await physics_frame
	_click(MOUSE_BUTTON_LEFT)
	await physics_frame
	_key(KEY_R)
	await physics_frame
	if gear.ammo != 11 or not gear.reload_left:
		return false
	_key(KEY_3)
	await physics_frame
	if gear.kind != Weapons.Kind.KNIFE or gear.reload_left:
		return false
	for step in Weapons.DRAW[Weapons.Kind.KNIFE]:
		await physics_frame
	_click(MOUSE_BUTTON_WHEEL_UP)
	await physics_frame
	if gear.kind != Weapons.Kind.PISTOL or gear.ammo != 11 or gear.reserve != 48:
		return false
	_key(KEY_1)
	await physics_frame
	if gear.kind != Weapons.Kind.RIFLE or gear.ammo != (30 if offset >= 0 else 27):
		return false
	if gear.ammo + gear.reserve != 117:
		return false
	actor.spawn(start, 0.0, true)
	return gear.kind == Weapons.Kind.RIFLE and gear.ammo == 30 and gear.reserve == 90 \
		and gear.magazines[Weapons.Kind.PISTOL] == 12 and not gear.busy() and actor.hp == 100
