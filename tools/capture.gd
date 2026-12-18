extends SceneTree

# Reproducible art checks only. This tool never samples or reports frame times.
const OUT := "res://build/screens/"
var main: Node
var game: MatchController
var prefix: String
var failed := false


func _initialize() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("A window with a 3D renderer is required.")
		quit(2)
		return
	_run.call_deferred()


func _snap(label: String, settle := 3) -> void:
	for i in settle:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var path := OUT + prefix + "-" + label + ".png"
	var result := image.save_png(path)
	print("VIEW ", path, " ", image.get_size(), " ", error_string(result))
	failed = failed or result != OK


func _place(p: Vector3, yaw: float, pitch: float) -> void:
	game.player.spawn(p, yaw)
	game.controls.reset(yaw, pitch)
	# Physics is frozen for comparison. Invalidate the timed HUD label after teleporting.
	main.hud._cached_zone = ""


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var renderer := RenderingServer.get_current_rendering_method()
	prefix = renderer
	main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _snap("menu")
	main.show_settings()
	await _snap("settings")
	for i in 3:
		main.settings.draft.quality = i
		main.settings._build()
		await _snap("settings-" + Preferences.QUALITY_NAMES[i])
	main.settings._tab(1)
	await _snap("keys")
	main.settings.closed.emit()
	main.menu.show_setup()
	main.menu._mode(Tuning.DEMOLITION)
	await _snap("setup")
	main.menu._difficulty(Tuning.EXPERT)
	await _snap("expert")
	main.prefs.data.mode = Tuning.DEMOLITION
	main.start_match(Tuning.CT, false, 42001)
	game = main.arena
	for i in 900:
		await physics_frame
		if not is_instance_valid(game):
			quit(1)
			return
		if game.phase != MatchController.Phase.LOADING:
			break
	if game.phase != MatchController.Phase.READY:
		main._quit(3)
		return
	game.ready_left = 1
	await physics_frame
	game.set_physics_process(false)
	for quality in Preferences.QUALITY_NAMES.size():
		main.prefs.data.quality = quality
		main.prefs.apply_scale(root)
		game.apply_quality(quality)
		prefix = renderer + "-" + Preferences.QUALITY_NAMES[quality]
		game.player.weapon.primary = Weapons.Kind.RIFLE
		_place(Vector3(37, 0.002, 38), -1.519, 0.055)
		var command := ActorCommand.new()
		var ally := game.actors[1]
		var rival := game.actors[6]
		ally.spawn(Vector3(43.2, 0.001, 35.6), 1.79)
		rival.spawn(Vector3(43.6, 0.001, 42.1), 1.23)
		for i in 13:
			await physics_frame
			for actor in [ally, rival]:
				command.yaw = actor.yaw
				command.move = command.forward()
				actor.simulate(command, 1.0 / Tuning.HZ)
		main.hud.visible = false
		game.equipment.hide()
		await process_frame
		game.set_process(false)
		game.equipment.hide()
		await _snap("west")
		game.set_process(true)
		main.hud.visible = true
		await _snap("hip")
		game.controls.command.focus = true
		game.controls.advance_view(Weapons.RAISE_TIME[Weapons.Kind.RIFLE])
		await _snap("ads")
		if quality == Preferences.Quality.HIGH:
			await _equipment()
		game.player.weapon.primary = Weapons.Kind.RIFLE
		_place(Vector3(67.8, 0.002, 21.8), 0, 0.112)
		await _snap("A")
		_place(Vector3(63.2, 0.002, 56.3), PI, 0.09)
		await _snap("B")
		_place(Vector3(47.0, 0.002, 37.1), -1.98, -0.094)
		await _snap("well")
		main.hud.hide()
		game.equipment.hide()
		game.set_process(false)
		if quality == Preferences.Quality.HIGH:
			await _show_sites(ally, rival)
		await _details(ally, rival)
		game.set_process(true)
		main.hud.show()
	main._quit(1 if failed else 0)


func _equipment() -> void:
	var gear := game.player.weapon
	for kind in Weapons.Kind.size():
		gear.primary = Weapons.Kind.SNIPER if kind == Weapons.Kind.SNIPER else Weapons.Kind.RIFLE
		_place(Vector3(37, 0.002, 38), -1.519, 0.055)
		if kind >= Weapons.Kind.PISTOL:
			gear.draw(Weapons.Slot.SIDEARM if kind == Weapons.Kind.PISTOL else Weapons.Slot.BLADE)
			gear.draw_left = 0
			# Physics is paused. Refresh the cone for the selected slot before capturing.
			gear.advance(ActorCommand.new(), 0.0, false, true)
		var label: String = FieldView.FILES[kind]
		await _snap(label)
		if kind == Weapons.Kind.KNIFE:
			gear.delays[kind] = Weapons.INTERVAL[kind] - 9
			await _snap("slash")
			break
		game.controls.command.focus = true
		game.controls.advance_view(Weapons.RAISE_TIME[kind])
		await _snap(label + "-ads")
		game.controls.reset(-1.519, 0.055)
		gear.magazines[kind] = 0
		gear.reload_left = roundi(Weapons.RELOAD[kind] * 0.405)
		await _snap(label + "-reload")


func _show_sites(ally: SaltActor, rival: SaltActor) -> void:
	game.camera.fov = 60
	var views := [
		[Vector3(76.7, 6.2, 21.2), Vector3(68, 0.5, 13.4)],
		[Vector3(53.7, 6.1, 58.1), Vector3(63, 0.55, 65)],
	]
	for i in 2:
		var layout := game.market.layout
		var direction := 1 if i == 0 else -1
		ally.spawn(layout.terraces[i].center() + Vector3.RIGHT * direction * 1.8, PI if i == 0 else 0.0)
		rival.spawn(layout.zone_center(i) - Vector3.RIGHT * direction * 1.4, -PI * 0.5 * direction)
		var cmd := ActorCommand.new()
		cmd.crouch = true
		cmd.yaw = rival.yaw
		for n in 8:
			await physics_frame
			rival.simulate(cmd, 1.0 / Tuning.HZ)
		game.camera.position = views[i][0]
		game.camera.look_at(views[i][1])
		await _snap("site-" + layout.source.zones[i])


func _details(ally: SaltActor, rival: SaltActor) -> void:
	game.camera.position = Vector3(56.5, 1.65, 34.8)
	game.camera.rotation = Vector3(0.20, -1.42, 0)
	game.camera.fov = 38
	await _snap("upper")
	ally.spawn(Vector3(38.95, 0.001, 37.42), 1.85)
	rival.spawn(Vector3(38.95, 0.001, 38.60), 1.21)
	game.camera.position = Vector3(37, 1.19, 38)
	game.camera.rotation = Vector3(-0.11, -PI / 2, 0)
	game.camera.fov = 61
	await _snap("operators")
	ally.spawn(Vector3(43.2, 0.001, 35.6), 1.79)
	rival.spawn(Vector3(43.6, 0.001, 42.1), 1.23)
	game.camera.position = Vector3(37, 1.6, 38)
	game.camera.rotation = Vector3(0.055, -1.519, 0)
	game.camera.fov = Tuning.FOV
	var hero := game.player
	var gear := hero.weapon
	_place(Vector3(37, 0.002, 38), -1.519, 0.055)
	game.equipment.show()
	gear.reload_left = roundi(Weapons.RELOAD[0] * 0.75)
	game.equipment.update_view(hero, 0.0, 0.0)
	await _snap("magazine")
	gear.reload_left = 0
	game.equipment.update_view(hero, 0.0, 0.0, 0.162)
	await _snap("keypad")
	game.equipment.update_view(hero, 0.0, 0.0)
