class_name MarketMap
extends Node3D

@export var source_hash: String
var layout := MarketLayout.new()
var valid := false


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
	$Detail.visible = enabled
	# Never remove collision or a landmark. Only the thin inlays, shutters,
	# hooks and individual tile ornaments are range limited.
	for trim: MeshInstance3D in $Fittings.get_children():
		trim.visibility_range_end = 46.0 if enabled else 26.0
		trim.visibility_range_end_margin = 3.0
		trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for front: MeshInstance3D in $Facades.get_children():
		front.cast_shadow = (GeometryInstance3D.SHADOW_CASTING_SETTING_ON if enabled
			else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
