extends SceneTree

# After the last primary round, measure the time to inflict 100 more damage.
# The target stays exposed. The shooter is stationary and never corrects recoil.
const START_SEED := 98143
const SAMPLES := 256
const CASES := ["draw", "draw_ads", "cancel_ads", "reload_ads"]
const INTERRUPT := 30
var shooter := SaltActor.new()
var target := SaltActor.new()
var cmd := ActorCommand.new()
var out: FileAccess
var trials := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or DisplayServer.get_name() != "headless" or Engine.physics_ticks_per_second != 60:
		printerr("Run with --headless --fixed-fps 60 and one output CSV path after --")
		quit(2)
		return
	out = FileAccess.open(args[0], FileAccess.WRITE)
	if not out:
		printerr(error_string(FileAccess.get_open_error()))
		quit(2)
		return
	out.store_line("primary,metres,aim,action,first_tick,interval,trials,first_head,first_body,lethal_1,lethal_2,lethal_3,lethal_4")
	_run.call_deferred()


func _run() -> void:
	var yard := PracticeYard.new()
	root.add_child(yard)
	shooter.configure(0, Tuning.CT, "Shooter", false)
	target.configure(5, Tuning.T, "Target", false)
	yard.add_child(shooter)
	yard.add_child(target)
	shooter.spawn(Vector3(13, 0.002, 14), 0.0)
	for distance: int in [8, 16, 28]:
		target.spawn(shooter.position + Vector3.FORWARD * distance, PI)
		await physics_frame
		for head: bool in [false, true]:
			var point := target.zones.head.global_position if head else target.position + Vector3.UP * 1.24
			var direction := point - shooter.eye()
			var direct := shooter.trace(direction.normalized())
			if direct.target != target or direct.headshot != head:
				printerr("Obstructed centre ray at ", distance, " m")
				yard.free()
				quit(1)
				return
			for primary: int in [Weapons.Kind.RIFLE, Weapons.Kind.SNIPER]:
				for action: String in CASES:
					if not _sample(primary, distance, head, direction, action):
						printerr("Invalid shot or magazine state: ", primary, " ", distance, " ", head, " ", action)
						yard.free()
						quit(1)
						return
				out.flush()
				await physics_frame
		print(distance, " m, trials=", trials)
	out.close()
	yard.free()
	quit(0 if trials == 48 * SAMPLES else 1)


func _sample(primary: int, distance: int, head: bool, direction: Vector3, action: String) -> bool:
	var gear := shooter.weapon
	gear.primary = primary as Weapons.Kind
	var reload_primary := action == "reload_ads"
	var interrupt := action == "cancel_ads"
	var kind := primary if reload_primary else Weapons.Kind.PISTOL
	var interval: int = Weapons.INTERVAL[kind]
	# Step 0 is the last primary shot. On the first step the action starts.
	# On the last draw/reload step it is already possible to raise the sights.
	var first: int = 1 + (Weapons.RELOAD[primary] if reload_primary else Weapons.DRAW[kind])
	if interrupt:
		first += INTERRUPT
	if action != "draw":
		first += ceili(Weapons.RAISE_TIME[kind] * Tuning.HZ) - 1
	var heads := 0
	var bodies := 0
	var lethal := [0, 0, 0, 0]
	for i in SAMPLES:
		gear.reset(START_SEED + i)
		gear.magazines[primary] = 1
		cmd.clear()
		cmd.focus = true
		cmd.face(direction)
		for t in 18:
			gear.advance(cmd, 0.0, false, true)
		cmd.fire = true
		cmd.trigger = true
		if not gear.advance(cmd, 0.0, false, true) or gear.ammo != 0:
			return false
		var damage := 0
		var fired := 0
		for tick in range(1, first + 3 * interval + 1):
			cmd.clear()
			cmd.focus = true
			cmd.reload_weapon = tick == 1 and (reload_primary or interrupt)
			if not reload_primary and tick == (1 + INTERRUPT if interrupt else 1):
				if interrupt and gear.reload_left <= 0:
					return false
				cmd.slot = Weapons.Slot.SIDEARM
			cmd.trigger = tick == first + fired * interval
			cmd.fire = cmd.trigger
			var shot := gear.advance(cmd, 0.0, false, true)
			if shot != cmd.trigger:
				return false
			if not shot:
				continue
			if gear.kind != kind or gear.ammo != Weapons.CAPACITY[kind] - fired - 1:
				return false
			var hit := shooter.trace(gear.shot_direction)
			if hit.target == target:
				if fired == 0:
					heads += int(hit.headshot)
					bodies += int(not hit.headshot)
				damage += int(hit.damage)
			if damage >= Tuning.HP:
				lethal[fired] += 1
				break
			fired += 1
		var reserve_used: int = Weapons.CAPACITY[primary] if reload_primary else 0
		if gear.reserves[primary] != Weapons.RESERVE[primary] - reserve_used:
			return false
		if not reload_primary and gear.magazines[primary] != 0:
			return false
		trials += 1
	out.store_csv_line(PackedStringArray([Weapons.CODES[primary], distance, "head" if head else "chest",
		action, first, interval, SAMPLES, heads, bodies] + lethal))
	return true
