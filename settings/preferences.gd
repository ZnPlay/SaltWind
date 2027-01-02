class_name Preferences
extends RefCounted

const PATH := "user://settings.json"
enum Quality { LOW, MEDIUM, HIGH }
const QUALITY_NAMES := ["low", "medium", "high"]
const BUDGETS := [Vector2i(960, 540), Vector2i(1600, 900), Vector2i(2560, 1440)]
const FORMAT := 4
const LEAN_KEYS := ["lean_left", "lean_right"]
const DEFAULT_KEYS := {
	"forward": KEY_W, "back": KEY_S, "left": KEY_A, "right": KEY_D,
	"jump": KEY_SPACE, "sprint": KEY_SHIFT, "walk": KEY_CTRL, "crouch": KEY_C,
	"fire": -MOUSE_BUTTON_LEFT, "focus": -MOUSE_BUTTON_RIGHT,
	"lean_left": KEY_Q, "lean_right": KEY_E,
	"charge": KEY_R, "use": KEY_G, "loot": KEY_F, "scores": KEY_TAB,
	"primary": KEY_1, "sidearm": KEY_2, "blade": KEY_3,
}
const ACTIONS := {
	"forward": "前進", "back": "後退", "left": "向左", "right": "向右",
	"jump": "跳躍", "sprint": "衝刺", "walk": "慢走", "crouch": "蹲下",
	"lean_left": "向左歪頭", "lean_right": "向右歪頭",
	"fire": "射擊／揮刀", "focus": "開鏡瞄準", "charge": "換彈",
	"use": "操作目標", "loot": "撿拾裝備", "scores": "記分板",
	"primary": "主武器", "sidearm": "手槍", "blade": "小刀",
}
const DEFAULTS := {
	"version": FORMAT, "team": 0, "mode": 0, "difficulty": 1, "primary": 0, "allies": true,
	"ads_hold": true, "ads_scale": 0.70, "lean_hold": false, "sensitivity": 0.120, "invert_y": false,
	"volume": 0.50, "fullscreen": false, "scale": 1.0, "auto_scale": true, "quality": Quality.LOW,
	"keys": DEFAULT_KEYS,
}

var data: Dictionary = DEFAULTS.duplicate(true)
var transient := false
var last_backup := ""
var error_message := ""


func load_file(path: String = PATH) -> void:
	data = DEFAULTS.duplicate(true)
	if transient:
		return
	if not FileAccess.file_exists(path):
		if path != PATH:
			return
		# A case-sensitive volume keeps the pre-1.3.1 preferences in a sibling directory.
		var previous := OS.get_user_data_dir().get_base_dir().path_join("Saltwind/settings.json")
		if not FileAccess.file_exists(previous):
			return
		if DirAccess.copy_absolute(previous, ProjectSettings.globalize_path(PATH)) != OK:
			error_message = "無法匯入舊版設定，舊檔已保留"
			return
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		error_message = "無法開啟設定檔，已使用預設值"
		return
	var parsed := JSON.new()
	var result := parsed.parse(file.get_as_text())
	file.close()
	if result == OK and parsed.data is Dictionary and typeof(parsed.data.get("version")) in [TYPE_FLOAT, TYPE_INT] \
			and parsed.data.version == 1:
		# Preserve existing physical key bindings, including the original focus input.
		parsed.data.version = 2
		for field: String in ["mode", "difficulty", "ads_hold", "ads_scale"]:
			parsed.data[field] = DEFAULTS[field]
	if result == OK and parsed.data is Dictionary and typeof(parsed.data.get("version")) in [TYPE_FLOAT, TYPE_INT] \
			and parsed.data.version == 2 and parsed.data.get("keys") is Dictionary:
		parsed.data.version = 3
		parsed.data.primary = Weapons.Kind.RIFLE
		_add_keys(parsed.data.keys, Weapons.SLOT_KEYS)
	if result == OK and parsed.data is Dictionary and typeof(parsed.data.get("version")) in [TYPE_FLOAT, TYPE_INT] \
			and parsed.data.version == 3 and parsed.data.get("keys") is Dictionary:
		parsed.data.version = FORMAT
		_add_keys(parsed.data.keys, ["sprint", "loot"])
	if result == OK and parsed.data is Dictionary and parsed.data.get("keys") is Dictionary:
		_load_lean_keys(parsed.data)
	# Additive options do not require a format change or a binding reset.
	if result == OK and parsed.data is Dictionary:
		for field: String in ["allies", "lean_hold"]:
			if not parsed.data.has(field):
				parsed.data[field] = DEFAULTS[field]
	# Older saves contain an explicit fixed percentage. Keep it until the
	# player chooses automatic sizing or restores defaults.
	if result == OK and parsed.data is Dictionary and not parsed.data.has("auto_scale"):
		parsed.data.auto_scale = false
	if result == OK and _valid(parsed.data):
		data = parsed.data
		for action: String in DEFAULT_KEYS:
			data.keys[action] = int(data.keys[action])
		data.team = int(data.team)
		data.quality = int(data.quality)
		data.mode = int(data.mode)
		data.difficulty = int(data.difficulty)
		if data.get("authority") is bool and data.authority and data.difficulty == Tuning.EXPERT:
			data.difficulty = Tuning.AUTHORITY
		data.erase("authority")
		data.primary = int(data.primary)
		return
	# Preserve the unreadable file before allowing the next save.
	last_backup = path + ".broken-%d-%d" % [int(Time.get_unix_time_from_system()), Time.get_ticks_usec()]
	if DirAccess.rename_absolute(path, last_backup) != OK:
		error_message = "無法備份損壞的設定檔，本次暫停寫入"
		transient = true
	else:
		error_message = "設定檔損壞，已保留備份並恢復預設值"


# Older players require exactly 17 entries under keys. Store the two new
# bindings separately on disk and merge them into the live input map.
func _load_lean_keys(saved: Dictionary) -> void:
	var keys: Dictionary = saved.keys
	if saved.has_all(LEAN_KEYS):
		for action: String in LEAN_KEYS:
			if not keys.values().has(saved[action]):
				keys[action] = saved[action]
			saved.erase(action)
	elif not keys.has("lean_right") and typeof(keys.get("use")) in [TYPE_FLOAT, TYPE_INT] and keys.use == KEY_E:
		# Free the old default. Leave a custom use key or a pre-bound G alone.
		keys.erase("use")
		_add_keys(keys, ["use"])
	_add_keys(keys, LEAN_KEYS)


# Do not steal number keys from an older custom layout. Prefer the remaining
# defaults, then the first unused key in a deterministic list.
func _add_keys(keys: Dictionary, actions: Array) -> void:
	var used := {}
	for value: Variant in keys.values():
		if typeof(value) in [TYPE_INT, TYPE_FLOAT] and is_finite(value):
			used[int(value)] = true
	# Upgrade the old default only if Ctrl is free. Custom mappings win.
	if "sprint" in actions and not keys.has("sprint") and not used.has(KEY_CTRL) \
			and typeof(keys.get("walk")) in [TYPE_INT, TYPE_FLOAT] and keys.walk == KEY_SHIFT:
		keys.walk = KEY_CTRL
		used.erase(KEY_SHIFT)
		used[KEY_CTRL] = true
	for action: String in actions:
		if keys.has(action):
			continue
		var code: int = DEFAULT_KEYS[action]
		if used.has(code):
			for alternate in [KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0, KEY_Q, KEY_F,
					KEY_X, KEY_Z, KEY_V, KEY_B, KEY_N, KEY_M, KEY_L, KEY_H, KEY_Y, KEY_G, KEY_U]:
				if not used.has(alternate):
					code = alternate
					break
		used[code] = true
		keys[action] = code


func _valid(value: Variant) -> bool:
	if not value is Dictionary or not value.has_all(DEFAULTS.keys()):
		return false
	# JSON numbers may be floats. Comparing other Variant types with an int
	# raises a script error before the damaged file can be handled cleanly.
	for field: String in ["version", "team", "quality", "sensitivity", "scale", "volume", "mode", "difficulty", "ads_scale", "primary"]:
		if typeof(value[field]) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(value[field]):
			return false
	if value.primary != Weapons.Kind.RIFLE and value.primary != Weapons.Kind.SNIPER:
		return false
	if value.version != FORMAT or not value.invert_y is bool or not value.fullscreen is bool:
		return false
	if value.team != 0 and value.team != 1:
		return false
	if value.quality != int(value.quality) or value.quality < 0 or value.quality >= BUDGETS.size():
		return false
	if value.mode != int(value.mode) or value.mode < 0 or value.mode >= Tuning.MODES.size() \
			or value.difficulty != int(value.difficulty) \
			or value.difficulty < 0 or value.difficulty >= Tuning.LEVELS.size():
		return false
	if not value.ads_hold is bool or value.ads_scale < 0.2 or value.ads_scale > 1.0:
		return false
	if not value.auto_scale is bool or not value.allies is bool or not value.lean_hold is bool:
		return false
	if value.scale < 0.5 or value.scale > 1.0 or value.volume < 0.0 or value.volume > 1.0:
		return false
	if value.sensitivity < 0.02 or value.sensitivity > 0.5:
		return false
	if not value.keys is Dictionary or value.keys.size() != DEFAULT_KEYS.size():
		return false
	var seen := {}
	for action: String in DEFAULT_KEYS:
		var code: Variant = value.keys.get(action)
		if typeof(code) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(code) or int(code) != code:
			return false
		if seen.has(int(code)) or not valid_key(int(code)):
			return false
		seen[int(code)] = true
	return true


func save_file(path: String = PATH) -> Error:
	if transient:
		return OK
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if not file:
		error_message = "設定無法寫入，請檢查磁碟權限"
		return FileAccess.get_open_error()
	# The previous build accepts levels 0–3 only. Keep a usable fallback on
	# case-insensitive volumes where both versions share this file.
	var saved := data.duplicate(true)
	for action: String in LEAN_KEYS:
		saved[action] = saved.keys[action]
		saved.keys.erase(action)
	if saved.difficulty == Tuning.AUTHORITY:
		saved.authority = true
		saved.difficulty = Tuning.EXPERT
	file.store_string(JSON.stringify(saved, "  "))
	file.flush()
	var result := file.get_error()
	file.close()
	if result == OK:
		result = DirAccess.rename_absolute(temp, path)
	error_message = "" if result == OK else "儲存失敗，設定僅套用至本次執行"
	return result


static func valid_key(code: int) -> bool:
	if code < 0:
		return -code in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE,
			MOUSE_BUTTON_XBUTTON1, MOUSE_BUTTON_XBUTTON2]
	return code > 0 and code != KEY_ESCAPE and code <= KEY_CODE_MASK \
		and code != KEY_UNKNOWN and not OS.get_keycode_string(code).is_empty()


static func key_name(code: int) -> String:
	match code:
		-MOUSE_BUTTON_LEFT: return "滑鼠左鍵"
		-MOUSE_BUTTON_RIGHT: return "滑鼠右鍵"
		-MOUSE_BUTTON_MIDDLE: return "滑鼠中鍵"
		-MOUSE_BUTTON_XBUTTON1: return "滑鼠側鍵 1"
		-MOUSE_BUTTON_XBUTTON2: return "滑鼠側鍵 2"
	return OS.get_keycode_string(code)


func apply(viewport: Viewport, display: bool = true) -> void:
	for action: String in DEFAULT_KEYS:
		var id := "sw_" + action
		if not InputMap.has_action(id):
			InputMap.add_action(id)
		InputMap.action_erase_events(id)
		var code: int = data.keys[action]
		if code < 0:
			var mouse := InputEventMouseButton.new()
			mouse.button_index = -code as MouseButton
			InputMap.action_add_event(id, mouse)
		else:
			var key := InputEventKey.new()
			key.physical_keycode = code as Key
			InputMap.action_add_event(id, key)
	AudioServer.set_bus_mute(0, data.volume <= 0)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(data.volume, 0.001)))
	apply_scale(viewport)
	if display and DisplayServer.get_name() != "headless":
		var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if data.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != mode:
			DisplayServer.window_set_mode(mode)


# The static cap also applies on Retina displays. Live Low can request a
# smaller budget without changing the user's manual setting or scaling 2D.
static func fit_scale(pixels: Vector2i, quality: int, ratio := 1.0) -> float:
	if pixels.x <= 0 or pixels.y <= 0:
		return 1.0
	var budget: Vector2i = BUDGETS[quality]
	return clampf(ratio * sqrt(float(budget.x * budget.y) / (pixels.x * pixels.y)), 0.1, 1.0)


func apply_scale(viewport: Viewport) -> void:
	var scale_3d: float = data.scale
	if data.auto_scale:
		scale_3d = fit_scale(viewport.get_window().size, data.quality)
	if not is_equal_approx(scale_3d,viewport.scaling_3d_scale):
		viewport.scaling_3d_scale = scale_3d


static func release_inputs() -> void:
	for action: String in DEFAULT_KEYS:
		Input.action_release("sw_" + action)
