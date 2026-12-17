extends SceneTree

# Fixed, staged weapon and cover checks. The pilot supplies commands to the
# regular player. The other actors use rehearsed movements instead of bot AI.
# Capture with --write-movie, --fixed-fps 60 and -- --take=0, 1 or 2.
# This script is outside the game. Never use the recording to measure FPS.
const LENGTH := [675, 438, 436]
const TARGET := Vector3(48.3, 1.20, 36.5)
const SECOND := Vector3(44.4, 1.20, 41.15)
const LONG := Vector3(67.85, 1.22, 27.5)
const GUARD := Vector3(69.8, 1.44, 64.62)
var main: Node
var game: MatchController
var take := 0
var rise := 0.0
var peak := 0.0
var last_ammo := -1
var last_kind := -1
var cue_counts := {}
var extra := ActorCommand.new()


func _initialize() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--take="):
			take = argument.get_slice("=", 1).to_int()
	if take < 0 or take >= LENGTH.size():
		quit(2)
		return
	_run.call_deferred()


func _stand(id: int, point: Vector3, angle: float) -> void:
	game.actors[id].spawn(Vector3(point.x, 0.002, point.z), angle)


func _run() -> void:
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	main.prefs.data.mode = Tuning.DEMOLITION
	main.prefs.data.quality = Preferences.Quality.HIGH
	main.prefs.data.primary = Weapons.Kind.SNIPER if take == 1 else Weapons.Kind.RIFLE
	main.prefs.apply_scale(root)
	main.start_match(Tuning.T if take == 2 else Tuning.CT, false, 42001)
	game = main.arena
	while game.phase == MatchController.Phase.LOADING:
		await physics_frame
	game._controllers.clear()
	game.pilot = drive
	match take:
		0:
			_stand(0, Vector3(34, 0, 38.3), -PI * 0.5)
			_stand(1, Vector3(37.4, 0, 35.65), -PI * 0.5)
			_stand(5, TARGET, 1.72)
			_stand(6, SECOND, 1.24)
		1:
			_stand(0, Vector3(59.85, 0, 8.48), -PI * 0.5)
			_stand(5, LONG, 0.0)
		2:
			_stand(0, Vector3(61.85, 0, 68.2), -0.66)
			_stand(5, GUARD, 1.64)
	game.controls.reset(game.player.yaw)
	game.ready_left = 1
	# Let the ready phase end and physics interpolation settle at each mark.
	await physics_frame
	print("BEGIN take=", take, " frame=", Engine.get_frames_drawn())
	var gear := game.player.weapon
	for frame in LENGTH[take]:
		await physics_frame
		if game.tick != frame + 1:
			printerr("Unexpected tick ", game.tick, " expected ", frame + 1)
			main._quit(3)
			return
		rise = maxf(rise, game.player.position.y)
		peak = maxf(peak, rad_to_deg(gear.recoil.y))
		if gear.cue:
			cue_counts[gear.cue] = cue_counts.get(gear.cue, 0) + 1
		if gear.kind != last_kind or gear.ammo != last_ammo:
			print("ACTION tick=", game.tick, " pos=", game.player.position, " weapon=",
				Weapons.CODES[gear.kind], " magazine=", gear.ammo, " reserve=", gear.reserve,
				" contacts=", game.rules.hits[0], " target_hp=", game.actors[5].hp, "/", game.actors[6].hp)
			last_ammo = gear.ammo
			last_kind = gear.kind
	var ok := game.recovery_count == 0 and game.actors[5].hp == 0 and peak > 0.0
	match take:
		0:
			ok = ok and game.actors[6].hp == 0 and gear.kind == Weapons.Kind.KNIFE
			ok = ok and gear.magazines[0] == 30 and gear.reserves[0] == 80
			ok = ok and gear.magazines[2] == 12 and gear.reserves[2] == 45
			ok = ok and cue_counts.get(Loadout.Cue.SLASH, 0) == 1
		1:
			ok = ok and rise >= 1.68 and gear.ammo == 5 and gear.reserve == 14
		2:
			ok = ok and game.demolition.site == 1 and game.demolition.activated_by == 0
	print("END take=", take, " frame=", Engine.get_frames_drawn(), " tick=", game.tick,
		" shots_or_swings=", game.rules.pulses[0], " contacts=", game.rules.hits[0],
		" peak_pitch_degrees=", peak, " highest_floor=", rise, " handling_cues=", cue_counts, " valid=", ok)
	main._quit(0 if ok else 4)


func drive(match_game: MatchController) -> ActorCommand:
	var cmd := game.controls.command
	cmd.clear()
	var t := match_game.tick
	var eye := game.player.eye()
	match take:
		0:
			extra.yaw = -PI * 0.5
			extra.move = Vector3.RIGHT if t <= 84 else Vector3.ZERO
			game.actors[1].simulate(extra, 1.0 / Tuning.HZ)
			if t <= 33:
				cmd.move = Vector3.RIGHT
			var at := Vector3(51.0, 1.27, 39.24).lerp(TARGET, smoothstep(104.0, 137.0, t))
			at = at.lerp(SECOND, smoothstep(272.0, 367.0, t))
			at = at.lerp(Vector3(48.5, 1.26, 39.0), smoothstep(541.0, 620.0, t))
			cmd.face(at - eye)
			cmd.focus = (t >= 132 and t < 195) or (t >= 378 and t < 474)
			cmd.reload_weapon = t == 203 or t == 482
			if t == 342:
				cmd.slot = Weapons.Slot.SIDEARM
			if t == 588:
				cmd.slot = Weapons.Slot.BLADE
			if t >= 604:
				cmd.move = Vector3.RIGHT
			cmd.trigger = t in [63, 152, 402, 429, 456, 632]
			cmd.fire = cmd.trigger or (t > 63 and t < 104) or (t > 152 and t < 181)
		1:
			if t <= 90:
				cmd.move = Vector3.RIGHT
			var slope := Vector3(1, 0.12 - 0.16 * smoothstep(37.0, 69.0, t), 0)
			cmd.face(slope.lerp((LONG - eye).normalized(), smoothstep(68.0, 144.0, t)))
			cmd.focus = t >= 152 and t <= 241
			cmd.trigger = t == 190
			cmd.fire = cmd.trigger
			cmd.reload_weapon = t == 260
		2:
			if t <= 45:
				cmd.move = Vector3(2.6, 0.0, -3.2).normalized()
			var at := Vector3(66, 1.0, 63).lerp(GUARD, smoothstep(15.0, 70.0, t))
			at.y -= 0.64 * (smoothstep(75.0, 91.0, t) - smoothstep(306.0, 330.0, t))
			cmd.face(at - eye)
			cmd.crouch = t >= 82 and t <= 317
			cmd.interact = t >= 111 and t <= 292
			cmd.focus = t >= 333 and t < 403
			cmd.trigger = t == 360
			cmd.fire = t >= 360 and t <= 389
	return cmd
