extends MeshBatch
# Offline geometry in local joint coordinates. Alpha is a material index on the
# opaque field shader. Each joint uses one surface, including the printed labels.
const CANVAS := 0.92
const LEATHER := 0.76
const ENAMEL := 0.52
const GLASS := 0.30
const INK := 0.16
const LIGHT := 0.045
var magazine_start := -1
var bolt_start := -1
var labels: Dictionary[int, Rect2] = {}
var seams: Dictionary[int, Vector2] = {}


func label(center: Vector3, dx: Vector3, dy: Vector3, region: Rect2, tint := Color.WHITE) -> void:
	labels[vertices.size()] = Rect2(region.position / 1024.0, region.size / 1024.0)
	face(center, dx, dy, Color(tint, INK))


# Form the six planar faces, twelve highlights and eight clipped corners of a
# metal or padded panel, keeping sharp normals at changes of plane.
func casework(p: Vector3, size: Vector3, r: float, color: Color, b := Basis.IDENTITY) -> void:
	var half := size * 0.5
	r = minf(r, minf(half.x, minf(half.y, half.z)) * 0.94)
	var inside := half - Vector3.ONE * r
	var edge := Color(color.lightened(0.048), color.a)
	for k in 3:
		var i := (k + 1) % 3
		var j := (k + 2) % 3
		for s: float in [-1, 1]:
			face(p + b[k] * s * half[k], b[i] * s * inside[i], b[j] * inside[j], color)
			for t: float in [-1, 1]:
				var u := p + b[i] * (s * half[i]) + b[j] * (t * inside[j])
				var v := p + b[i] * (s * inside[i]) + b[j] * (t * half[j])
				var dz := b[k] * (s * t * inside[k])
				quad(u - dz, v - dz, v + dz, u + dz, edge)
	for s: float in [-1, 1]:
		for t: float in [-1, 1]:
			for a: float in [-1, 1]:
				var e := p + b * (inside * Vector3(s, t, a))
				var x := e + b.x * (s * r)
				var y := e + b.y * (t * r)
				var z := e + b.z * (a * r)
				if s * t * a > 0:
					triangle(x, y, z, edge)
				else:
					triangle(y, x, z, edge)


# Each Vector4 is height, width radius, depth radius and depth offset. Interpolate
# surface normals along the profile for cloth, padding, leather and curved shells.
func loft(
	p: Vector3, rows: Array[Vector4], color: Color, n := 12, b := Basis.IDENTITY, folds := 0.0, oval := 1.0
) -> void:
	var first := vertices.size()
	var last := rows.size() - 1
	var stride := n + 1
	var radius := 0.0
	for row in rows:
		radius = maxf(radius, (row.y + row.z) * 0.5)
	for j in rows.size():
		var row := rows[j]
		for i in stride:
			seams[vertices.size()] = Vector2(float(i) * TAU * radius / n, row.x) * 3.9
			var a := TAU * float(i % n) / n
			var c := cos(a)
			var s := sin(a)
			var x := signf(c) * pow(absf(c), oval) * row.y
			var z := signf(s) * pow(absf(s), oval) * row.z
			var wave := sin(a * 3.0 + j * 1.3) * cos(a + j)
			var point := Vector3(x, row.x, z + row.w) + Vector3(c, wave, s) * wave * folds
			var wrinkle := 0.11 * wave if folds > 0 else 0.0
			var variation := 0.98 + 0.04 * sin(a * 2.0) + wrinkle
			_vertex(p + b * point, Vector3.ZERO, Color(color * variation, color.a))
	for j in rows.size():
		for i in n:
			var idx := first + stride * j + i
			var nxt := idx + 1
			var prev := first + stride * j + (i + n - 1) % n
			var low := idx - stride if j > 0 else idx
			var high := idx + stride if j < last else idx
			normals[idx] = (vertices[high] - vertices[low]).cross(vertices[nxt] - vertices[prev]).normalized()
			if i == 0:
				normals[idx + n] = normals[idx]
			if j < last:
				indices.append_array(
					PackedInt32Array([idx, nxt + stride, idx + stride, idx, nxt, nxt + stride])
				)
			if j == 0:
				triangle(p + b * Vector3(0, rows[j].x, rows[j].w), vertices[idx], vertices[nxt], color)
			elif j == last:
				triangle(p + b * Vector3(0, rows[j].x, rows[j].w), vertices[nxt], vertices[idx], color)


func oval(p: Vector3, radii: Vector3, color: Color, b := Basis.IDENTITY, n := 12, steps := 6) -> void:
	var rows: Array[Vector4] = []
	for i in steps + 1:
		var a := lerpf(-1.48, 1.48, float(i) / steps)
		rows.append(Vector4(sin(a) * radii.y, cos(a) * radii.x, cos(a) * radii.z, 0))
	loft(p, rows, color, n, b)


func link(
	a: Vector3, z: Vector3, r1: float, r2: float, color: Color, n := 10, folds := 0.0, ratio := 1.0
) -> void:
	var b := Basis(Quaternion(Vector3.UP, a.direction_to(z)))
	var length := a.distance_to(z)
	var r := lerpf(r1, r2, 0.53)
	var rows: Array[Vector4] = [
		Vector4(-r1 * 0.56, r1 * 0.56, r1 * 0.56 * ratio, 0),
		Vector4(0, r1, r1 * ratio, 0),
		Vector4(length * 0.51, r, r * ratio, 0),
		Vector4(length, r2, r2 * ratio, 0),
		Vector4(length + r2 * 0.55, r2 * 0.65, r2 * 0.65 * ratio, 0)
	]
	loft(a, rows, color, n, b, folds)


func surface_arrays() -> Array:
	var uv := PackedVector2Array()
	uv.resize(vertices.size())
	# Consistent UV projection in the local space of each joint. Smooth elbows
	# carry their grain with them, with no triplanar samples during the match.
	for k in range(0, indices.size(), 3):
		var n := normals[indices[k]]
		var axis := n.abs().max_axis_index()
		for i in 3:
			var idx := indices[k + i]
			var v := vertices[idx]
			uv[idx] = Vector2(v[(axis + 1) % 3], v[(axis + 2) % 3]) * 3.9
	for idx: int in seams:
		uv[idx] = seams[idx]
	for start: int in labels:
		var rect := labels[start]
		uv[start] = Vector2(rect.position.x, rect.end.y)
		uv[start + 1] = rect.end
		uv[start + 2] = Vector2(rect.end.x, rect.position.y)
		uv[start + 3] = rect.position
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uv
	if magazine_start >= 0:
		var mask := PackedVector2Array()
		mask.resize(vertices.size())
		if bolt_start >= 0:
			for i in range(bolt_start, magazine_start):
				mask[i] = Vector2.DOWN
		for i in range(magazine_start, vertices.size()):
			mask[i] = Vector2.RIGHT
		arrays[Mesh.ARRAY_TEX_UV2] = mask
	arrays[Mesh.ARRAY_INDEX] = indices
	return arrays


func bake(material: Material, lods: bool) -> ArrayMesh:
	var arrays := surface_arrays()
	if not lods:
		# Merge identical corners after projection and AO. UV seams, sharp
		# edges and the paint on adjacent panels must stay distinct.
		var tool := SurfaceTool.new()
		tool.create_from_arrays(arrays, Mesh.PRIMITIVE_TRIANGLES)
		tool.deindex()
		tool.index()
		arrays = tool.commit_to_arrays()
	var importer := ImporterMesh.new()
	importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, material)
	if lods:
		importer.generate_lods(35.0, 60.0, [])
		print("LODS ", importer.get_surface_lod_count(0))
	return importer.get_mesh()
