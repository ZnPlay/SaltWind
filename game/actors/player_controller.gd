class_name PlayerController
extends RefCounted

var command := ActorCommand.new()
var prefs: Preferences
var _aim_time := 0.0
var aim := 0.0
var queued_shot := false
var queued_jump := false
var queued_reload := false
var queued_slot := -1
var selected_slot := 0
var weapon := Weapons.Kind.RIFLE


func _init(settings: Preferences) -> void:
	prefs = settings


func reset(yaw: float, pitch := 0.0) -> void:
	command.clear()
	_aim_time = 0.0
	aim = 0.0
	command.yaw = yaw
	command.pitch = pitch
	queued_shot = false
	queued_jump = false
	queued_reload = false
	queued_slot = -1


# One reversible ease drives the sight, camera and input gain, independent of physics FPS.
func advance_view(delta: float, cycling := false) -> void:
	if weapon == Weapons.Kind.KNIFE:
		command.focus = false
	var raising := command.focus and not cycling
	_aim_time = move_toward(_aim_time, 1.0 if raising else 0.0,
		delta / (Weapons.RAISE_TIME[weapon] if raising else Tuning.ADS_OUT))
	aim = smoothstep(0.0, 1.0, _aim_time)


func handle(event: InputEvent, active: bool) -> void:
	if event is InputEventMouseMotion:
		var gain: float = prefs.data.ads_scale * (1.84 / Weapons.SCOPE_ZOOM if weapon == Weapons.Kind.SNIPER else 1.0)
		var sensitivity := deg_to_rad(prefs.data.sensitivity) * lerpf(1.0, gain, aim)
		var motion: Vector2 = event.screen_relative * sensitivity
		command.yaw = wrapf(command.yaw - motion.x, -PI, PI)
		var vertical := motion.y if prefs.data.invert_y else -motion.y
		command.pitch = clampf(command.pitch + vertical, -Tuning.PITCH_LIMIT, Tuning.PITCH_LIMIT)
	if prefs.data.ads_hold and event.is_action_released("sw_focus"):
		command.focus = false
	if not active or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var from := queued_slot if queued_slot >= 0 else selected_slot
		queued_slot = posmod(from + (1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1), 3)
	for i in Weapons.SLOT_KEYS.size():
		if event.is_action_pressed("sw_" + Weapons.SLOT_KEYS[i]):
			queued_slot = i
	if event.is_action_pressed("sw_focus"):
		command.focus = prefs.data.ads_hold or not command.focus
	if not prefs.data.lean_hold:
		if event.is_action_pressed("sw_lean_left"):
			command.lean = 0 if command.lean == -1 else -1
		elif event.is_action_pressed("sw_lean_right"):
			command.lean = 0 if command.lean == 1 else 1
	queued_shot = queued_shot or event.is_action_pressed("sw_fire")
	queued_jump = queued_jump or event.is_action_pressed("sw_jump")
	queued_reload = queued_reload or event.is_action_pressed("sw_charge")


func sample() -> ActorCommand:
	var axes := Input.get_vector("sw_left", "sw_right", "sw_forward", "sw_back")
	command.move = Vector3(axes.x, 0, axes.y).rotated(Vector3.UP, command.yaw)
	command.walk = Input.is_action_pressed("sw_walk")
	command.sprint = Input.is_action_pressed("sw_sprint")
	command.loot = Input.is_action_pressed("sw_loot")
	command.crouch = Input.is_action_pressed("sw_crouch")
	if prefs.data.lean_hold:
		command.lean = int(Input.is_action_pressed("sw_lean_right")) - int(Input.is_action_pressed("sw_lean_left"))
	command.reload_weapon = queued_reload
	command.slot = queued_slot
	command.trigger = queued_shot
	command.jump = queued_jump
	command.fire = queued_shot or Input.is_action_pressed("sw_fire")
	command.interact = Input.is_action_pressed("sw_use")
	queued_shot = false
	queued_jump = false
	queued_reload = false
	queued_slot = -1
	return command
