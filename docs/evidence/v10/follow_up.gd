extends SceneTree

# After a real volley, tap once and release. Use the game's command,
# cooldown, recoil, spread and ray query. Do not damage or move the target.
const FIRST := 98143
const N := 256
const RANGE_M := 28
var shooter := SaltActor.new()
var target := SaltActor.new()
var command := ActorCommand.new()
var out: FileAccess
var sequences := 0
var failures := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or DisplayServer.get_name() != "headless":
		printerr("Run headless and pass one output CSV path after --")
		quit(2)
		return
	out = FileAccess.open(args[0], FileAccess.WRITE)
	if not out:
		printerr(error_string(FileAccess.get_open_error()))
		quit(2)
		return
	out.store_line("weapon,volley,tap_tick,fire_tick,tries,head,body,miss,no_shot")
	_run.call_deferred()


func _run() -> void:
	var yard := PracticeYard.new()
	root.add_child(yard)
	shooter.configure(0, Tuning.CT, "Shooter", false)
	target.configure(5, Tuning.T, "Target", false)
	yard.add_child(shooter)
	yard.add_child(target)
	shooter.spawn(Vector3(13, 0.002, 14), 0.0)
	target.spawn(shooter.position + Vector3.FORWARD * RANGE_M, PI)
	await physics_frame
	var direction := target.zones.head.global_position - shooter.eye()
	command.face(direction)
	command.focus = true
	var ray := shooter.trace(direction.normalized())
	if ray.target != target or not ray.headshot:
		printerr("Obstructed centre ray")
		failures += 1
	else:
		for kind in 3:
			var interval: int = Weapons.INTERVAL[kind]
			var extra := 32 if kind == Weapons.Kind.RIFLE else 12
			for size: int in ([1, 3, 6] if kind == Weapons.Kind.RIFLE else [1]):
				for tap in range(interval - 7, interval + extra + 1):
					_series(kind, size, tap, interval)
				print(Weapons.CODES[kind], " volley=", size, " sequences=", sequences, " failures=", failures)
				out.flush()
				await physics_frame
	out.close()
	yard.free()
	quit(0 if sequences == 160 * N and not failures else 1)


func _series(kind: int, size: int, tap: int, interval: int) -> void:
	var gear := shooter.weapon
	gear.primary = mini(kind, Weapons.Kind.SNIPER) as Weapons.Kind
	var head := 0
	var body := 0
	var emitted := 0
	var fire_tick := -1
	for i in N:
		gear.reset(FIRST + i)
		if kind == Weapons.Kind.PISTOL:
			gear.draw(Weapons.Slot.SIDEARM)
		for tick in range(-36, (size - 1) * interval + 1):
			command.fire = tick >= 0
			command.trigger = tick == 0
			var shot := gear.advance(command, 0.0, false, true)
			if shot != (tick >= 0 and tick % interval == 0):
				failures += 1
		var fired := 0
		# Observe through another complete cooldown to catch extra shots.
		for tick in range(1, maxi(interval, tap) + interval + 2):
			command.fire = tick == tap
			command.trigger = command.fire
			if not gear.advance(command, 0.0, false, true):
				continue
			if tick != maxi(interval, tap) or fired != 0:
				failures += 1
			fired = tick
			var hit := shooter.trace(gear.shot_direction)
			if hit.target == target:
				if hit.headshot:
					head += 1
				else:
					body += 1
		if i > 0 and fired != fire_tick:
			failures += 1
		fire_tick = fired
		emitted += int(fired > 0)
		if gear.ammo != Weapons.CAPACITY[kind] - size - int(fired > 0):
			failures += 1
		sequences += 1
	out.store_csv_line(PackedStringArray([Weapons.CODES[kind], size, tap, fire_tick, N,
		head, body, emitted - head - body, N - emitted]))
