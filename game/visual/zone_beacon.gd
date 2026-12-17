class_name ZoneBeacon
extends Node3D

# The plate sits flush with the paving. It never acts as an extra target or
# affects reach. Rules still use the entire four-metre circle from the layout.
const METAL := Color("61615a")
const SEAL := Color("292f31")
const DUST := Color("b6a790")
const WHITE := Color("eee7ca")
var _state := -2
var _index: int
var _lamp := StandardMaterial3D.new()
var _paint := StandardMaterial3D.new()


func build(marker: Node3D, index: int) -> void:
	_index = index
	marker.add_child(self)
	var rim := marker.get_child(0) as MeshInstance3D
	rim.material_override = _paint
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


func refresh(site: int, tick: int) -> void:
	if _state != site:
		_state = site
		_paint.albedo_color = Color("69a7a3") if _index == 0 else Color("cc8653")
		if site >= 0:
			_paint.albedo_color = Color("e8b459") if _index == site else Color("938877")
		_lamp.albedo_color = _paint.albedo_color
	if _state == _index:
		var blink := pow(1.0 - (tick % Tuning.HZ) / float(Tuning.HZ), 3.0)
		_lamp.albedo_color = Color("d35a22").lerp(Color("fff7ca"), blink)
