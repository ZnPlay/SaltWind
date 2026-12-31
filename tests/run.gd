extends SceneTree

const Suite = preload("res://tests/suite.gd")
const SUITES := ["smoke", "controller", "field", "weapons", "headshots", "movement", "navigation", "obstruction", "bots", "tactics", "rules", "clock", "matches", "demolition", "hostage", "rounds", "transitions", "ads", "gloves", "presentation", "feedback", "benchmark"]
var selected := ""
var seed_value := 42001
var timeout := 600
var offset := 0
var count := 0
var resume := false
var start_ms := 0
var active: Suite
var done := false


func _initialize() -> void:
	start_ms = Time.get_ticks_msec()
	_start.call_deferred()


func _process(_delta: float) -> bool:
	if not done and Time.get_ticks_msec() - start_ms >= timeout * 1000:
		_finish(124, "timeout")
	return false


func _options() -> bool:
	var seen := {}
	for arg in OS.get_cmdline_user_args():
		var pair := arg.split("=", true, 1)
		if pair.size() != 2 or seen.has(pair[0]):
			return false
		seen[pair[0]] = true
		match pair[0]:
			"--suite": selected = pair[1]
			"--seed":
				if not pair[1].is_valid_int() or pair[1].length() > 12 or int(pair[1]) < 0:
					return false
				seed_value = int(pair[1])
			"--timeout":
				if not pair[1].is_valid_int() or int(pair[1]) < 1 or int(pair[1]) > 86400:
					return false
				timeout = int(pair[1])
			"--offset", "--count":
				if not pair[1].is_valid_int() or pair[1].length() > 3:
					return false
				if pair[0] == "--offset":
					offset = int(pair[1])
				else:
					count = int(pair[1])
			"--resume":
				if pair[1] not in ["0", "1"]:
					return false
				resume = pair[1] == "1"
			_: return false
	if selected == "obstruction" and not seen.has("--timeout"):
		# Running all exit placements in real time takes over half an hour.
		timeout = 3600
	if selected == "matches":
		if not seen.has("--timeout"):
			timeout = 86400
		if not seen.has("--count"):
			count = 432 - offset
		return offset >= 0 and count > 0 and offset + count <= 432
	if seen.has("--offset") or seen.has("--count") or seen.has("--resume"):
		return false
	return selected in SUITES or selected in ["self_fail", "self_empty", "self_timeout"]


func _start() -> void:
	if not _options():
		_finish(2, "invalid arguments")
		return
	if selected.begins_with("self_"):
		active = Suite.new()
		match selected:
			"self_fail": active.check(false, "intentional failure")
			"self_timeout": return
	else:
		var script := load("res://tests/%s.gd" % selected) as GDScript
		if script == null or not script.can_instantiate():
			_finish(2, "unavailable suite")
			return
		active = script.new()
		active.tree = self
		active.seed_value = seed_value
		if selected == "matches":
			active.call("configure", offset, count, resume)
		var complete: Variant = await active.call("run")
		if complete != true:
			_finish(1, "incomplete test")
			return
	if not active.checks:
		_finish(3, "no cases")
	elif not active.failures.is_empty():
		_finish(1, "failed checks")
	else:
		_finish(0, "ok")


func _finish(code: int, reason: String) -> void:
	if done:
		return
	done = true
	# A malformed map must not prevent reporting the original test failure.
	var map_id := "unknown"
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(MarketLayout.PATH)) == OK:
		if json.data is Dictionary and json.data.get("id") is String:
			map_id = json.data.id
	var result := {
		"game": ProjectSettings.get_setting("application/config/version"),
		"engine": Engine.get_version_info().string, "map": map_id, "seed": seed_value,
		"suite": selected, "cases": active.checks if active else 0,
		"failures": active.failures if active else [], "result": reason, "exit": code,
		"last": active.last_event if active else "init", "elapsed_ms": Time.get_ticks_msec() - start_ms,
	}
	var dir := "user://reports"
	DirAccess.make_dir_recursive_absolute(dir)
	var report_name := selected if code != 2 else "invalid"
	if report_name == "matches":
		report_name += "-%d-%d-%d" % [seed_value, offset, count]
	var file := FileAccess.open(dir + "/test-%s.json" % report_name, FileAccess.WRITE)
	var saved := false
	if file:
		file.store_string(JSON.stringify(result, "  "))
		file.flush()
		saved = file.get_error() == OK
		file.close()
	if not saved:
		printerr("Unable to save test report")
		code = 4
		result.exit = code
		result.result = "report write failed: " + reason
	print("SUMMARY ", JSON.stringify(result))
	paused = false
	quit(code)
