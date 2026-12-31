class_name BenchmarkRun
extends Node

# Only the exported game uses these timings for performance reports. The clock
# below is wall time, independent of the match clock and physics catch-up limit.
signal finished(code: int)

const ROOMS := ["W", "M", "A", "B"]
const INDOOR_ROUTE := ["W", "NW", "1F", "2F"]
const MODES := {"tdm": Tuning.TDM, "demolition": Tuning.DEMOLITION, "hostage": Tuning.HOSTAGE}
const DIRECTORY := "user://reports/"
var seed_value := 42001
var mode := "tdm"
var route := ROOMS
var menu_us := 0
var start_us := 0
var _quick := false
var _power := "unknown"
var _batch := ""
var _first_tick := 0
var _first_delta := 0.0
var _clock_varies := false
var _first_pulses := 0
var _draws := 0
var _faces := 0
var _shadow_faces := 0
var _samples := 0
var _game: MatchController
var _nav: SaltNavigator
var _points := PackedVector3Array()
var _waypoint := 0
var _visited: Array[Dictionary] = []
var _frames := PackedInt64Array()
var _last_us := 0
var _entry_us := 0
var _warm_us := 0
var _sample_us := 0
var _warmup_duration := 30_000_000
var _sample_duration := 120_000_000
var _worst_entry_us := 0
var _worst_warmup_us := 0
var _dimensions := Vector2i.ZERO
var _sample_route_start := 0
var _countdown := -1


func configure(args: PackedStringArray, prefs: Preferences) -> String:
	prefs.data.auto_scale = false
	var seen := {}
	for option in args:
		var arg := option.get_slice("=", 0)
		if seen.has(arg):
			return "Duplicate argument: " + arg
		seen[arg] = true
		match arg:
			"--benchmark":
				if option != arg:
					return "Use --benchmark without a value."
			"--quick":
				if option != arg:
					return "Use --quick without a value."
				_quick = true
				_warmup_duration = 1_000_000
				_sample_duration = 4_000_000
			"--mode":
				mode = option.trim_prefix("--mode=")
				if not MODES.has(mode):
					return "Use --mode=tdm, --mode=demolition or --mode=hostage."
				prefs.data.mode = MODES[mode]
				route = INDOOR_ROUTE if mode == "hostage" else ROOMS
			"--seed":
				var value := option.trim_prefix("--seed=")
				if not value.is_valid_int() or value.length() > 12 or int(value) < 0:
					return "Invalid seed."
				seed_value = int(value)
			"--quality":
				var quality := Preferences.QUALITY_NAMES.find(option.trim_prefix("--quality="))
				if quality == -1:
					return "Use --quality=low, --quality=medium or --quality=high."
				prefs.data.quality = quality
			"--scale":
				var value := option.trim_prefix("--scale=")
				if value == "auto":
					prefs.data.auto_scale = true
					continue
				if not value.is_valid_float() or float(value) < 0.5 or float(value) > 1.0:
					return "Use --scale=auto or a fixed 3D scale between 0.5 and 1."
				prefs.data.scale = float(value)
			"--batch":
				_batch = option.trim_prefix("--batch=")
				# Never interpret a launcher label as a path.
				if not option.begins_with("--batch=") or _batch.is_empty() or _batch.length() > 64 \
						or not _batch.replace("-", "_").is_valid_ascii_identifier():
					return "Use an ASCII batch name starting with a letter or underscore."
			"--power":
				_power = option.trim_prefix("--power=")
				if _power not in ["ac", "battery", "unknown"]:
					return "Use --power=ac, --power=battery or --power=unknown."
			_:
				return "Unknown benchmark option: " + option
	if DisplayServer.get_name() == "headless":
		return "Use a real-time window with rendering enabled."
	if OS.is_debug_build() and not _quick:
		return "Use an exported Release build. The editor only accepts --quick diagnostics."
	Engine.max_fps = 0
	OS.low_processor_usage_mode = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	return ""


func watch(game: MatchController) -> void:
	_game = game
	game.pilot = _drive
	_last_us = start_us
	_dimensions = get_window().size
	RenderingServer.frame_post_draw.connect(_frame)


func stop() -> void:
	if RenderingServer.frame_post_draw.is_connected(_frame):
		RenderingServer.frame_post_draw.disconnect(_frame)


func _drive(game: MatchController) -> ActorCommand:
	if not _nav:
		_nav = SaltNavigator.new(game.player)
		var layout := game.market.layout
		var corner := Vector2(layout.solids[0].size) * 0.5 + Vector2(2, 2)
		for room: String in route:
			if room in ["1F", "2F"]:
				_points.append(layout.buildings[0].room(room == "2F"))
				continue
			var p := layout.center(room)
			if room == "M":
				p -= Vector3(corner.x, 0, corner.y)
			_points.append(p)
	if _nav.finished:
		if game.player.position.distance_squared_to(_points[_waypoint]) < 2.25:
			_visited.append({"room": route[_waypoint], "tick": game.tick})
			_waypoint = (_waypoint + 1) % route.size()
		_nav.intend(_points[_waypoint])
	var cmd := game.controls.command
	cmd.move = _nav.next_direction()
	if cmd.move.length_squared() > 0.01:
		var facing := atan2(-cmd.move.x, -cmd.move.z)
		cmd.yaw = rotate_toward(cmd.yaw, facing, Tuning.TURN_PER_TICK * 0.55)
	cmd.pitch = -0.043 + 0.03 * sin(game.tick / 85.0)
	# Only the timed run keeps combatants alive across extractions. Refill
	# reserves, never magazines, so the squads still have to reload.
	if game.player.weapon.reserve == 0:
		game.player.weapon.reserves[Weapons.Kind.RIFLE] = Weapons.RESERVE[Weapons.Kind.RIFLE]
	if game.hostage and game.tick % Tuning.HZ == 0:
		for bot in game.bots:
			var weapon := bot.actor.weapon
			if weapon.reserves[weapon.primary] == 0:
				weapon.reserves[weapon.primary] = Weapons.RESERVE[weapon.primary]
	cmd.fire = game.tick % 108 < 25
	cmd.focus = game.tick % 480 < 72 and game.player.weapon.can_aim()
	return cmd


func _frame() -> void:
	var now := Time.get_ticks_usec()
	var elapsed := now - _last_us
	_last_us = now
	if get_window().size != _dimensions:
		stop()
		printerr("Window size changed. Repeat with a fixed resolution.")
		finished.emit.call_deferred(130)
		return
	if _warm_us == 0:
		_worst_entry_us = maxi(_worst_entry_us, elapsed)
		if _entry_us == 0 and _game.phase != MatchController.Phase.LOADING:
			_entry_us = now
		if _game.phase == MatchController.Phase.PLAYING:
			_warm_us = now
			print("BENCHMARK warmup / ", _game.bots.size(), " bots / ", _dimensions)
		return
	# Godot consumes --fixed-fps before exposing command-line arguments.
	# Check the engine clock separately from measured wall-time intervals.
	if not _clock_varies:
		var step := get_process_delta_time()
		if _first_delta == 0.0:
			_first_delta = step
		elif not is_equal_approx(_first_delta, step):
			_clock_varies = true
	var remaining := _sample_us + _sample_duration - now if _sample_us else _warm_us + _warmup_duration - now
	var seconds := maxi(0, ceili(remaining * 0.000001))
	if seconds != _countdown:
		_countdown = seconds
		if _sample_us:
			_measure_scene()
		_game.benchmark_status = "%s   %d 秒     /     Esc 停止" % ["採樣" if _sample_us else "暖機", seconds]
	if not _sample_us:
		_worst_warmup_us = maxi(_worst_warmup_us, elapsed)
		if now - _warm_us >= _warmup_duration:
			_sample_us = now
			_sample_route_start = _visited.size()
			_first_tick = _game.tick
			_first_pulses = _game.rules.pulses[0]
			print("BENCHMARK sampling ", _sample_duration / 1_000_000, " s")
		return
	_frames.append(elapsed)
	if now - _sample_us >= _sample_duration:
		stop()
		_complete.call_deferred()


# Read the last rendered view once per second. Some Release backends don't
# expose counters. A missing value is distinct from a scene with no shadows.
func _measure_scene() -> void:
	var view := get_viewport()
	var visible := view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
	if visible <= 0:
		return
	_samples += 1
	_faces += visible
	_draws += view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
	_shadow_faces += view.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)


static func statistics(intervals: PackedInt64Array) -> Dictionary:
	var sorted := intervals.duplicate()
	sorted.sort()
	var n := sorted.size()
	var total := 0
	var slow := 0
	for sample in sorted:
		total += sample
		if sample > 50_000:
			slow += 1
	if n == 0 or total <= 0:
		return {}
	return {
		"intervals": n, "sample_seconds": total * 0.000001,
		"avg_fps": 1_000_000.0 * n / total,
		"p95_ms": sorted[ceili(0.95 * n) - 1] * 0.001,
		"p99_ms": sorted[ceili(0.99 * n) - 1] * 0.001,
		"max_ms": sorted[n - 1] * 0.001, "over_50_ms": slow,
	}


func _complete() -> void:
	if not is_instance_valid(_game):
		return
	var report := statistics(_frames)
	var route_ok := _visited.size() - _sample_route_start >= route.size()
	var loaded := _game.bots.size() == 9 and _game.phase == MatchController.Phase.PLAYING
	if mode == "demolition":
		loaded = loaded and _game.demolition != null and (_quick or _game.demolition.activations > 0)
	elif mode == "hostage":
		loaded = loaded and _game.hostage != null
	if not _clock_varies:
		printerr("No variation in the game clock. Repeat without --fixed-fps or movie recording.")
	var valid := loaded and _clock_varies and (route_ok or _quick) and not report.is_empty()
	var driver := " ".join(OS.get_video_adapter_driver_info()).strip_edges()
	var scale_3d := get_viewport().scaling_3d_scale
	var resolution := Vector2i(Vector2(_dimensions) * scale_3d)
	var sun := _game.light.sun
	report.merge({
		"game": ProjectSettings.get_setting("application/config/version"),
		"engine": Engine.get_version_info().string, "release": not OS.is_debug_build(),
		"quick": _quick, "mode": mode, "seed": seed_value, "map": _game.market.layout.source.id,
		"bots": _game.bots.size(), "visited": _visited, "visits_before_sample": _sample_route_start,
		"sample_start_tick": _first_tick, "sample_start_pulses": _first_pulses,
		"simulation_hz": (_game.tick - _first_tick) / report.sample_seconds,
		"physics_hz": Engine.physics_ticks_per_second, "recoveries": _game.recovery_count,
		"clock_varies": _clock_varies,
		"route_complete": route_ok, "tick": _game.tick, "pulses": _game.rules.pulses[0],
		"startup_to_menu_ms": menu_us * 0.001, "first_arena_ms": (_entry_us - start_us) * 0.001,
		"entry_worst_ms": _worst_entry_us * 0.001, "warmup_worst_ms": _worst_warmup_us * 0.001,
		"warmup_seconds": (_sample_us - _warm_us) * 0.000001,
		"batch": _batch, "architecture": Engine.get_architecture_name(),
		"wine_environment": OS.get_name() == "Windows" and (OS.has_environment("WINEPREFIX")
			or OS.has_environment("WINELOADER")),
		"device_type": RenderingServer.get_video_adapter_type(),
		"platform": OS.get_name(), "os_version": OS.get_version(), "cpu": OS.get_processor_name(),
		"ram_bytes": OS.get_memory_info().get("physical", -1), "power": _power,
		"gpu": RenderingServer.get_video_adapter_name(), "gpu_vendor": RenderingServer.get_video_adapter_vendor(),
		"api": RenderingServer.get_video_adapter_api_version(),
		"driver": "unknown" if driver.is_empty() else driver,
		"renderer": RenderingServer.get_current_rendering_method(),
		"backend": RenderingServer.get_current_rendering_driver_name(),
		"vsync_mode": DisplayServer.window_get_vsync_mode(), "fps_limit": Engine.max_fps,
		"quality": Preferences.QUALITY_NAMES[_game.prefs.data.quality], "scale": scale_3d,
		"auto_scale": _game.prefs.data.auto_scale, "msaa_3d": get_viewport().msaa_3d,
		"screen_aa": get_viewport().screen_space_aa, "occlusion": get_viewport().use_occlusion_culling,
		"lod_threshold": get_viewport().mesh_lod_threshold,
		"shadow_mode": sun.directional_shadow_mode if sun.shadow_enabled else -1,
		"shadow_distance_m": sun.directional_shadow_max_distance if sun.shadow_enabled else 0.0,
		"shadow_blend": sun.directional_shadow_blend_splits,
		"window_px": [_dimensions.x, _dimensions.y], "internal_px": [resolution.x, resolution.y],
		"utc": Time.get_datetime_string_from_system(true), "completed": valid,
	})
	if _samples > 0:
		report["scene_samples"] = _samples
		report["visible_primitives"] = float(_faces) / _samples
		report["visible_draws"] = float(_draws) / _samples
		report["shadow_primitives"] = float(_shadow_faces) / _samples
	if _game.demolition:
		report["activations"] = _game.demolition.activations
		report["objective_cycles"] = _game.demolition.history.size()
	if _game.hostage:
		report["rescues"] = _game.hostage.rescues
		report["objective_cycles"] = _game.hostage.history.size()
	var prefix := ("quick-" if _quick else "") + mode
	var folder: String = DIRECTORY if _batch.is_empty() else DIRECTORY + _batch + "/" + report.quality + "/"
	var base := folder + "%s-%d-%d-%d" % [prefix, seed_value, int(Time.get_unix_time_from_system()), OS.get_process_id()]
	if not _save(base, report):
		printerr("Unable to save benchmark report: ", ProjectSettings.globalize_path(base))
		finished.emit(4)
		return
	print("BENCHMARK ", JSON.stringify(report))
	print("REPORT ", ProjectSettings.globalize_path(base), ".json + .csv")
	finished.emit(0 if valid else 5)


func _save(base: String, report: Dictionary) -> bool:
	if DirAccess.make_dir_recursive_absolute(base.get_base_dir()) != OK:
		return false
	var file := FileAccess.open(base + ".csv", FileAccess.WRITE)
	if file == null:
		return false
	file.store_line("interval,elapsed_us,frame_us")
	var elapsed := 0
	for i in _frames.size():
		elapsed += _frames[i]
		file.store_line("%d,%d,%d" % [i + 1, elapsed, _frames[i]])
	file.flush()
	if file.get_error() != OK:
		return false
	file.close()
	file = FileAccess.open(base + ".json", FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(report, "  "))
	file.flush()
	return file.get_error() == OK
