class_name SurfaceImpacts
extends Node3D

# Shared opaque meshes. The fixed pools are recycled even under sustained fire,
# and idle chips never run a per-frame callback.
const DURATION := 0.19
const BURSTS := 10
const MARKS := 24
var _marks: Array[MeshInstance3D] = []
var _chips: Array[MeshInstance3D] = []
var _age := PackedFloat32Array()
var _start := PackedVector3Array()
var _next_mark := 0
var _next_chip := 0


func _ready() -> void:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var scar := MeshBatch.new()
	var chips := MeshBatch.new()
	for i in 13:
		var a := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 13)
		var b := Vector3.RIGHT.rotated(Vector3.UP, (i + 1) * TAU / 13)
		var r1 := 0.040 + 0.009 * cos(i * 5.0 * TAU / 13)
		var r2 := 0.040 + 0.009 * cos((i + 1) * 5.0 * TAU / 13)
		scar.triangle(Vector3.ZERO, a * 0.021, b * 0.021, Color("312e29"))
		scar.quad(a * 0.021, a * r1, b * r2, b * 0.021, Color("685e52"), Color("998871"))
		var origin := a * (0.036 + 0.019 * (i % 4)) + Vector3.UP * (0.016 + 0.023 * (i % 5))
		var axis := origin.normalized()
		var edge := axis.cross(Vector3.UP).normalized() * 0.006
		chips.triangle(origin - edge, origin + axis * 0.027, origin + edge,
			Color("ffdd9f") if i % 3 == 0 else Color("c7b493"))
	var ring := scar.mesh(mat)
	var cloud := chips.mesh(mat)
	for i in MARKS:
		_marks.append(_item(ring, 25.0))
	for i in BURSTS:
		_chips.append(_item(cloud, 44.0))
		_age.append(DURATION)
		_start.append(Vector3.ZERO)
	set_process(false)


func _item(shape: Mesh, distance: float) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = shape
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	item.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	item.visibility_range_end = distance
	item.hide()
	add_child(item)
	return item


func strike(point: Vector3, normal: Vector3, leave_mark: bool) -> void:
	var rotation := Basis(Quaternion(Vector3.UP, normal)) * Basis(Vector3.UP, _next_chip * 2.3)
	var origin := point + normal * 0.006
	if leave_mark:
		var mark := _marks[_next_mark]
		mark.transform = Transform3D(rotation, origin)
		mark.show()
		_next_mark = (_next_mark + 1) % MARKS
	var i := _next_chip
	_next_chip = (i + 1) % BURSTS
	_chips[i].transform = Transform3D(rotation, origin)
	_chips[i].show()
	_age[i] = 0.0
	_start[i] = origin
	set_process(true)


func _process(delta: float) -> void:
	var active := false
	for i in BURSTS:
		if _age[i] >= DURATION:
			continue
		_age[i] += minf(0.016, delta) if _age[i] == 0.0 else delta
		var t := _age[i]
		var chips := _chips[i]
		if t >= DURATION:
			chips.hide()
		else:
			active = true
			chips.scale = Vector3.ONE * (0.63 + 10.5 * t)
			chips.position = _start[i] + Vector3.DOWN * (4.9 * t * t)
	if not active:
		set_process(false)


func clear() -> void:
	for item in _marks:
		item.hide()
	for item in _chips:
		item.hide()
	_age.fill(DURATION)
	set_process(false)
