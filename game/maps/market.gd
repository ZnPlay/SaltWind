class_name MarketMap
extends Node3D

const BAKED_LIGHT := "res://game/maps/whitewell.lmbake"
const Surfaces = preload("res://game/maps/surfaces.gd")

@export var source_hash: String
var layout := MarketLayout.new()
var valid := false
var _relief: ShaderMaterial


func _ready() -> void:
	if not layout.read():
		push_error(layout.error)
		return
	if source_hash != FileAccess.get_sha256(MarketLayout.PATH):
		push_error("Whitewell JSON has changed. Run tools/build_map.gd.")
		return
	valid = true


func navigation_ready() -> bool:
	if not valid or not is_inside_tree():
		return false
	var map := get_world_3d().navigation_map
	# A nonzero iteration can still describe an empty or previous scene.
	if NavigationServer3D.map_get_iteration_id(map) == 0:
		return false
	return NavigationServer3D.map_get_closest_point_owner(map, layout.center("A")) == $Navigation.get_rid()


func show_medium_detail(enabled: bool) -> void:
	# Load the optional lightmap only on demand. Keeping a direct dependency
	# in the packed scene would upload it even on the default low preset.
	var light: LightmapGI = $Lightmap
	if enabled and not light.light_data:
		light.light_data = load(BAKED_LIGHT) as LightmapGIData
	elif not enabled and light.light_data:
		light.light_data = null
	if enabled and not _relief:
		_relief = Surfaces.masonry(true)
	$Masonry.material_override = _relief if enabled else null
	light.visible = enabled
	$Detail.visible = enabled
	# Ground, facade silhouettes and landmarks persist on both presets.
	# The cache already contains the fixed afternoon light. No shadow pass on low.
	for trim: MeshInstance3D in $Fittings.get_children():
		trim.visibility_range_end = 35.0 if enabled else 16.0
		trim.visibility_range_end_margin = 3.0
		trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for front: MeshInstance3D in $Facades.get_children():
		front.cast_shadow = (GeometryInstance3D.SHADOW_CASTING_SETTING_ON if enabled
			else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
