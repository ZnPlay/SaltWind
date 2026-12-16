class_name MeshBatch
extends RefCounted

# One indexed surface for many static details. Corners are supplied counterclockwise
# looking at the visible side, then indexed in Godot's clockwise winding order.
var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()


func _vertex(p: Vector3, n: Vector3, color: Color) -> void:
	vertices.append(p)
	normals.append(n)
	colors.append(color)


func triangle(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	var normal := (b - a).cross(c - a).normalized()
	var index := vertices.size()
	_vertex(a, normal, color)
	_vertex(b, normal, color)
	_vertex(c, normal, color)
	indices.append_array(PackedInt32Array([index, index + 2, index + 1]))


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, upper: Color = Color.TRANSPARENT) -> void:
	var normal := (b - a).cross(c - a).normalized()
	var index := vertices.size()
	var top := color if upper.a == 0.0 else upper
	_vertex(a, normal, color)
	_vertex(b, normal, color)
	_vertex(c, normal, top)
	_vertex(d, normal, top)
	indices.append_array(PackedInt32Array([index, index + 2, index + 1, index, index + 3, index + 2]))


func face(center: Vector3, x: Vector3, y: Vector3, color: Color) -> void:
	quad(center - x - y, center + x - y, center + x + y, center - x + y, color)


func box(center: Vector3, size: Vector3, color: Color, basis := Basis.IDENTITY) -> void:
	var dx := basis.x * size.x * 0.5
	var dy := basis.y * size.y * 0.5
	var dz := basis.z * size.z * 0.5
	face(center + dz, dx, dy, color)
	face(center - dz, -dx, dy, color)
	face(center + dx, -dz, dy, color)
	face(center - dx, dz, dy, color)
	face(center + dy, dx, -dz, color)
	face(center - dy, dx, dz, color)


func column(center: Vector3, height: float, bottom: float, top: float,
		color: Color, sides: int = 10, basis := Basis.IDENTITY) -> void:
	var low := center - basis.y * height * 0.5
	var high := center + basis.y * height * 0.5
	for i in sides:
		var angle := TAU * i / sides
		var next := TAU * (i + 1) / sides
		var u := basis.x * cos(angle) + basis.z * sin(angle)
		var v := basis.x * cos(next) + basis.z * sin(next)
		var a := low + u * bottom
		var b := high + u * top
		var c := high + v * top
		var d := low + v * bottom
		if bottom == 0.0:
			triangle(a, b, c, color)
		elif top == 0.0:
			triangle(a, b, d, color)
		else:
			quad(a, b, c, d, color)
		if top > 0.0:
			triangle(high, c, b, color)
		if bottom > 0.0:
			triangle(low, a, d, color)


func mesh(material: Material = null, tiled := false) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	if tiled:
		var coords := PackedVector2Array()
		var tangents := PackedFloat32Array()
		coords.resize(vertices.size())
		tangents.resize(vertices.size() * 4)
		for i in vertices.size():
			var axis := normals[i]
			var u := (Vector3.RIGHT if absf(axis.y) > 0.99 else Vector3.UP.cross(axis)).normalized()
			var v := axis.cross(u)
			coords[i] = Vector2(vertices[i].dot(u), -vertices[i].dot(v))
			tangents[4*i] = u.x
			tangents[4*i+1] = u.y
			tangents[4*i+2] = u.z
			tangents[4*i+3] = 1.0
		arrays[Mesh.ARRAY_TEX_UV] = coords
		arrays[Mesh.ARRAY_TANGENT] = tangents
	var output := ArrayMesh.new()
	output.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if material == null:
		var standard := StandardMaterial3D.new()
		standard.vertex_color_use_as_albedo = true
		standard.vertex_color_is_srgb = true
		standard.roughness = 0.89
		material = standard
	output.surface_set_material(0, material)
	return output


func attach(parent: Node, label: String, material: Material = null) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = label
	instance.mesh = mesh(material)
	parent.add_child(instance)
	return instance
