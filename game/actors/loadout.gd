class_name Loadout
extends RefCounted

# The same fixed-step state drives local input, bots and tests. Neither rendering
# nor sound consumes the shot RNG. Ammo and cooldown belong to each weapon.
enum Cue { NONE, DRAW, EJECT, INSERT, RACK, DRY, SLASH, BOLT_OPEN, BOLT_CLOSE, LOADED }
var primary := Weapons.Kind.RIFLE
var kind := Weapons.Kind.RIFLE
var slot := Weapons.Slot.PRIMARY
var magazines := PackedInt32Array()
var reserves := PackedInt32Array()
var delays := PackedInt32Array()
var ammo: int:
	get: return magazines[kind]
var reserve: int:
	get: return reserves[kind]
var cooldown: int:
	get: return delays[kind]
var reload_left := 0
var draw_left := 0
var slash_left := 0
var cue := Cue.NONE
# Keep recovery and clamping in the original units, including the near-zero
# threshold. Camera, shots and bot compensation all read the scaled angle.
var recoil: Vector2:
	get: return Vector2(_kick.x * Weapons.LATERAL_SCALE, _kick.y * _rise_scale)
# Retain the firing weapon’s multiplier while a holstered shot recovers.
var _rise_scale := 0.0
var _kick := Vector2.ZERO
var spread := 0.0
var shot_direction := Vector3.FORWARD
var _sight := 0.0
var _bloom := 0.0
var _recovery_tick := 0
var _pace := 0.0
var _reload_after_bolt := false
var _bolt_stowed := false
var _buffer := 0
var _rng := RandomNumberGenerator.new()


func reset(random_seed: int) -> void:
	_rng.seed = random_seed
	magazines = PackedInt32Array(Weapons.CAPACITY)
	reserves = PackedInt32Array(Weapons.RESERVE)
	delays.resize(Weapons.CAPACITY.size())
	delays.fill(0)
	kind = primary
	slot = Weapons.Slot.PRIMARY
	reload_left = 0
	draw_left = 0
	slash_left = 0
	cue = Cue.NONE
	clear_recoil()
	_pace = 0.0
	_sight = 0.0
	_bloom = 0.0
	_buffer = 0
	_reload_after_bolt = false
	_bolt_stowed = false
	spread = Weapons.HIP_CONE[kind]


# Hand the old primary back to the same pile without touching sidearm
# ammo, other cooldowns or the shot RNG. The incoming counts are exact.
func equip_drop(new_primary: Weapons.Kind, loaded: int, spare: int) -> void:
	assert(new_primary in [Weapons.Kind.RIFLE, Weapons.Kind.SNIPER] and new_primary != primary)
	magazines[primary] = 0
	reserves[primary] = 0
	primary = new_primary
	kind = primary
	slot = Weapons.Slot.PRIMARY
	magazines[kind] = loaded
	reserves[kind] = spare
	draw_left = Weapons.DRAW[kind]
	_reload_after_bolt = false
	cancel_aim()
	_bloom = 0.0
	clear_recoil()
	cue = Cue.DRAW


func clear_recoil() -> void:
	_kick = Vector2.ZERO
	_recovery_tick = 0


func can_aim() -> bool:
	return kind != Weapons.Kind.KNIFE and reload_left == 0 and draw_left == 0


func cancel_aim() -> void:
	_sight = 0.0
	_buffer = 0


func bolt_tick() -> int:
	if kind != Weapons.Kind.SNIPER or _bolt_stowed or draw_left > 0:
		return -1
	var elapsed: int = Weapons.INTERVAL[kind] - cooldown
	return elapsed if elapsed >= 0 and elapsed < Weapons.BOLT_END else -1


func bolt_active() -> bool:
	return bolt_tick() >= 0


func lowering_scope() -> bool:
	# Leave the reticle and hit feedback in view for the initial kick.
	return bolt_tick() >= 3


func busy() -> bool:
	return reload_left > 0 or draw_left > 0 or slash_left > 0 or bolt_active()


func kind_for_slot(index: int) -> Weapons.Kind:
	match index:
		Weapons.Slot.PRIMARY: return primary
		Weapons.Slot.SIDEARM: return Weapons.Kind.PISTOL
		Weapons.Slot.BLADE: return Weapons.Kind.KNIFE
	return kind


func draw(index: int) -> void:
	if index == slot or index < 0 or index > Weapons.Slot.BLADE:
		return
	slot = index as Weapons.Slot
	kind = kind_for_slot(index)
	_reload_after_bolt = false
	# Do not snap the hand onto a half-open bolt when reselecting the rifle.
	_bolt_stowed = kind == Weapons.Kind.SNIPER and cooldown > 0
	# A swap interrupts a reload before any transfer. Cooldowns keep counting
	# in the holster, so drawing after a shot cannot skip the action cycle.
	reload_left = 0
	slash_left = 0
	draw_left = Weapons.DRAW[kind]
	_bloom = 0.0
	cancel_aim()
	cue = Cue.DRAW


func advance(cmd: ActorCommand, movement: float, low: bool, grounded: bool) -> bool:
	cue = Cue.NONE
	for i in delays.size():
		if delays[i] > 0:
			delays[i] -= 1
	if draw_left > 0:
		draw_left -= 1
	if cmd.slot >= 0:
		draw(cmd.slot)
	if reload_left > 0:
		_reload_step()
	elif kind == Weapons.Kind.SNIPER:
		var elapsed := bolt_tick()
		if elapsed == Weapons.BOLT_LIFT:
			cue = Cue.BOLT_OPEN
		elif elapsed == Weapons.BOLT_CLOSE:
			cue = Cue.BOLT_CLOSE

	# Keep the player's hold/toggle intent while the bolt forces the sights down.
	var aiming := cmd.focus and can_aim() and not lowering_scope()
	if aiming:
		_sight = minf(_sight + 1.0 / (Tuning.HZ * Weapons.RAISE_TIME[kind]), 1.0)
	else:
		_sight = maxf(_sight - 1.0 / (Tuning.HZ * Tuning.ADS_OUT), 0.0)
	var blend := smoothstep(0.0, 1.0, _sight)
	_bloom = maxf(_bloom - 0.048, 0.0)
	# A stop settles over six ticks. Starting a run or leaving the ground
	# affects this shot immediately. No movement or mouse input is delayed.
	_pace = maxf(movement, _pace - 1.0 / Weapons.SETTLE_TICKS) if grounded else 1.0
	spread = _cone(blend, _pace, low, grounded)
	if not _kick.is_zero_approx():
		_recovery_tick += 1
		if _recovery_tick > Weapons.KICK_HOLD:
			var speed := minf(0.18, 0.025 * (_recovery_tick - Weapons.KICK_HOLD))
			_kick = _kick.move_toward(Vector2.ZERO, deg_to_rad(speed))
	if draw_left or reload_left:
		return false
	if kind == Weapons.Kind.KNIFE:
		if slash_left > 0:
			slash_left -= 1
			if slash_left == 0:
				shot_direction = cmd.forward()
				return true
		elif cmd.fire and cooldown == 0:
			delays[kind] = Weapons.INTERVAL[kind]
			slash_left = Weapons.SLASH_CONTACT
			cue = Cue.SLASH
		return false
	if (_reload_after_bolt or cmd.reload_weapon or (cmd.fire and ammo == 0)) and reserve > 0 and ammo < Weapons.CAPACITY[kind]:
		_reload_after_bolt = bolt_active()
		if _reload_after_bolt:
			return false
		reload_left = Weapons.RELOAD[kind]
		cancel_aim()
		return false
	if cmd.trigger:
		_buffer = 6
	elif _buffer > 0:
		_buffer -= 1
	if cooldown > 0 or not ((kind == Weapons.Kind.RIFLE and cmd.fire) or _buffer > 0):
		return false
	_buffer = 0
	if ammo == 0:
		if cmd.trigger:
			cue = Cue.DRY
		return false
	magazines[kind] -= 1
	_bolt_stowed = false
	delays[kind] = Weapons.INTERVAL[kind]
	_fire(cmd, blend, low)
	return true


func _reload_step() -> void:
	reload_left -= 1
	var elapsed: int = Weapons.RELOAD[kind] - reload_left
	if elapsed == roundi(Weapons.RELOAD[kind] * 0.22):
		cue = Cue.EJECT
	elif elapsed == roundi(Weapons.RELOAD[kind] * 0.64):
		cue = Cue.INSERT
	elif elapsed == roundi(Weapons.RELOAD[kind] * 0.81):
		cue = Cue.RACK
	if reload_left == 0:
		var amount := mini(Weapons.CAPACITY[kind] - ammo, reserve)
		magazines[kind] += amount
		reserves[kind] -= amount
		if amount > 0:
			cue = Cue.LOADED


func _cone(blend: float, movement: float, low: bool, grounded: bool) -> float:
	if kind == Weapons.Kind.KNIFE:
		return 0.0
	var angle := lerpf(Weapons.HIP_CONE[kind], Weapons.ADS_CONE[kind], blend)
	angle += movement * Weapons.MOVING_CONE[kind] * (1.0 - 0.66 * blend)
	angle += _bloom * (1.0 - 0.70 * blend)
	if not grounded:
		return angle + 4.0
	return angle * (0.73 if low else 1.0)


func _fire(cmd: ActorCommand, blend: float, low: bool) -> void:
	# Uniform disk perpendicular to the current camera axis. Commit the shot
	# first, then kick the view and the next shot together.
	var direction := Basis.from_euler(Vector3(
		clampf(cmd.pitch + recoil.y, -Tuning.PITCH_LIMIT, Tuning.PITCH_LIMIT), cmd.yaw + recoil.x, 0))
	var offset := Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf()) * tan(deg_to_rad(spread))
	shot_direction = (direction * Vector3(offset.x, offset.y, -1)).normalized()
	var lift: float = Weapons.KICK[kind] * (1.0 - 0.35 * blend) * (0.84 if low else 1.0)
	# Ease into automatic fire. The opening burst is predominantly vertical.
	# Sustained fire produces a little more horizontal travel and climb.
	var sustained := smoothstep(0.38, 1.58, _bloom) if kind == Weapons.Kind.RIFLE else 0.0
	lift *= 1.0 + 0.17 * sustained
	var side := 0.145 + 0.16 * sustained
	_rise_scale = Weapons.RISE_SCALE[kind]
	_kick.y = minf(deg_to_rad(2.8 - blend), _kick.y + deg_to_rad(lift))
	_kick.x = clampf(_kick.x + deg_to_rad(lift * _rng.randf_range(-side, side)), -0.012, 0.012)
	_recovery_tick = 0
	_bloom = minf(_bloom + 0.62, 2.1)
