class_name BloodSpray
extends MultiMeshInstance3D

# Each impact emits a few opaque, depth-tested droplets in one shared draw.
# No decals, raycasts, particle simulation or gameplay RNG. Low never builds
# the batch. Active slots stay packed at the front of the fixed buffer.
const LIFETIME := 0.24
var _burst := 0
var _count := 0
var _replace := 0
var _age := PackedFloat32Array()
var _position := PackedVector3Array()
var _velocity := PackedVector3Array()


func _init(quality: int) -> void:
	_burst = 12 if quality == Preferences.Quality.HIGH else 7
	var capacity := _burst * 6
	_age.resize(capacity)
	_position.resize(capacity)
	_velocity.resize(capacity)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var shape := MeshBatch.new()
	for i in 4:
		var a := Vector3.RIGHT.rotated(Vector3.UP, i * PI * 0.5)
		var b := Vector3.RIGHT.rotated(Vector3.UP, (i + 1) * PI * 0.5)
		shape.triangle(a, b, Vector3.UP * 1.3, Color("af2420"))
		shape.triangle(b, a, Vector3.DOWN * 2.3, Color("71131a"))
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = shape.mesh(mat)
	batch.instance_count = capacity
	multimesh = batch
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	clear()


func splash(point: Vector3, normal: Vector3, tick: int) -> void:
	var outward := Vector3.UP if normal.is_zero_approx() else normal.normalized()
	var axes := Basis(Quaternion(Vector3.UP, outward))
	for i in _burst:
		var slot := _count
		if _count == _age.size():
			slot = _replace
			_replace = (_replace + 1) % _age.size()
		else:
			_count += 1
		var angle := 2.4 * i + (tick % 29) * 0.37
		var radial := axes * Vector3(cos(angle), 0, sin(angle))
		var velocity := outward * (0.68 + (i % 3) * 0.39) + radial * (0.56 + (i % 5) * 0.38)
		_velocity[slot] = velocity + Vector3.UP * 0.62
		_position[slot] = point + outward * 0.028 + radial * 0.023
		_age[slot] = 0.0
		_place(slot)
	multimesh.visible_instance_count = _count
	show()
	set_process(true)


func _place(slot: int) -> void:
	var weight := 1.0 - smoothstep(0.09, LIFETIME, _age[slot])
	var radius := (0.011 + 0.004 * (slot % 4)) * weight
	var axis := _velocity[slot].normalized()
	var basis_drop := Basis(Quaternion(Vector3.UP, axis)).scaled(Vector3.ONE * radius)
	multimesh.set_instance_transform(slot, Transform3D(basis_drop, _position[slot]))


func _process(delta: float) -> void:
	var i := 0
	while i < _count:
		var dt := minf(0.016, delta) if _age[i] == 0.0 else delta
		_age[i] += dt
		if _age[i] >= LIFETIME:
			_count -= 1
			_age[i] = _age[_count]
			_position[i] = _position[_count]
			_velocity[i] = _velocity[_count]
			continue
		_velocity[i].y -= 9.8 * dt
		_position[i] += _velocity[i] * dt
		_place(i)
		i += 1
	if _count == 0:
		clear()
	else:
		multimesh.visible_instance_count = _count


func clear() -> void:
	_count = 0
	_replace = 0
	multimesh.visible_instance_count = 0
	hide()
	set_process(false)
