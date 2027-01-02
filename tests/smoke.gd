extends "res://tests/suite.gd"


func run() -> bool:
	var version := Engine.get_version_info()
	check(version.major == 4 and version.minor == 8 and version.status == "stable", "Godot 4.8 stable")
	check(Engine.physics_ticks_per_second == 60, "physics 60 Hz")
	for glyph in "團隊死鬥設定開始對戰離開白井市集權威":
		check(SwUI.FONT.has_char(glyph.unicode_at(0)), "Bundled glyph " + glyph)
	check(ProjectSettings.get_setting("application/config/name") == "SaltWind", "Game title")
	for glyph in "SaltWind":
		check(SwUI.NUM.has_char(glyph.unicode_at(0)), "Title glyph " + glyph)
	var scene := load("res://game/main.tscn") as PackedScene
	var main := scene.instantiate()
	tree.root.add_child(main)
	await tree.process_frame
	check(main.menu.visible and main.prefs.transient, "Home screen uses test settings")
	main.menu.show_setup()
	check(main.menu.side == 0, "Default CT")
	main.menu._choose(1)
	check(main.menu.side == 1, "Select T")
	main.menu._mode(Tuning.DEMOLITION)
	main.menu._difficulty(3)
	main.menu._equip(Weapons.Kind.SNIPER)
	main.menu.start_button.pressed.emit()
	await frames(8)
	var arena: MatchController = main.arena
	var allies := 0
	var expert := 0
	for bot in arena.bots:
		allies += int(bot.actor.team == arena.team and bot.brain.level == Tuning.EXPERT)
		expert += int(bot.actor.team != arena.team and bot.brain.level == Tuning.EXPERT)
	check(arena.demolition != null and allies == 4 and expert == 5, "Expert difficulty applies to four allies and five opponents")
	check(arena.player.weapon.kind == Weapons.Kind.SNIPER and arena.bots[0].actor.weapon.kind == Weapons.Kind.RIFLE, "Player loadout and bot default")
	main.show_menu(true)
	check(main.menu.difficulty == 3 and main.menu.mode == Tuning.DEMOLITION and main.menu.side == 1, "Repeat all settings")
	check(main.menu.primary == Weapons.Kind.SNIPER, "Selected weapon on replay")
	main.menu.show_home()
	main.show_settings()
	var panel: SettingsPanel = main.settings
	panel._tab(1)
	var fits := panel.key_buttons.size() == Preferences.DEFAULT_KEYS.size()
	for button: Button in panel.key_buttons.values():
		fits = fits and button.get_rect().end.y <= panel.hint.position.y
	check(fits and panel.key_buttons.has_all(Preferences.LEAN_KEYS), "All bindings fit above the keyboard hint")
	panel._capture("jump")
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_W
	panel._input(key)
	check(panel.pending == "jump" and panel.draft.keys.jump == KEY_SPACE, "Duplicate input rejected")
	key.keycode = KEY_K
	panel._input(key)
	panel._save()
	check(InputMap.action_get_events("sw_jump")[0].physical_keycode == KEY_K, "Key remap applied")
	main.show_settings()
	panel = main.settings
	panel.draft.ads_hold = false
	panel.draft.lean_hold = true
	panel.draft.ads_scale = 0.45
	panel.draft.sensitivity = 0.2
	panel.draft.volume = 0.3
	main.settings._defaults()
	check(_has_default_controls(panel.draft), "Restore toggle lean, hold ADS, 70% ADS, 0.120 mouse and 50% volume")
	main.settings._save()
	check(InputMap.action_get_events("sw_jump")[0].physical_keycode == KEY_SPACE, "Restore input defaults")
	main.queue_free()
	await tree.process_frame
	_settings_file()
	_performance_math()
	check(MatchFeedback.WIND.loop_mode == AudioStreamWAV.LOOP_FORWARD and MatchFeedback.WIND.get_length() >= 12.0, "Bundled wind loop")
	return true


func _has_default_controls(data: Dictionary) -> bool:
	return not data.lean_hold and data.ads_hold and is_equal_approx(data.ads_scale, 0.70) \
		and is_equal_approx(data.sensitivity, 0.120) and is_equal_approx(data.volume, 0.50)


func _settings_file() -> void:
	var path := "user://prefs-test-%d.json" % Time.get_ticks_usec()
	var a := Preferences.new()
	check(_has_default_controls(a.data), "Fresh installation uses new controls and volume")
	a.data.team = 1
	a.data.invert_y = true
	a.data.volume = 0.42
	a.data.mode = 1
	a.data.difficulty = 3
	a.data.allies = false
	a.data.ads_hold = false
	a.data.lean_hold = true
	a.data.sensitivity = 0.115
	a.data.ads_scale = 0.42
	a.data.quality = Preferences.Quality.HIGH
	check(a.save_file(path) == OK and a.save_file(path) == OK, "Settings write and replace")
	var b := Preferences.new()
	b.load_file(path)
	check(b.data.team == 1 and b.data.mode == 1 and b.data.difficulty == 3 and b.data.invert_y and is_equal_approx(b.data.volume, 0.42), "Settings round trip")
	check(not b.data.allies and b.data.version == 4, "Solo preference persists in the shared release format")
	check(b.data.lean_hold and not b.data.ads_hold, "Hold lean and toggle ADS persist independently")
	b.data.mode = Tuning.HOSTAGE
	check(b.save_file(path) == OK, "Save hostage mode")
	b.data.mode = Tuning.TDM
	b.load_file(path)
	check(b.data.mode == Tuning.HOSTAGE, "Hostage mode survives a restart")
	b.data.difficulty = Tuning.AUTHORITY
	check(b.save_file(path) == OK and b.data.difficulty == Tuning.AUTHORITY, "Save Authority without changing live settings")
	var disk: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	b.load_file(path)
	check(disk.difficulty == Tuning.EXPERT and b.data.difficulty == Tuning.AUTHORITY,
		"Authority persists with a valid Expert fallback for version 1.3.0")
	b.data.difficulty = Tuning.EXPERT
	b.save_file(path)
	b.load_file(path)
	check(b.data.difficulty == Tuning.EXPERT and not b.data.has("authority"), "Switch back to Expert without a stale flag")
	var previous := a.data.duplicate(true)
	previous.erase("allies")
	previous.erase("lean_hold")
	previous.version = 4
	previous.keys.erase("lean_left")
	previous.keys.erase("lean_right")
	previous.keys.use = KEY_E
	var v4 := FileAccess.open(path, FileAccess.WRITE)
	v4.store_string(JSON.stringify(previous))
	v4.close()
	b.load_file(path)
	check(b.data.keys.use == KEY_G and b.data.keys.loot == KEY_F and b.data.keys.lean_left == KEY_Q
		and b.data.keys.lean_right == KEY_E, "Migrate old E interaction to G and give Q/E to leaning")
	check(b.data.allies and b.data.difficulty == 3 and b.data.version == Preferences.FORMAT,
		"Existing players keep an allied squad and their selected difficulty")
	check(not b.data.lean_hold and not b.data.ads_hold and is_equal_approx(b.data.ads_scale, 0.42)
		and is_equal_approx(b.data.sensitivity, 0.115), "Missing lean mode defaults to toggle without losing ADS or gains")
	check(b.data.auto_scale and b.data.quality == Preferences.Quality.HIGH, "High quality and automatic budget persist")
	check(Preferences.fit_scale(Vector2i(960,540),0) == 1.0
		and Preferences.fit_scale(Vector2i(1280,720),0) == 0.75, "Office profile at native and 75% resolution")
	check(Preferences.fit_scale(Vector2i(3840,2160),0) == 0.25
		and is_equal_approx(Preferences.fit_scale(Vector2i(3840,2160),1),5.0/12.0)
		and is_equal_approx(Preferences.fit_scale(Vector2i(3840,2160),2),2.0/3.0), "Separate 4K 3D budgets")
	var tall := Vector2i(2560,1600)
	var ratio := Preferences.fit_scale(tall,0)
	check(absf(tall.x*tall.y*ratio*ratio-960*540) < 1, "16:10 preserves area budget")
	a.data.quality = Preferences.Quality.MEDIUM
	var prior := a.data.duplicate(true)
	prior.erase("lean_hold")
	prior.erase("allies")
	prior.erase("auto_scale")
	prior.version = 2
	prior.erase("primary")
	prior.keys.focus = KEY_1
	for action in Weapons.SLOT_KEYS:
		prior.keys.erase(action)
	prior.scale = 0.65
	var v2 := FileAccess.open(path, FileAccess.WRITE)
	v2.store_string(JSON.stringify(prior))
	v2.close()
	b.load_file(path)
	check(b.data.quality == Preferences.Quality.MEDIUM and not b.data.auto_scale and is_equal_approx(b.data.scale,0.65), "Legacy fixed resolution preserved")
	check(b.data.keys.focus == KEY_1 and b.data.keys.primary == KEY_4 and b.data.keys.blade == KEY_3, "Preserve occupied legacy slot key")
	var old := a.data.duplicate(true)
	for action in Weapons.SLOT_KEYS:
		old.keys.erase(action)
	old.erase("primary")
	old.version = 1
	old.keys.focus = KEY_J
	for field: String in ["mode", "difficulty", "ads_hold", "ads_scale", "lean_hold", "auto_scale", "allies"]:
		old.erase(field)
	var legacy := FileAccess.open(path, FileAccess.WRITE)
	legacy.store_string(JSON.stringify(old))
	legacy.close()
	b.load_file(path)
	check(b.data.version == Preferences.FORMAT and b.data.team == 1 and b.data.keys.focus == KEY_J
		and b.data.mode == Tuning.TDM and b.data.difficulty == 1 and b.data.invert_y,
		"M3 migration preserves camera binding and preferences")
	check(b.data.ads_hold and is_equal_approx(b.data.ads_scale, 0.70) and is_equal_approx(b.data.volume, 0.42),
		"Migrate missing ADS fields without resetting saved volume")
	a.data.keys.fire = KEY_SPACE
	a.save_file(path)
	b.load_file(path)
	check(b.data.team == 0 and FileAccess.file_exists(b.last_backup), "Invalid binding backup and reset")
	DirAccess.remove_absolute(b.last_backup)
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("{")
	file.close()
	b.load_file(path)
	check(b.data == Preferences.DEFAULTS and FileAccess.get_file_as_string(b.last_backup) == "{", "Truncated JSON preserved")
	DirAccess.remove_absolute(b.last_backup)
	var invalid := {"version": "1", "team": [], "quality": {"value": 1}, "primary": 2, "ads_hold": "true", "ads_scale": 0.1, "lean_hold": 1, "auto_scale": 1, "allies": "false"}
	for field: String in invalid:
		a.data = Preferences.DEFAULTS.duplicate(true)
		a.data[field] = invalid[field]
		a.save_file(path)
		var saved := FileAccess.get_file_as_string(path)
		b.load_file(path)
		check(b.data == Preferences.DEFAULTS and FileAccess.get_file_as_string(b.last_backup) == saved,
			"Preserve invalid JSON field type and reset: " + field)
		DirAccess.remove_absolute(b.last_backup)


func _performance_math() -> void:
	var frames := PackedInt64Array()
	for i in 100:
		frames.append((100 - i) * 1000)
	var result := BenchmarkRun.statistics(frames)
	check(result.intervals == 100 and is_equal_approx(result.avg_fps, 100.0 / 5.05),
		"FPS from interval count and elapsed time")
	check(result.p95_ms == 95 and result.p99_ms == 99 and result.max_ms == 100 and result.over_50_ms == 50,
		"Nearest-rank percentiles and strictly over 50 ms")
	check(frames[0] == 100000 and BenchmarkRun.statistics(PackedInt64Array()).is_empty(),
		"Chronological order unchanged, no false result for empty sample")
