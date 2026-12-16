class_name PlayerController
extends RefCounted

var command := ActorCommand.new()
var prefs: Preferences
var queued_shot := false
var queued_jump := false
var queued_charge := false


func _init(settings: Preferences) -> void:
	prefs = settings


func reset(yaw: float, pitch := 0.0) -> void:
	command.clear()
	command.yaw = yaw
	command.pitch = pitch
	queued_shot = false
	queued_jump = false
	queued_charge = false


func handle(event: InputEvent, active: bool) -> void:
	if event is InputEventMouseMotion:
		var sensitivity := deg_to_rad(prefs.data.sensitivity) * (0.68 if command.focus else 1.0)
		var motion: Vector2 = event.screen_relative * sensitivity
		command.yaw = wrapf(command.yaw - motion.x, -PI, PI)
		var vertical := motion.y if prefs.data.invert_y else -motion.y
		command.pitch = clampf(command.pitch + vertical, -Tuning.PITCH_LIMIT, Tuning.PITCH_LIMIT)
	if not active or not event.is_pressed() or event.is_echo():
		return
	if event.is_action_pressed("sw_focus"):
		command.focus = not command.focus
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
