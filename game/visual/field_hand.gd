class_name FieldHand
extends MeshInstance3D

# Normalized shape channels. The first row belongs to the support hand,
# the second to the firing hand. Zero is the hold on the rail / trigger.
const MAGAZINE := Vector4(1, 0, 0, 0)
const BRACE := Vector4(0, 1, 0, 0)
const RELAX := Vector4(0, 0, 1, 0)
const DEVICE := Vector4(0, 0, 0, 1)
# The support glove has a fifth target for the curled knife guard.
const GUARD := 4
# Combine the wrap and the narrower terminal pinch for the P-12 floorplate.
const FLOORPLATE := Vector4(0.37, 0, 0, 0.63)
const LATCH := Vector4(0.57, 0, 0, 0.43)
const SQUEEZE := Vector4(1, 0, 0, 0)
const HANDLE := Vector4(0, 1, 0, 0)
const CYCLE := Vector4(0, 0, 1, 0)
const POINT := Vector4(0, 0, 0, 1)

# Reference point on the pad of the index finger and grip center on the bolt.
const TIP := Vector3(0.0381, 0.042, -0.0768)
const BOLT_CENTER := Vector3(0.0035, 0.0225, -0.0045)
const LONG_GRIP := Vector3(0, -0.151, 0.048)
const SIDEARM_GRIP := Vector3(0, -0.117, 0.043)
const TRIGGER_WRIST := Vector3(0.007, -0.0155, 0.088)
const HANDLE_WRIST := Vector3(0.007, -0.0315, 0.077)
const RELAXED_WRIST := Vector3(-0.052, -0.0195, 0.094)
# The uniform uses the narrower, unmodified third-person cuff.
const RAIL_ROLL := -0.18
const RAIL_WRIST := Vector3(-0.0815, -0.0668, 0.0313)
const SUPPORT_WRIST := Vector3(-0.0525, -0.0785, 0.0410)
const FOREARM := 0.300
const UPPER_ARM := 0.325
const WRIST_LIMIT := PI / 6.0

var sleeve := MeshInstance3D.new()
var wrist: Vector3
var elbow: Vector3
var left: bool
var _last := Vector4.INF
var _guard := 0.0
var _side := 1.0
var _shoulder: Vector3
var _pole: Vector3


# Shared timing for the player's view and the carried magazine. Fully
# inserted at the ejection and insertion cues, clear of the well in between.
static func exchange(t: float) -> float:
	return smoothstep(0.22, 0.43, t) - smoothstep(0.46, 0.64, t)


func fit(right: bool, key: String, tier: int) -> void:
	left = not right
	_side = 1.0 if right else -1.0
	_shoulder = Vector3(_side * 0.205, -0.184, 0.095)
	_pole = Vector3(_side * 0.29, -1.0, 0.08)
	var path := "res://assets/kit/"
	mesh = load(path + ("right_" if right else "left_") + str(tier) + ".res")
	sleeve.mesh = load(path + key + "_sleeve_" + str(tier) + ".res")
	_last = Vector4.INF


func pose(at: Transform3D, weights: Vector4, guard := 0.0) -> void:
	if weights == _last and guard == _guard and transform == at:
		return
	transform = at
	if weights != _last or guard != _guard:
		if left and (_last == Vector4.INF or guard != _guard):
			set_blend_shape_value(GUARD, guard)
			_guard = guard
		for i in 4:
			if not is_equal_approx(_last[i], weights[i]):
				set_blend_shape_value(i, weights[i])
		wrist = _cuff(weights, guard)
		_last = weights
	_pose_sleeve(at)


# Centers of the second ring after subdivision, rounded to half a millimeter.
# Guard and Relax use the same heel. A knife grip seats the wrist lower.
func _cuff(w: Vector4, guard := 0.0) -> Vector3:
	if not left:
		return TRIGGER_WRIST + (Vector3(0.052, -0.0195, 0.094) - TRIGGER_WRIST) * w.z \
			+ (HANDLE_WRIST - TRIGGER_WRIST) * w.y
	var rail := SUPPORT_WRIST
	return rail + (Vector3(-0.062, -0.0285, 0.092) - rail) * w.x \
		+ (Vector3(-0.0415, -0.0245, 0.088) - rail) * w.y \
		+ (RELAXED_WRIST - rail) * (w.z + guard) \
		+ (Vector3(-0.0745, -0.0435, 0.084) - rail) * w.w


func _pose_sleeve(at: Transform3D) -> void:
	# Solve the elbow on the shoulder-to-wrist plane. The shoulder is a
	# soft target in camera space so a tight reach can still keep the gun
	# fixed and the forearm aligned with the palm. Never scale the cuff.
	var base := at * wrist
	var reach := _shoulder - base
	var distance := clampf(reach.length(), 0.085, 0.600)
	var direction := reach.normalized()
	var down := (_pole - direction * _pole.dot(direction)).normalized()
	var along := (distance * distance + FOREARM * FOREARM - UPPER_ARM * UPPER_ARM) / (2.0 * distance)
	var depth := sqrt(maxf(0.0, FOREARM * FOREARM - along * along))
	var axis := (direction * along + down * depth).normalized()
	var palm := Vector3(-0.040, -0.004, 0.036) if left else Vector3(0.008, 0.029, 0.034)
	if left:
		# The base pose carries the rifle. Follow the knuckles as its
		# remaining weight fades during a magazine exchange.
		var rail := 1.0 - _last.dot(Vector4.ONE) - _guard
		palm = palm.lerp(Vector3(-0.040, 0.0, 0.003), rail)
	elif _last == HANDLE:
		palm = Vector3(0.032, 0.002, 0.019)
	var tangent := at.basis * palm.direction_to(wrist)
	var bend := tangent.angle_to(axis)
	if bend > WRIST_LIMIT:
		axis = tangent.slerp(axis, WRIST_LIMIT / bend).normalized()
	elbow = base + axis * FOREARM
	var roll := Vector3(_side * 0.08, 1.0, 0.0) + at.basis.y * 0.55
	sleeve.transform = Transform3D(Basis.looking_at(-axis, roll.normalized()), base)


func show_arm(enabled: bool) -> void:
	visible = enabled
	sleeve.visible = enabled
