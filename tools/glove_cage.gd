extends RefCounted

# Offline Catmull-Clark subdivision of a closed quad cage. Shared indices at
# the finger webs and thumb saddle give the glove a single, unbroken surface.
var points := PackedVector3Array()
var dyes := PackedColorArray()
var pattern := PackedVector2Array()
var faces: Array[PackedInt32Array] = []


func vertex(p: Vector3, tone: Color, cut: Vector2) -> int:
	pattern.append(cut)
	points.append(p)
	dyes.append(tone)
	return points.size() - 1


func join(a: PackedInt32Array, b: PackedInt32Array, thumb_gap := false) -> void:
	assert(a.size() == b.size())
	for i in (a.size() - int(thumb_gap)):
		var j := (i + 1) % a.size()
		faces.append(PackedInt32Array([a[i], a[j], b[j], b[i]]))


func refine() -> void:
	var count := points.size()
	var fine: Array[PackedInt32Array] = []
	var edges: Dictionary[Vector2i, int] = {}
	var sums := PackedVector3Array()
	var degree := PackedInt32Array()
	sums.resize(count)
	degree.resize(count)
	for ring in faces:
		var center := Vector3.ZERO
		var cut := Vector2.ZERO
		var tint := Color(0, 0, 0, 0)
		for id in ring:
			center += points[id] * 0.25
			cut += pattern[id] * 0.25
			tint += dyes[id] * 0.25
		var mid := vertex(center, tint, cut)
		var splits := PackedInt32Array()
		for k in 4:
			var a := ring[k]
			var b := ring[(k + 1) % 4]
			degree[a] += 1
			sums[a] += center + points[b]
			var key := Vector2i(mini(a, b), maxi(a, b))
			if edges.has(key):
				var edge := edges[key]
				points[edge] += center * 0.25
				splits.append(edge)
				edges.erase(key)
			else:
				var edge := vertex((points[a] + points[b] + center) * 0.25, dyes[a].lerp(dyes[b], 0.5),
					pattern[a].lerp(pattern[b], 0.5))
				edges[key] = edge
				splits.append(edge)
		for k in 4:
			fine.append(PackedInt32Array([ring[k], splits[k], mid, splits[k - 1]]))
	assert(edges.is_empty(), "Open edge in glove")
	for i in count:
		var n := float(degree[i])
		# (average face + 2 * average edge midpoint + (n - 3) * p) / n.
		points[i] = points[i] * ((n - 2.0) / n) + sums[i] / (n * n)
	faces = fine


# All poses share the same indices, seams, material and grain coordinates.
# A right glove has mirrored coordinates and the opposite winding.
func arrays(right: bool, base: bool) -> Array:
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	var normals := PackedVector3Array()
	var uv := PackedVector2Array()
	var triangles := PackedInt32Array()
	normals.resize(points.size())
	for i in points.size():
		var p := points[i] * 0.001 # cage coordinates are millimetres
		points[i] = Vector3(-p.x if right else p.x, p.y, p.z)
		if base:
			uv.append(Vector2(p.z - 0.68 * p.x, p.y + 0.23 * p.x) * 5.7)
	for f in faces:
		var a := f[0]
		var b := f[3] if right else f[1]
		var c := f[2]
		var d := f[1] if right else f[3]
		var n := (points[d] - points[b]).cross(points[c] - points[a]).normalized()
		for id in f:
			normals[id] += n
		if base:
			triangles.append_array(PackedInt32Array([a, b, c, a, c, d]))
	for i in normals.size():
		normals[i] = normals[i].normalized()
	out[Mesh.ARRAY_VERTEX] = points
	out[Mesh.ARRAY_NORMAL] = normals
	if base:
		out[Mesh.ARRAY_COLOR] = dyes
		out[Mesh.ARRAY_TEX_UV] = uv
		for i in pattern.size():
			pattern[i] = (pattern[i] + Vector2(96, 72)) / 224.0
		out[Mesh.ARRAY_TEX_UV2] = pattern
		out[Mesh.ARRAY_INDEX] = triangles
	return out
