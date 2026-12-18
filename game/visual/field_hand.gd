class_name FieldHand
extends MeshInstance3D

# Same four normalized shape channels on every preset. Hardware does the
# deformation. A zero weight vector is the relaxed firing / fore-end grip.
const MAGAZINE := Vector4(1, 0, 0, 0)
const BRACE := Vector4(0, 1, 0, 0)
const RELAX := Vector4(0, 0, 1, 0)
const DEVICE := Vector4(0, 0, 0, 1)
const SQUEEZE := Vector4(1, 0, 0, 0)
const HANDLE := Vector4(0, 1, 0, 0)
const POINT := Vector4(0, 0, 0, 1)
const TIP := Vector3(0.031, 0.042, -0.079)
var sleeve := MeshInstance3D.new()
var wrist: Vector3
var elbow: Vector3
var left: bool
var _last := Vector4.INF


func fit(right: bool, key: String, tier: int) -> void:
	left = not right
	var sign_x := 1.0 if right else -1.0
	wrist = Vector3(sign_x * 0.054, -0.020, 0.092)
	elbow = Vector3(sign_x * 0.239, -0.319, 0.012)
	var path := "res://assets/kit/"
	mesh = load(path + ("right_" if right else "left_") + str(tier) + ".res")
	sleeve.mesh = load(path + key + "_sleeve_" + str(tier) + ".res")
	_last = Vector4.INF


func pose(at: Transform3D, weights: Vector4) -> void:
	transform = at
	for i in 4:
		if not is_equal_approx(_last[i], weights[i]):
			set_blend_shape_value(i, weights[i])
	_last = weights
	# Keep the sleeve rooted under the cuff. Reaching or rolling the gun
	# rotates the wrist independently of the elbow below the camera.
	var root := wrist
	if left:
		# The support wrist rotates around the handguard in its rest pose.
		root.y -= 0.029 * (1.0 - weights.dot(Vector4.ONE))
	var base := at * root
	var axis := elbow - base
	var orientation := Basis.looking_at(-axis, Vector3.UP)
	var length := clampf(axis.length() / 0.425, 0.74, 1.36)
	sleeve.transform = Transform3D(orientation.scaled_local(Vector3(1, 1, length)), base)


func show_arm(enabled: bool) -> void:
	visible = enabled
	sleeve.visible = enabled
