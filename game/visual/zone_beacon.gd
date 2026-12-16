class_name ZoneBeacon
extends Node3D

# Non-solid, low-profile salt crystal dial. All points inside the ring are equivalent.
var _crystal: MeshInstance3D
var _rim: MeshInstance3D
var _state := -2
var _index: int
var _material := StandardMaterial3D.new()


func build(marker: Node3D, index: int) -> void:
	_index = index
	_rim = marker.get_child(0)
	marker.add_child(self)
	var plinth := MeshBatch.new()
	plinth.column(Vector3(0, 0.025, 0), 0.05, 0.64, 0.57, Color("334951"), 12)
	plinth.column(Vector3(0, 0.058, 0), 0.02, 0.56, 0.51, Color("d49c54"), 12)
	plinth.column(Vector3(0, 0.075, 0), 0.02, 0.46, 0.46, Color("163944"), 12)
	for i in 12:
		var axis := Basis(Vector3.UP, i * TAU / 12.0)
		plinth.box(axis.z * 0.42 + Vector3.UP * 0.09, Vector3(0.031, 0.021, 0.135), Color("ffdd8f"), axis)
	plinth.attach(self, "SunDial")
	var shine := MeshBatch.new()
	shine.column(Vector3.UP * 0.084, 0.18, 0.114, 0.0, Color.WHITE, 6)
	shine.column(Vector3.DOWN * 0.086, 0.16, 0.0, 0.114, Color.WHITE, 6)
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_crystal = shine.attach(self, "Salt", _material)
	_crystal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rim.material_override = _material
	refresh(-1, 0)


func refresh(site: int, tick: int) -> void:
	if site != _state:
		_state = site
		_material.albedo_color = Color("59fff1") if _index == 0 else Color("ff8845")
		if site >= 0:
			_material.albedo_color = Color("ffca51") if _index == site else Color("877f70")
	var live := _state == _index
	_crystal.rotation.y = tick * (0.045 if live else 0.014)
	_crystal.position.y = (0.49 if live else 0.33) + sin(tick * 0.045) * 0.04
	if live:
		_material.albedo_color = Color("ffae27").lerp(Color("fff5b4"), pow(1.0 - (tick % 60) / 60.0, 3.0))
