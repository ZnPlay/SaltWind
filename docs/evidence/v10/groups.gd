extends SceneTree

# Standalone, fixed-input accuracy probe. Place a vertical 44 cm by 80 cm
# target 20 m in front of the uncorrected view axis. No aim assistance and
# no mouse movement. Uses the same magazine, burst timing and RNG as play.
const FIRST := 91311
const SAMPLES := 256
const DISTANCE := 20.0
const PROFILES := ["hip", "hold", "crouch", "run", "stop", "recover", "air", "burst"]
var gear := Loadout.new()
var error := false
var points: FileAccess


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() not in [1, 2] or (args.size() == 2 and args[0] == args[1]):
		printerr("Supply a summary CSV path and optionally a separate AR-30 points CSV path after --")
		quit(2)
		return
	var out := FileAccess.open(args[0], FileAccess.WRITE)
	if not out:
		printerr(error_string(FileAccess.get_open_error()))
		quit(2)
		return
	if args.size() == 2:
		points = FileAccess.open(args[1], FileAccess.WRITE)
		if not points:
			printerr(error_string(FileAccess.get_open_error()))
			quit(2)
			return
		points.store_line("profile,seed,shot,x_cm,y_cm")
	out.store_line("weapon,profile,shot,tick,n,inside,cone_deg,mean_y_cm,mean_abs_x_cm,p90_radius_cm,peak_deg,return_ticks")
	for kind in 3:
		for profile in PROFILES:
			if profile == "burst" and kind != Weapons.Kind.RIFLE:
				continue
			_series(out, kind, profile)
	out.close()
	if points:
		points.close()
	print("GROUPS ", ProjectSettings.get_setting("application/config/version"), " ", SAMPLES, " per profile")
	quit(1 if error else 0)


func _series(out: FileAccess, kind: int, profile: String) -> void:
	var count := 12 if kind == Weapons.Kind.RIFLE else 4
	var cmd := ActorCommand.new()
	cmd.focus = profile != "hip"
	var low := profile == "crouch"
	var running := profile in ["run", "stop", "recover"]
	var records: Array[Dictionary] = []
	for i in count:
		records.append({"offsets": PackedFloat32Array(), "hits": 0, "x": 0.0, "y": 0.0,
			"cone": 0.0, "lift": 0.0, "settle": 0, "tick": 0})
	for trial in SAMPLES:
		gear.primary = mini(kind, Weapons.Kind.SNIPER) as Weapons.Kind
		gear.reset(FIRST + trial)
		if kind == Weapons.Kind.PISTOL:
			gear.draw(Weapons.Slot.SIDEARM)
		cmd.fire = false
		cmd.trigger = false
		for i in 42:
			gear.advance(cmd, 1.0 if running else 0.0, low, true)
		if profile == "recover":
			for i in 5:
				gear.advance(cmd, 0.0, low, true)
		var shot := 0
		var tick := 0
		var next := 0
		while shot < count and tick < 450:
			cmd.fire = tick >= next
			cmd.trigger = cmd.fire
			if gear.advance(cmd, 1.0 if profile == "run" else 0.0, low, profile != "air"):
				var ray := gear.shot_direction
				var offset := Vector2(ray.x, ray.y) * (-DISTANCE / ray.z)
				if points and kind == Weapons.Kind.RIFLE and profile in ["hold", "crouch", "burst"]:
					points.store_csv_line(PackedStringArray([profile, FIRST + trial, shot + 1,
						"%.6f" % (offset.x * 100), "%.6f" % (offset.y * 100)]))
				var row := records[shot]
				row.offsets.append(offset.length() * 100.0)
				row.tick = tick
				row.x += absf(offset.x) * 100.0
				row.y += offset.y * 100.0
				row.cone += gear.spread
				row.lift += rad_to_deg(gear.recoil.y)
				if absf(offset.x) <= 0.22 and absf(offset.y) <= 0.40:
					row.hits += 1
				shot += 1
				next = tick + Weapons.INTERVAL[kind]
				if profile == "burst" and shot % 3 == 0:
					next += 16
			tick += 1
		cmd.fire = false
		cmd.trigger = false
		var wait := 0
		while wait < 60 and not gear.recoil.is_zero_approx():
			gear.advance(cmd, 0, low, true)
			wait += 1
		records[-1].settle += wait
		error = error or wait >= 60 or shot != count
	for i in count:
		var row := records[i]
		var offsets: PackedFloat32Array = row.offsets
		if offsets.size() != SAMPLES:
			error = true
			continue
		offsets.sort()
		out.store_csv_line(PackedStringArray([Weapons.CODES[kind], profile, i+1, row.tick, SAMPLES,
			row.hits, "%.4f" % (row.cone / SAMPLES), "%.2f" % (row.y / SAMPLES),
			"%.2f" % (row.x / SAMPLES), "%.2f" % offsets[ceili(SAMPLES * 0.90) - 1],
			"%.4f" % (row.lift / SAMPLES), "%.2f" % (row.settle / float(SAMPLES)) if i == count-1 else ""]))
