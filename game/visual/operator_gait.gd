class_name OperatorGait
extends RefCounted

# Targets are expressed in the actor's yaw space. A foot in contact is
# transported by the inverse *actual* displacement, not commanded speed.
# Heel/toe roll then pivots around the corresponding edge of the boot.
class Foot:
	var floor_point := Vector3.ZERO
	var planted := false
	var heading := 0.0
	var pitch := 0.0
	var lift := 0.0
	var ankle := Vector3.ZERO
	var basis := Basis.IDENTITY

const ANKLE := 0.098
const HEEL := Vector3(0, -ANKLE, 0.095)
const TOE := Vector3(0, -ANKLE, -0.193)
const STEP_TIME := 9
const LOWER := 0.417
var feet: Array[Foot] = [Foot.new(), Foot.new()]
var cycle := Stride.START
var motion := 0.0
var drop := 0.0
var _preview_step := 0
var twist := 0.0
var lean := Vector2.ZERO
var turn := 0.0
var landing := 0.0
var _coast := Vector3.ZERO
var _descent := 0.0
var hips := Vector3.ZERO
var heading := 0.0
var pelvis := Basis.IDENTITY
var _direction := Vector3.FORWARD
var _last_yaw := 0.0
var _step_left := 0
var _adjust := 0
var _backpedal := false


func reset(yaw: float) -> void:
	_last_yaw = yaw
	_direction = Vector3.FORWARD
	_backpedal = false
	motion = 0
	drop = 0
	_preview_step = 0
	cycle = Stride.START
	heading = 0
	twist = 0.0
	lean = Vector2.ZERO
	turn = 0.0
	landing = 0.0
	_coast = Vector3.ZERO
	_descent = 0.0
	_step_left = 0
	for i in 2:
		var side := i * 2.0 - 1.0
		var foot := feet[i]
		foot.floor_point = _idle(side)
		foot.heading = -side * 0.14
		foot.pitch = 0
		foot.lift = 0
		foot.planted = true


func update(distance: float, low: bool, yaw: float, travel: Vector3, normal: Vector3,
		airborne: bool, step_cycle: float, stance: float) -> void:
	var speed := minf(distance * Tuning.HZ, Tuning.SPRINT_SPEED)
	var running := smoothstep(Tuning.WALK_SPEED, Tuning.SPEED, speed)
	var moving := speed >= 0.06 and not airborne
	var delta := angle_difference(_last_yaw, yaw)
	_last_yaw = yaw
	var length := Stride.length_at(speed, low)
	if step_cycle >= 0.0:
		cycle = step_cycle
	elif moving:
		cycle = fposmod(cycle + distance / length, 2.0)
	# Actors supply the physics pose. Standalone animation previews
	# advance by the same amount without needing a collision body.
	if stance >= 0.0:
		drop = stance
	else:
		_preview_step = Stride.advance_stance(_preview_step, low)
		drop = Stride.stance_at(_preview_step)
	motion = move_toward(motion, minf(1.0, speed) if moving else 0.0, 0.15)
	var change := Vector3.ZERO
	if moving:
		_direction = Vector3(travel.x, 0, travel.z).normalized().rotated(Vector3.UP, -yaw)
		change = _direction * distance
		# Hysteresis prevents a sideways runner from alternating between
		# forward and backward strides while tracking a moving opponent.
		if absf(_direction.z) > 0.22:
			_backpedal = _direction.z > 0
	_transfer_weight(change, delta, travel.y, airborne)
	var facing := -_direction if _backpedal else _direction
	var bearing := clampf(atan2(-facing.x, -facing.z), -1.12, 1.12) if moving else 0.0
	heading = rotate_toward(heading - delta, bearing, 0.137)
	heading = clampf(heading, -1.21, 1.21)
	var contact := lerpf(0.50, 0.35 / length, running)
	var beat := (cycle - contact) * PI
	twist = sin(beat) * motion
	var bob := lerpf(0.018, -0.029, running) * cos(beat * 2.0)
	# Sit behind the heels when crouched. Putting the hips over a trailing
	# boot on a deep crouch would force that knee through the ground.
	hips = Vector3(-0.021 * cos(beat) * motion, OperatorRig.HIP - LOWER * drop
		- landing * 0.042 + motion * (bob - 0.042 - running * 0.008) * (1.0 - 0.76 * drop),
		0.054 + 0.145 * drop - 0.016 * motion)
	pelvis = Basis(Vector3.UP, heading + twist * 0.092)
	for foot in feet:
		foot.floor_point = foot.floor_point.rotated(Vector3.UP, -delta) - change
		foot.heading = wrapf(foot.heading - delta, -PI, PI)
	if moving:
		_step_left = 0
		for i in 2:
			_stride(feet[i], i * 2.0 - 1, fposmod(cycle + i, 2.0), length, contact, running)
	elif airborne:
		_step_left = 0
		for i in 2:
			var foot := feet[i]
			foot.planted = false
			var air_pose := Vector3(-0.132 if i == 0 else 0.132, 0, -0.146 if i == 0 else 0.227)
			foot.floor_point = foot.floor_point.move_toward(air_pose, 0.058)
			foot.lift = move_toward(foot.lift, 0.158 if i == 0 else 0.053, 0.039)
			foot.pitch = move_toward(foot.pitch, -0.19 if i == 0 else -0.39, 0.124)
			foot.heading = rotate_toward(foot.heading, heading, 0.1)
	else:
		_settle()
	for i in 2:
		_place(feet[i], i * 2.0 - 1, normal)


# Compare actual travel to a short history in the same yaw space. A stop
# or reversal loads the opposite leg without moving planted boots or
# delaying a command. Turning the view alone does not create acceleration.
func _transfer_weight(change: Vector3, yaw_delta: float, rise: float, airborne: bool) -> void:
	var pace := change * (float(Tuning.HZ) / Tuning.SPEED)
	_coast = _coast.rotated(Vector3.UP, -yaw_delta).lerp(pace, 0.18)
	var push := (pace - _coast).limit_length(1.0)
	turn = lerpf(turn, clampf(yaw_delta / Tuning.TURN_PER_TICK, -1.0, 1.0), 0.22)
	var side := 0.045 * pace.x + 0.105 * push.x - 0.073 * turn * motion
	var forward := -0.041 * pace.z - 0.15 * push.z
	lean = lean.lerp(Vector2(side, forward) * (1.0 - 0.48 * drop), 0.27)
	if airborne:
		_descent = clampf(-rise * Tuning.HZ / 5.2, 0.0, 1.0)
		landing = 0.0
	elif _descent > 0.0:
		landing = _descent
		_descent = 0.0
	else:
		landing = move_toward(landing, 0.0, 0.105)


func _stride(foot: Foot, side: float, phase: float, length: float, contact: float, running: float) -> void:
	var on_ground := phase < 2.0 * contact
	var progress := (phase - 2.0 * contact) / (2.0 - 2.0 * contact)
	var advance := contact - phase
	var lift := 0.0
	var roll := 0.0
	var power := lerpf(0.65, 1.0, running) * (1.0 - drop * 0.58)
	if on_ground:
		var stance := phase / (2.0 * contact)
		roll = 0.12 * (1.0 - smoothstep(0, 0.22, stance)) - 0.34 * smoothstep(0.68, 1.0, stance)
	else:
		# Match ground velocity on departure and landing (cubic Hermite).
		var u := progress
		advance = contact * (2.0 * smoothstep(0, 1, u) - 1.0) \
			- (2.0 - 2.0 * contact) * u * (1.0-u) * (1.0-2.0*u)
		lift = sin(PI*u) * lerpf(0.063, 0.174, running) * (1.0 - 0.35 * drop)
		roll = -0.34 - 0.47 * smoothstep(0, 0.25, u) + 0.93 * smoothstep(0.25, 0.86, u)
	var sideways := absf(_direction.x)
	var width := 0.101 + 0.055 * drop + 0.068 * sideways
	var base := Vector3(side * width, 0, 0).rotated(Vector3.UP, heading)
	base.z += 0.035 - 0.058 * drop
	var target := base + _direction * (length * advance)
	var aligned := foot.floor_point.distance_squared_to(target) < 0.038
	var locked := on_ground and foot.planted and aligned and foot.floor_point.length_squared() < 0.27
	if not locked:
		foot.floor_point = foot.floor_point.move_toward(target, 0.184)
		foot.heading = rotate_toward(foot.heading, heading - side * 0.081, 0.22)
	foot.planted = on_ground
	foot.lift = move_toward(foot.lift, lift * motion, 0.075)
	var direction := -0.46 if _backpedal else 1.0
	foot.pitch = move_toward(foot.pitch, roll * power * direction * motion, 0.25)


func _idle(side: float) -> Vector3:
	return Vector3(side * (0.177 + 0.047 * drop), 0, 0.054 - 0.028 * drop + side * (0.094 + 0.046 * drop))


# Catch the trailing boot first. A stationary turn repositions one foot
# at a time while the upper body can continue to aim independently.
func _settle() -> void:
	if _step_left == 0:
		var worst := 0.035
		for i in 2:
			var foot := feet[i]
			var side := i * 2.0 - 1
			var error := foot.floor_point.distance_to(_idle(side)) + 0.24 * absf(foot.heading + side * 0.14)
			if error > worst or foot.lift > 0.02:
				_adjust = i
				worst = error
				_step_left = STEP_TIME
	for i in 2:
		var foot := feet[i]
		var side := i * 2.0 - 1
		var adjust := _step_left > 0 and i == _adjust
		foot.pitch = move_toward(foot.pitch, 0.0, 0.19)
		foot.planted = not adjust
		if adjust:
			var amount := 1.0 / _step_left
			foot.floor_point = foot.floor_point.lerp(_idle(side), amount)
			foot.heading = lerp_angle(foot.heading, -side * 0.14, amount)
		var lift := 0.048 * sin(PI * (_step_left - 1) / STEP_TIME) if adjust else 0.0
		foot.lift = move_toward(foot.lift, lift, 0.05)
	_step_left = maxi(0, _step_left - 1)


func _place(foot: Foot, side: float, normal: Vector3) -> void:
	# A change in direction or an abrupt stop may leave the old contact
	# outside anatomical reach. Step clear instead of crossing the knees.
	var local := pelvis.transposed() * (foot.floor_point - Vector3(hips.x, 0, hips.z))
	local.x = side * maxf(0.079, local.x * side)
	local.z = minf(local.z, lerpf(0.53, 0.117, drop))
	# Beyond this reach the trailing ankle would pull the pelvis down
	# while the jacket is still following the head through a sharp turn.
	local = local.limit_length(0.435)
	foot.floor_point = pelvis * local + Vector3(hips.x, 0, hips.z)
	var terrain := Basis(Quaternion(Vector3.UP, normal))
	var forward := terrain * Basis(Vector3.UP, foot.heading)
	var roll := Basis(Vector3.RIGHT, foot.pitch)
	var pivot := TOE if foot.pitch < 0 else HEEL
	foot.basis = forward * roll
	var at := foot.floor_point
	# move_and_slide reports the surface under the movement capsule. Use
	# that plane for both soles, including the height of a capsule on grade.
	at.y = (ANKLE - Tuning.RADIUS * (1.0 - normal.y) - at.x * normal.x - at.z * normal.z) / normal.y
	foot.ankle = at + forward * (pivot - roll * pivot) + normal * foot.lift
	var hip := hips + pelvis.x * (side * OperatorRig.HALF_WIDTH)
	var horizontal := Vector2(foot.ankle.x - hip.x, foot.ankle.z - hip.z)
	var reach := OperatorRig.SEGMENT * 1.993
	hips.y = minf(hips.y, foot.ankle.y + sqrt(maxf(0, reach*reach - horizontal.length_squared())))
