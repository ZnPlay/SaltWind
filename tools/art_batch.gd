extends MeshBatch

# Facade, fitting and masonry meshes have one material per section. A painted
# face stores the four atlas coordinates, all other faces use metre-scale UVs.
const GATE := 0
const BLUE := 1
const GREEN := 2
const TIMBER := 3
const SHUTTER := 4
const AIRCON := 5
const BLOCK := 6
const QUARRY := 7
const WINDOW := 8
const CHALK := 9
const BRICK := 10
const SLATS := 11
const METER := 12
const CANVAS := 13
const HIDE := 14
const GRIT := 15
# Restrict distance simplification to the facade. Cover must keep its silhouette.
var facade_index_count := 0
var panels: Dictionary[int, Rect2] = {}


func panel(
	center: Vector3, x: Vector3, y: Vector3, tile: int, tint := Color.WHITE, crop := Rect2(0, 0, 1, 1)
) -> void:
	var corner := Vector2(tile % 4, tile / 4)
	panels[vertices.size()] = Rect2(
		(corner + Vector2.ONE * 0.012 + crop.position * 0.976) * 0.25, crop.size * 0.244
	)
	face(center, x, y, Color(tint, 0.0))


func signboard(center: Vector3, x: Vector3, y: Vector3, number: int) -> void:
	var rect := Rect2((number % 2) * 512, (number / 2) * 160, 512, 160)
	if number >= 26:
		rect = Rect2((number - 26) * 256, 1536, 256, 184)
	elif number >= 14:
		rect = Rect2(((number - 14) % 3) * 340, 1024 + ((number - 14) / 3) * 128, 340, 128)
	elif number >= 10:
		rect = Rect2((number - 10) * 256, 800, 256, 224)
	panels[vertices.size()] = Rect2(
		(rect.position + Vector2.ONE * 3.0) / Vector2(1024, 1720),
		(rect.size - Vector2.ONE * 6.0) / Vector2(1024, 1720)
	)
	face(center, x, y, Color(1, 1, 1, 0.25))


# Distance-limited battens and pipes need no back surface against solid masonry.
func rail(a: Vector3, b: Vector3, normal: Vector3, width: float, dye: Color) -> void:
	var half := (b - a) * 0.5
	face(a + half, half, normal.cross(half).normalized() * (width * 0.5), dye)


func mesh(material: Material = null, tiled := false) -> ArrayMesh:
	var result := super.mesh(material, tiled)
	if panels.is_empty() and facade_index_count == 0:
		return result
	var arrays := result.surface_get_arrays(0)
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	for start: int in panels:
		var rect := panels[start]
		uv[start] = Vector2(rect.position.x, rect.end.y)
		uv[start + 1] = rect.end
		uv[start + 2] = Vector2(rect.end.x, rect.position.y)
		uv[start + 3] = rect.position
	arrays[Mesh.ARRAY_TEX_UV] = uv
	result.clear_surfaces()
	var lods := {}
	if facade_index_count > 0:
		# Use the same vertex buffer and draw call. Godot selects the index
		# buffer by projected size, including the change of FOV during ADS.
		lods[0.024] = _facade_indices(0.064)
		lods[0.049] = _facade_indices(0.12)
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], lods)
	result.surface_set_material(0, material)
	return result


# Omit narrow bars and small upward-facing caps at a distance. Preserve
# all printed panels, outlines of buildings and the separate collision mesh.
func _facade_indices(minimum: float) -> PackedInt32Array:
	var selected := PackedInt32Array()
	for i in range(0, facade_index_count, 3):
		var k := indices[i]
		if colors[k].a > 0.5:
			var a := vertices[k]
			var b := vertices[indices[i + 1]]
			var c := vertices[indices[i + 2]]
			var area2 := (b - a).cross(c - a).length()
			var span := maxf(a.distance_to(b), maxf(a.distance_to(c), b.distance_to(c)))
			if area2 < span * minimum or (a.y > 3.6 and normals[k].y > 0.99 and span < 1.4):
				continue
		selected.append(k)
		selected.append(indices[i + 1])
		selected.append(indices[i + 2])
	selected.append_array(indices.slice(facade_index_count))
	return selected
