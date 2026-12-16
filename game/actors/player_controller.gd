class_name PlayerController
extends RefCounted

var command := ActorCommand.new()
var prefs: Preferences
var _aim_time := 0.0
var aim := 0.0
var queued_shot := false
var queued_jump := false
var queued_charge := false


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
	queued_charge = false


# One reversible ease drives the gauntlet, camera and input gain, independent of physics FPS.
func advance_view(delta: float) -> void:
	_aim_time = move_toward(_aim_time, 1.0 if command.focus else 0.0,
		delta / (Tuning.ADS_IN if command.focus else Tuning.ADS_OUT))
	aim = smoothstep(0.0, 1.0, _aim_time)


func handle(event: InputEvent, active: bool) -> void:
	if event is InputEventMouseMotion:
		var sensitivity := deg_to_rad(prefs.data.sensitivity) * lerpf(1.0, prefs.data.ads_scale, aim)
		var motion: Vector2 = event.screen_relative * sensitivity
		command.yaw = wrapf(command.yaw - motion.x, -PI, PI)
		var vertical := motion.y if prefs.data.invert_y else -motion.y
		command.pitch = clampf(command.pitch + vertical, -Tuning.PITCH_LIMIT, Tuning.PITCH_LIMIT)
	if prefs.data.ads_hold and event.is_action_released("sw_focus"):
		command.focus = false
	if not active or not event.is_pressed() or event.is_echo():
		return
	if event.is_action_pressed("sw_focus"):
		command.focus = prefs.data.ads_hold or not command.focus
	queued_shot = queued_shot or event.is_action_pressed("sw_fire")
	queued_jump = queued_jump or event.is_action_pressed("sw_jump")
	queued_charge = queued_charge or event.is_action_pressed("sw_charge")


func sample() -> ActorCommand:
	var axes := Input.get_vector("sw_left", "sw_right", "sw_forward", "sw_back")
	command.move = Vector3(axes.x, 0, axes.y).rotated(Vector3.UP, command.yaw)
	command.walk = Input.is_action_pressed("sw_walk")
	command.crouch = Input.is_action_pressed("sw_crouch")
	command.charge = queued_charge
	command.jump = queued_jump
	command.fire = queued_shot or Input.is_action_pressed("sw_fire")
	command.interact = Input.is_action_pressed("sw_use")
	queued_shot = false
	queued_jump = false
	queued_charge = false
	return command
