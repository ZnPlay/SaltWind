extends SceneTree

# First round aimed through the standing head centre, without tracking error.
# 'raise' ticks count ADS input through the shot, 'brake' ticks count zero
# movement after full movement spread with the sight already raised.
const N := 256
const FIRST := 98143
var shooter := SaltActor.new()
var target := SaltActor.new()
var out: FileAccess
var samples := 0
var errors := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or DisplayServer.get_name() != "headless":
		printerr("Pass a CSV output path after -- in headless mode.")
		quit(2)
		return
	out = FileAccess.open(args[0], FileAccess.WRITE)
	if not out:
		printerr(error_string(FileAccess.get_open_error()))
		quit(2)
		return
	out.store_line("weapon,metres,input,ticks,trials,cone_deg,first_head,first_body,miss")
	_run.call_deferred()


func _run() -> void:
	var yard := PracticeYard.new()
	root.add_child(yard)
	shooter.configure(0, Tuning.CT, "Shooter", false)
	target.configure(5, Tuning.T, "Target", false)
	yard.add_child(shooter)
	yard.add_child(target)
	shooter.spawn(Vector3(13, 0.002, 14), 0.0)
	for distance in [8, 16, 28]:
		target.spawn(shooter.position + Vector3.FORWARD * distance, PI)
		await physics_frame
		var direction := target.zones.head.global_position - shooter.eye()
		var check := shooter.trace(direction.normalized())
		if check.target != target or not check.headshot:
			printerr("Obstructed centre ray at ", distance, " m")
			errors += 1
			continue
		for weapon in 3:
			for ticks in 19:
				_trial(weapon, distance, direction, false, ticks)
			for ticks in 7:
				_trial(weapon, distance, direction, true, ticks)
			out.flush()
			await physics_frame
		print("Checked ", distance, " m at ", samples, " shots")
	out.close()
	yard.free()
	print("Shots ", samples, " errors ", errors)
	quit(1 if errors or samples != 3 * 3 * 26 * N else 0)


func _trial(kind: int, distance: int, direction: Vector3, braking: bool, ticks: int) -> void:
	var cmd := ActorCommand.new()
	cmd.face(direction)
	var gear := shooter.weapon
	var head := 0
	var body := 0
	var speed := 1.0 if braking else 0.0
	gear.primary = mini(kind, Weapons.Kind.SNIPER) as Weapons.Kind
	for i in N:
		gear.reset(FIRST + i)
		if kind == Weapons.Kind.PISTOL:
			gear.draw(Weapons.Slot.SIDEARM)
		cmd.focus = braking
		cmd.fire = false
		cmd.trigger = false
		# Start with the weapon drawn and either fully up or fully down.
		for step in 36:
			gear.advance(cmd, speed, false, true)
		cmd.focus = braking or ticks > 0
		for step in range(1, ticks):
			gear.advance(cmd, 0.0, false, true)
		cmd.fire = true
		cmd.trigger = true
		if not gear.advance(cmd, speed if ticks == 0 else 0.0, false, true) or gear.kind != kind:
			errors += 1
			continue
		samples += 1
		var hit := shooter.trace(gear.shot_direction)
		if hit.target == target:
			if hit.headshot:
				head += 1
			else:
				body += 1
	out.store_csv_line(PackedStringArray([Weapons.CODES[kind], distance, "brake" if braking else "raise",
		ticks, N, "%.5f" % gear.spread, head, body, N - head - body]))
