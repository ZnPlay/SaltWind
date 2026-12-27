class_name ZoneBeacon
extends Node3D

# The painted ring stays at the site. Its sibling device only appears
# where an installation completed and never adds a physics collider.
const METAL := Color("61615a")
const SEAL := Color("292f31")
const DUST := Color("b6a790")
const WHITE := Color("eee7ca")
var _state := -2
var _index: int
var _layout: MarketLayout
var _lamp := StandardMaterial3D.new()
var _paint := StandardMaterial3D.new()


func build(marker: Node3D, index: int, layout: MarketLayout) -> void:
	_index = index
	_layout = layout
	scale = Vector3.ONE * 0.72
	marker.add_child(self)
	var rim := marker.get_child(0) as MeshInstance3D
	var factor := Tuning.PLANT_RADIUS / float(layout.source.zone_radius)
	rim.scale = Vector3(factor, 1.0, factor)
	rim.material_override = _paint
	_paint_terrace(marker)
	rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_paint.roughness = 1.0
	var cover := MeshBatch.new()
	cover.column(Vector3.UP * 0.011, 0.022, 0.513, 0.489, SEAL, 24)
	cover.column(Vector3.UP * 0.026, 0.013, 0.488, 0.476, METAL, 24)
	cover.column(Vector3.UP * 0.036, 0.009, 0.397, 0.391, SEAL, 24)
	cover.box(Vector3.UP * 0.043, Vector3(0.381, 0.036, 0.283), DUST)
	cover.box(Vector3.UP * 0.064, Vector3(0.354, 0.015, 0.257), METAL)
	for i in 12:
		var b := Basis(Vector3.UP, i * TAU / 12.0)
		cover.column(b * Vector3(0, 0.034, 0.443), 0.019, 0.024, 0.021, SEAL, 6)
		cover.box(b * Vector3(0, 0.041, 0.330), Vector3(0.092, 0.01, 0.049), WHITE, b)
	var indicators := MeshBatch.new()
	for i in 5:
		var stripe := Vector3((i - 2) * 0.062, 0.073, 0)
		cover.box(stripe, Vector3(0.052, 0.013, 0.173), SEAL)
		indicators.box(stripe + Vector3.UP * 0.009, Vector3(0.035, 0.009, 0.152), WHITE)
	cover.attach(self, "ServicePlate").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lamp.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	indicators.attach(self, "Status", _lamp).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	refresh(-1, 0)


# Only the front of the site's terrace crosses the circle. Build the
# stripe from pairs of points at the same X, so both sit on the ramp
# instead of floating or disappearing under it between horizontal slices.
func _paint_terrace(marker: Node3D) -> void:
	var arc := MeshBatch.new()
	var center := _layout.zone_center(_index)
	var terrace := _layout.terraces[_index]
	var direction := signf(terrace.center().z - center.z)
	var edge := terrace.rect.position.y if direction > 0.0 else terrace.rect.end.y
	var depth := absf(edge - center.z)
	var radius := Tuning.PLANT_RADIUS
	if depth >= radius:
		return
	var span := sqrt(radius * radius - depth * depth)
	var inset := radius - 0.25
	const SEGMENTS := 48
	var previous_inner := Vector3.ZERO
	var previous_outer := Vector3.ZERO
	for i in SEGMENTS + 1:
		var x := direction * lerpf(span, -span, float(i) / SEGMENTS)
		var y := _layout.elevation(center.x + x, edge) + 0.025
		var outer := Vector3(x, y, direction * sqrt(radius * radius - x * x))
		var inner := Vector3(x, y, direction * sqrt(maxf(depth * depth, inset * inset - x * x)))
		if i == 1:
			arc.triangle(previous_inner, inner, outer, WHITE)
		elif i == SEGMENTS:
			arc.triangle(previous_inner, inner, previous_outer, WHITE)
		elif i > 1:
			arc.quad(previous_inner, inner, outer, previous_outer, WHITE)
		previous_inner = inner
		previous_outer = outer
	var stripe := arc.attach(marker, "TerraceRing", _paint)
	stripe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func refresh(site: int, tick: int, device := Vector3.INF) -> void:
	if _state != site:
		_state = site
		visible = _state == _index and device.is_finite()
		if visible:
			global_position = device
			var rise := _layout.elevation(device.x + 0.05, device.z) - _layout.elevation(device.x - 0.05, device.z)
			rotation.z = atan2(rise, 0.10)
			reset_physics_interpolation()
		_paint.albedo_color = Color("69a7a3") if _index == 0 else Color("cc8653")
		if site >= 0:
			_paint.albedo_color = Color("e8b459") if _index == site else Color("938877")
		_lamp.albedo_color = _paint.albedo_color
	if _state == _index:
		var blink := pow(1.0 - (tick % Tuning.HZ) / float(Tuning.HZ), 3.0)
		_lamp.albedo_color = Color("d35a22").lerp(Color("fff7ca"), blink)
