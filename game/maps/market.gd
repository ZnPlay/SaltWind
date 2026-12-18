class_name MarketMap
extends Node3D

# Paths only: no optional vertex buffers or scene nodes on Low.
const LAYERS := ["res://game/maps/baked/balconies.scn", "res://game/maps/baked/carpentry.scn"]
const BAKED_LIGHT := "res://game/maps/whitewell.lmbake"
const Surfaces = preload("res://game/maps/surfaces.gd")

@export var source_hash: String
var layout := MarketLayout.new()
var valid := false
var _extras: Array[Node3D] = []


func _ready() -> void:
	if not layout.read():
		push_error(layout.error)
		return
	if source_hash != FileAccess.get_sha256(MarketLayout.PATH):
		push_error("Whitewell JSON has changed. Run tools/build_map.gd.")
		return
	valid = true
	if WorldLight.front_to_back():
		_prime_depth($Masonry)


# Fill depth from the same 458 triangles before shading the covered shops,
# alleys and paving. Reuse the vertex buffers and the exact wall transform.
func _prime_depth(block: MeshInstance3D) -> void:
	var flat := StandardMaterial3D.new()
	flat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flat.disable_fog = true
	flat.albedo_color = Color("baa584")
	flat.render_priority = -1
	var solid := MeshInstance3D.new()
	solid.name = "StreetDepth"
	solid.mesh = block.mesh
	solid.material_override = flat
	solid.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	solid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	block.add_child(solid)


func navigation_ready() -> bool:
	if not valid or not is_inside_tree():
		return false
	var map := get_world_3d().navigation_map
	# A nonzero iteration can still describe an empty or previous scene.
	if NavigationServer3D.map_get_iteration_id(map) == 0:
		return false
	return NavigationServer3D.map_get_closest_point_owner(map, layout.center("A")) == $Navigation.get_rid()


func apply_quality(quality: int) -> void:
	# Each scene contains only spatially batched render meshes. Collision,
	# occluders, navigation and landmarks stay in the common scene.
	while _extras.size() > quality:
		var unused: Node3D = _extras.pop_back()
		unused.free()
	while _extras.size() < quality:
		var packed := load(LAYERS[_extras.size()]) as PackedScene
		if packed == null:
			push_error("Missing Whitewell detail. Run tools/build_map.gd -- --balconies.")
			break
		var layer := packed.instantiate() as Node3D
		add_child(layer)
		_extras.append(layer)
	var enabled := quality != Preferences.Quality.LOW
	# Load the optional lightmap only on demand. Keeping a direct dependency
	# in the packed scene would upload it even on the default low preset.
	var light: LightmapGI = $Lightmap
	if enabled and not light.light_data:
		light.light_data = load(BAKED_LIGHT) as LightmapGIData
	elif not enabled and light.light_data:
		light.light_data = null
	# The override is also the cache. Clearing it frees both normal maps.
	if enabled and not $Masonry.material_override:
		$Masonry.material_override = Surfaces.masonry(true)
	elif not enabled:
		$Masonry.material_override = null
	if WorldLight.front_to_back():
		$Masonry.get_active_material(0).render_priority = 1
	light.visible = enabled
	$Detail.visible = enabled
	# Ground, facade silhouettes and landmarks persist on all presets.
	# The cache already contains the fixed afternoon light. No shadow pass on low.
	for trim: MeshInstance3D in $Fittings.get_children():
		trim.visibility_range_end = [10.0, 28.0, 52.0][quality]
		trim.visibility_range_end_margin = 3.0
		trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for front: MeshInstance3D in $Facades.get_children():
		front.cast_shadow = (GeometryInstance3D.SHADOW_CASTING_SETTING_ON if enabled
			else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
