class_name ZoneBeacon
extends Node3D

# The painted ring stays at the site. Its sibling device only appears
# where an installation completed and never adds a physics collider.
const WHITE := Color("eee7ca")
var _state := -2
var _shell := MeshInstance3D.new()
var _quality := -1
var _index: int
var _layout: MarketLayout
var _terrace_ring: MeshInstance3D
var _lamp := StandardMaterial3D.new()
var _paint := StandardMaterial3D.new()


func build(marker: Node3D, index: int, layout: MarketLayout, quality := Preferences.Quality.LOW) -> void:
	_index = index
	_layout = layout
	marker.add_child(self)
	var rim := marker.get_child(0) as MeshInstance3D
	rim.material_override = _paint
	_paint_terrace(marker)
	rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_paint.roughness = 1.0
	_shell.name = "Capsule"
	add_child(_shell)
	_shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lamp.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var indicators := MeshInstance3D.new()
	indicators.name = "Status"
	indicators.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	indicators.mesh = SiteDevice.lights(_lamp)
	add_child(indicators)
	# Keep the cradle grounded on ramps and on Low without a shadow map.
	var patch := MeshBatch.new()
	patch.face(Vector3.UP * 0.009, Vector3.RIGHT * 0.415, Vector3.FORWARD * 0.415, Color.WHITE)
	var contact := ShaderMaterial.new()
	contact.shader = preload("res://game/visual/contact.gdshader")
	contact.set_shader_parameter("district", preload("res://assets/materials/district.res"))
	var shade := patch.attach(self, "Contact", contact)
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shade.scale.x = 1.22
	apply_quality(quality)
	reset_site()


func apply_quality(quality: int) -> void:
	if _quality != quality:
		_quality = quality
		_shell.mesh = SiteDevice.casing(quality)


# Only the front of the site's terrace crosses the circle. Build the
# stripe from pairs of points at the same X, so both sit on the ramp
# instead of floating or disappearing under it between horizontal slices.
func _paint_terrace(marker: Node3D) -> void:
	var arc := MeshBatch.new()
	var center := _layout.center(_layout.source.zones[_index])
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
	_terrace_ring = arc.attach(marker, "TerraceRing", _paint)
	_terrace_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func reset_site() -> void:
	_terrace_ring.visible = _layout.active_sites[_index] == _layout.source.zones[_index]
	refresh(-1, 0)


func refresh(site: int, tick: int, device := Vector3.INF, left := 0) -> void:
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
		var interval := DemolitionRules.pulse_interval(left)
		var elapsed := posmod(-left, interval) if left > 0 else tick % interval
		var blink := pow(1.0 - elapsed / float(interval), 3.0)
		_lamp.albedo_color = Color("d35a22").lerp(Color("fff7ca"), blink)
