extends SceneTree

# Scripted marks for inspecting the real game animation, hits, UI and audio.
# Disable bot decisions. Do not feed these scenes into performance results.
const LENGTH := [583, 289, 410, 333]
const FIRST := Vector3(48.3, 1.624, 36.5)
const SECOND := Vector3(44.4, 1.14, 41.15)
const GUARD := Vector3(69.8, 1.46, 64.62)
const LONG := Vector3(67.85, 1.624, 27.5)
var main: Node
var game: MatchController
var take := 0
var extra := ActorCommand.new()
var cues := {}
var max_recoil := 0.0
var last_ammo := -1
var last_kind := -1
# Use identical inputs for the 0.9.0 comparison. Its rifle has a single
# damage value and its scoreboard has no head counters.
var original: bool = ProjectSettings.get_setting("application/config/version") == "0.9.0"


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--take="):
			take = int(arg.get_slice("=", 1))
	if take < 0 or take >= LENGTH.size():
		quit(2)
		return
	_run.call_deferred()


func _stand(id: int, p: Vector3, yaw: float) -> void:
	game.actors[id].spawn(Vector3(p.x, 0.002, p.z), yaw)


func _run() -> void:
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	main.prefs.data.mode = Tuning.DEMOLITION
	main.prefs.data.quality = Preferences.Quality.HIGH
	main.prefs.data.auto_scale = false
	main.prefs.data.scale = 1.0
	main.prefs.data.primary = Weapons.Kind.SNIPER if take == 3 else Weapons.Kind.RIFLE
	main.prefs.apply(root, false)
	main.start_match(Tuning.T if take == 2 else Tuning.CT, false, 42001)
	game = main.arena
	while game.phase == MatchController.Phase.LOADING:
		await physics_frame
	game._controllers.clear()
	game.pilot = drive
	match take:
		0:
			_stand(0, Vector3(34.0, 0, 38.3), -PI * 0.5)
			_stand(1, Vector3(37.4, 0, 35.65), -PI * 0.5)
			_stand(5, FIRST, 1.72)
			_stand(6, SECOND, 1.24)
		1:
			_stand(0, Vector3(44.3, 0, 47.0), 0.0)
			_stand(1, Vector3(46.6, 0, 46.4), 0.0)
			game.set_process(false)
			if game.camera:
				main.hud.hide()
				game.equipment.hide()
				game.camera.fov = 31.0
				game.actors[1].physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		2:
			_stand(0, Vector3(61.85, 0, 68.2), -0.66)
			_stand(5, GUARD, 1.64)
		3:
			_stand(0, Vector3(59.85, 0, 8.48), -PI * 0.5)
			_stand(5, LONG, 0.0)
	game.controls.reset(game.player.yaw)
	game.ready_left = 1
	await physics_frame
	print("BEGIN take=", take, " frame=", Engine.get_frames_drawn())
	var gear := game.player.weapon
	for frame in LENGTH[take]:
		await physics_frame
		if game.tick != frame + 1:
			printerr("Unexpected tick ", game.tick, " expected ", frame + 1)
			main._quit(3)
			return
		max_recoil = maxf(max_recoil, rad_to_deg(gear.recoil.y))
		if gear.cue:
			cues[gear.cue] = cues.get(gear.cue, 0) + 1
		if gear.kind != last_kind or gear.ammo != last_ammo or (take == 1 and frame % 60 == 0):
			print("ACTION tick=", game.tick, " weapon=", Weapons.CODES[gear.kind],
				" magazine=", gear.ammo, " reserve=", gear.reserve,
				" contacts=", game.rules.hits[0], " head=", _counter(&"head_hits"),
				" target_hp=", game.actors[5].hp, "/", game.actors[6].hp,
				" ally=", game.actors[1].position)
			last_kind = gear.kind
			last_ammo = gear.ammo
	var ok := _check(gear)
	print("END take=", take, " frame=", Engine.get_frames_drawn(), " tick=", game.tick,
		" contacts=", game.rules.hits[0], " head_kills=", _counter(&"headshots"),
		" recoil_peak_degrees=", max_recoil, " cues=", cues, " valid=", ok)
	main._quit(0 if ok else 4)


func _counter(field: StringName) -> int:
	return 0 if original else game.rules.get(field)[0]


func _check(gear: Loadout) -> bool:
	if game.recovery_count != 0:
		return false
	if take == 1:
		var ally := game.actors[1]
		return ally.position.z < 36.0 and ally.position.x > 48.0 and ally.crouched
	if max_recoil <= 0:
		return false
	var expected_hp := 75 if original and take == 0 else 0
	if game.actors[5].hp != expected_hp:
		return false
	if take == 0:
		var hit := game.rules.hits[0] == 4 if original else _counter(&"headshots") >= 1
		return hit and game.actors[6].hp == 0 and gear.kind == Weapons.Kind.KNIFE \
			and gear.magazines[0] == 30 and gear.reserves[0] == 89 and gear.magazines[2] == 12 \
			and gear.reserves[2] == 45 and cues.get(Loadout.Cue.SLASH, 0) == 1
	if take == 2:
		return game.demolition.site == 1 and game.demolition.activated_by == 0 and game.rules.hits[0] > 0
	var counted := game.rules.hits[0] == 1 if original else _counter(&"headshots") == 1
	return counted and gear.ammo == 4 and gear.reserve == 15


func drive(match_game: MatchController) -> ActorCommand:
	var cmd := game.controls.command
	cmd.clear()
	var t := match_game.tick
	var eye := game.player.eye()
	match take:
		0:
			extra.yaw = -PI * 0.5
			extra.move = Vector3.RIGHT if t <= 77 else Vector3.ZERO
			game._move(game.actors[1], extra, 1.0 / Tuning.HZ)
			if t <= 33:
				cmd.move = Vector3.RIGHT
			var at := Vector3(51.0, 1.29, 39.24).lerp(FIRST, smoothstep(18.0, 68.0, t))
			at = at.lerp(SECOND, smoothstep(213.0, 303.0, t))
			at = at.lerp(Vector3(48.5, 1.26, 39.0), smoothstep(425.0, 520.0, t))
			cmd.face(at - eye)
			cmd.focus = (t >= 55 and t < 115) or (t >= 302 and t < 396)
			cmd.reload_weapon = t == 128 or t == 402
			if t == 262:
				cmd.slot = Weapons.Slot.SIDEARM
			if t == 495:
				cmd.slot = Weapons.Slot.BLADE
			if t >= 507:
				cmd.move = Vector3.RIGHT
			cmd.trigger = t in [81, 328, 351, 375, 539]
			cmd.fire = cmd.trigger
		1:
			_track(t)
		2:
			if t <= 45:
				cmd.move = Vector3(2.6, 0.0, -3.2).normalized()
			var at := Vector3(66, 1.0, 63).lerp(GUARD, smoothstep(15.0, 70.0, t))
			at.y -= 0.64 * (smoothstep(75.0, 91.0, t) - smoothstep(300.0, 323.0, t))
			cmd.face(at - eye)
			cmd.crouch = t >= 82 and t <= 315
			cmd.interact = t >= 105 and t <= 286
			cmd.focus = t >= 330 and t < 391
			cmd.trigger = t == 349
			cmd.fire = t >= 349 and t <= 378
		3:
			if t <= 90:
				cmd.move = Vector3.RIGHT
			var slope := Vector3(1, 0.12 - 0.16 * smoothstep(37.0, 69.0, t), 0)
			cmd.face(slope.lerp((LONG - eye).normalized(), smoothstep(68.0, 144.0, t)))
			cmd.focus = t >= 152 and t <= 211
			cmd.trigger = t == 191
			cmd.fire = cmd.trigger
	return cmd


func _track(t: int) -> void:
	var pawn := game.actors[1]
	extra.clear()
	extra.move = Vector3.FORWARD if t <= 164 else (Vector3.RIGHT if t <= 218 else Vector3.ZERO)
	extra.walk = t <= 94 or t > 164
	extra.focus = t >= 165
	extra.crouch = t >= 241
	extra.yaw = -0.39 * smoothstep(152.0, 204.0, t)
	game._move(pawn, extra, 1.0 / Tuning.HZ)
	if game.camera:
		var height := 0.94 - 0.28 * smoothstep(237.0, 268.0, t)
		var center := pawn.position + Vector3(0, height, -0.17)
		var angle := lerpf(1.87, 0.73, smoothstep(0, 278, t))
		var offset := Vector3(0.0, 0.17, -3.92).rotated(Vector3.UP, angle)
		game.camera.global_position = center + offset
		game.camera.look_at(center)
