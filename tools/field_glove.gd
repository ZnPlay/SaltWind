extends RefCounted

# A single pattern folded into fitted poses. Millimetres, left-handed grip
# space: +Y toward the index finger, +X into the palm, -Z along the fingers.
# The trigger hand mirrors the finished cage and has its own thumb and index.
const Cage = preload("res://tools/glove_cage.gd")
const Kit = preload("res://tools/kit_geometry.gd")
const AO = preload("res://tools/kit_ao.gd")
const LEATHER := Color(0.318, 0.288, 0.246, Kit.LEATHER)
const BACK := Color(0.399, 0.358, 0.295, Kit.LEATHER)
const RUBBER := Color(0.132, 0.146, 0.147, Kit.LEATHER)
const LINING := Color(0.194, 0.186, 0.167, Kit.LEATHER)
const LEFT := ["Rail", "Magazine", "Brace", "Relax", "Device"]
const RIGHT := ["Trigger", "Press", "Handle", "Relax", "Point"]
const WIDTH := [10.7, 11.2, 10.8, 9.4]
const OFFSET := [34.0, 11.5, -11.0, -31.8]
const LENGTH := [0.95, 1.0, 0.956, 0.817]
var cage: Cage
var stance: String
var tier: int


# Third-person gloves use the same continuous pattern with fewer rings,
# baked into the uniform and carried by its existing shoulder bones.
func carried(right: bool, smooth: bool) -> Array:
	tier = 0
	stance = "Trigger" if right else "Rail"
	cage = Cage.new()
	_pattern()
	if smooth:
		cage.refine()
	_padding()
	return cage.arrays(right, true)


func bake(right: bool, quality: int, material: Material) -> ArrayMesh:
	tier = quality
	var mesh := ArrayMesh.new()
	mesh.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	var names: Array = RIGHT if right else LEFT
	var base := []
	var shapes := []
	for key: String in names:
		stance = key
		cage = Cage.new()
		_pattern()
		cage.refine()
		if tier > 0:
			cage.refine()
		_padding()
		var arrays := cage.arrays(right, key == names[0])
		if base.is_empty():
			base = arrays
			var shell := Kit.new()
			shell.vertices = base[Mesh.ARRAY_VERTEX]
			shell.normals = base[Mesh.ARRAY_NORMAL]
			shell.indices = base[Mesh.ARRAY_INDEX]
			shell.colors = base[Mesh.ARRAY_COLOR]
			AO.new().shade(shell)
			base[Mesh.ARRAY_COLOR] = shell.colors
		else:
			assert(arrays[Mesh.ARRAY_VERTEX].size() == base[Mesh.ARRAY_VERTEX].size())
			mesh.add_blend_shape(key)
			shapes.append(arrays)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, base, shapes)
	mesh.surface_set_material(0, material)
	return mesh


func _padding() -> void:
	# Raise the dorsal fabric over each knuckle, never attaching a rigid
	# pad. The same patch of leather follows every grip / finger curl.
	for i in cage.points.size():
		var uv := cage.pattern[i]
		if uv.x < -4 or uv.x > 27 or absf(uv.y) > 45:
			continue
		var u := (uv.x - 11) / 15.0
		var v := (fposmod(uv.y + 45, 22.5) - 11.25) / 11.25
		var pad := maxf(0.0, (1.0 - u*u) * (1.0 - v*v))
		var p := cage.points[i]
		if p.x < -38:
			p.x -= pad * (4.0 if tier == 2 else 3.0)
			cage.points[i] = p


func _pattern() -> void:
	# Ring order runs down the back of the hand from index to little
	# finger, then back along the palm. The wrist is shared by all grips.
	var rail := stance == "Rail"
	var prev := _palm(-54, -51 if rail else -20, 107, 28, 20, 0)
	for i in 4:
		cage.faces.append(PackedInt32Array([prev[i], prev[9-i], prev[8-i], prev[i+1]]))
	var broad := stance in ["Rail", "Brace", "Device"]
	var rim := -40.0 if broad else -32.5
	var layers := [
		Vector4(-54, -49 if rail else -20, 94, 34),
		Vector4(-53, -37 if rail else -16, 80, 37),
		Vector4(-49, -22 if rail else -10, 65, 40),
		Vector4(rim - 5, -3, 39, 45),
		Vector4(rim - 3, 0, 24, 46),
		Vector4(rim - 1, 1, 14, 46),
		Vector4(rim, 1, 5, 44)
	]
	var depths := [23.0, 22.0, 19.0, 18.5, 15.8, 16.7, 12.2]
	var saddle := PackedInt32Array()
	for i in layers.size():
		var row: Vector4 = layers[i]
		var ring := _palm(row.x, row.y, row.z, row.w, depths[i], i + 1)
		if i == 3:
			saddle = PackedInt32Array([prev[9], prev[0], ring[0], ring[9]])
		cage.join(prev, ring, i == 3)
		prev = ring
	for i in 4:
		_digit(i, PackedInt32Array([prev[i], prev[i+1], prev[8-i], prev[9-i]]))
	_thumb(saddle)


func _palm(x: float, y: float, z: float, width: float, depth: float, row: int) -> PackedInt32Array:
	var loop := PackedInt32Array()
	var back: Color = [LINING, LINING, BACK, BACK, LEATHER, RUBBER, BACK, LEATHER][row]
	for i in 10:
		var inside := i >= 5
		var k := (9 - i if inside else i)
		var v := float(k - 2) * 0.5
		var edge := absf(v)
		var arch := 1.0 - edge * edge * 0.26
		var p := Vector3(x + (depth if inside else -depth) * arch, y - v * width, z)
		p.x += edge * edge * 3.2
		p.z += (v * 3.1 + v * v * 3.5) * smoothstep(1, 6, row)
		if k == 0 and row == 4:
			p.y -= 12.0
		if inside and k < 2 and row in [2, 3, 4]:
			p.x += 4.0
		var dye := LINING if inside else back
		if k == 0 or k == 4:
			dye = dye.lerp(LEATHER, 0.52)
		loop.append(cage.vertex(p, dye, Vector2(z, -v * 45.0)))
	return loop


func _digit(i: int, base: PackedInt32Array) -> void:
	var y: float = OFFSET[i]
	var path := _bend(i)
	var knots := PackedVector3Array()
	knots.append((cage.points[base[0]] + cage.points[base[2]]) * 0.5)
	for k in path.size():
		var p: Vector2 = path[k]
		var lift := 0.0
		if i == 0 and stance in ["Point", "Trigger", "Press"]:
			lift += smoothstep(0, 4, k) * (8 if stance == "Point" else 4)
		if stance == "Relax":
			lift -= (i - 1.5) * 3.3 * smoothstep(0, 5, k)
		var shorten := 1.0 - float(LENGTH[i])
		if stance in ["Press", "Trigger", "Handle"]:
			shorten *= 0.47
		if i == 0 and stance == "Point":
			shorten = 0.0
		p = p.lerp(path[0], shorten * smoothstep(0, 6, k))
		knots.append(Vector3(p.x, y + lift, p.y))
	var prev := base
	for j in range(1, knots.size()):
		var p := knots[j]
		var to := knots[mini(j + 1, knots.size() - 1)]
		var tangent := to - knots[j - 1]
		var radial := Vector3(-tangent.z, 0.0, tangent.x).normalized()
		var width: float = WIDTH[i] * (1.0 - 0.024 * j)
		var cut := Vector2(-11.0 * j, 33.75 - 22.5 * i)
		# Paired support rings make the grip ridges part of the same
		# surface, including while the index straightens to press a key.
		if tier == 2 and j in [2, 4, 6]:
			var crease := _section(knots[j-1].lerp(p, 0.78), radial, Vector3.UP, width * 0.92, LINING, cut + Vector2(2.4, 0))
			cage.join(prev, crease)
			prev = crease
		var dye := BACK if j in [1, 3, 5] else LEATHER
		if j >= 6:
			dye = RUBBER.lerp(LEATHER, 0.36)
		var ring := _section(p, radial, Vector3.UP, width * (0.52 if j == knots.size() - 1 else 1.0), dye, cut)
		cage.join(prev, ring)
		prev = ring
	cage.faces.append(prev)


# Seven sections from the first knuckle to the tip. Each pose uses the
# same vertex order. Different curl radii keep the pads against each prop.
func _bend(i: int) -> PackedVector2Array:
	if i == 0:
		if stance == "Point":
			return PackedVector2Array([Vector2(-35,-6), Vector2(-36,-22), Vector2(-36,-36), Vector2(-35,-47),
				Vector2(-34,-61), Vector2(-32,-73), Vector2(-31,-79)])
		if stance in ["Trigger", "Press"]:
			var pull := 5.0 if stance == "Press" else 0.0
			return PackedVector2Array([Vector2(-32,-7), Vector2(-32,-21), Vector2(-30,-32),
				Vector2(-24,-41), Vector2(-14,-44+pull), Vector2(-5,-42+pull), Vector2(1,-38+pull)])
	match stance:
		"Rail":
			return PackedVector2Array([Vector2(-43,-5), Vector2(-41,-18), Vector2(-34,-31),
				Vector2(-23,-39), Vector2(-9,-43), Vector2(3,-44), Vector2(9,-43)])
		"Brace":
			return PackedVector2Array([Vector2(-44,-7), Vector2(-40,-22), Vector2(-33,-34),
				Vector2(-24,-43), Vector2(-11,-49), Vector2(4,-51), Vector2(11,-49)])
		"Device":
			return PackedVector2Array([Vector2(-41,-7), Vector2(-36,-17), Vector2(-26,-23),
				Vector2(-11,-25), Vector2(6,-24), Vector2(20,-23), Vector2(27,-20)])
		"Magazine":
			return PackedVector2Array([Vector2(-32,-9), Vector2(-31,-26), Vector2(-26,-36),
				Vector2(-16,-43), Vector2(-3,-45), Vector2(11,-44), Vector2(17,-41)])
		"Relax":
			return PackedVector2Array([Vector2(-34,-7), Vector2(-33,-24), Vector2(-31,-36),
				Vector2(-27,-49), Vector2(-21,-60), Vector2(-13,-69), Vector2(-8,-72)])
	return PackedVector2Array([Vector2(-32,-10), Vector2(-27,-24), Vector2(-14,-31),
		Vector2(1,-32), Vector2(17,-30), Vector2(26,-20), Vector2(27,-10)])


func _thumb(base: PackedInt32Array) -> void:
	var path := _thumb_curve()
	var prev := base
	var origin := (cage.points[base[0]] + cage.points[base[2]]) * 0.5
	var across := Vector3.RIGHT
	for i in path.size():
		var a := path[i - 1] if i else origin
		var b := path[mini(path.size() - 1, i + 1)]
		# First leave the palm along its normal, then turn toward the prop.
		# Rotating the whole oval on the first ring pinches the thumb web.
		var along := Vector3.UP.slerp(a.direction_to(b), smoothstep(-0.3, 2.8, i))
		var back := across.cross(along).normalized()
		across = along.cross(back).normalized()
		var radius: float = [14.1, 14.3, 14.0, 13.5, 12.9, 11.3, 6.0][i]
		var cut := Vector2(51, 49 + 10.5 * i)
		if tier == 2 and i in [2, 4]:
			var crease := _section(a.lerp(path[i], 0.73), -back, across, radius * 0.94, LINING, cut - Vector2(0, 2.8), true)
			cage.join(prev, crease)
			prev = crease
		var dye := LEATHER if i in [0, 1, 3] else BACK
		var ring := _section(path[i], -back, across, radius, dye, cut, true)
		cage.join(prev, ring)
		prev = ring
	cage.faces.append(prev)


func _section(p: Vector3, across: Vector3, edge: Vector3, r: float, tone: Color,
		cut: Vector2, thumb := false) -> PackedInt32Array:
	# Back of each finger runs across the first edge.
	var a := across * r
	var b := edge * r
	var inside := tone.lerp(LINING, 0.60)
	var x := Vector2(12.5, 0) if thumb else Vector2.ZERO
	var y := Vector2.ZERO if thumb else Vector2(0, 11.25)
	return PackedInt32Array([cage.vertex(p - a + b, tone, cut + x + y),
		cage.vertex(p - a - b, tone, cut + x - y),
		cage.vertex(p + a - b, inside, cut - x - y),
		cage.vertex(p + a + b, inside, cut - x + y)])


func _thumb_curve() -> PackedVector3Array:
	match stance:
		"Rail":
			return PackedVector3Array([Vector3(-41,37,53), Vector3(-30,44,53), Vector3(-14,51,49),
				Vector3(-2,59,46), Vector3(10,64,43), Vector3(20,68,39), Vector3(24,70,35)])
		"Brace":
			# The support thumb lies forward along the frame. Bringing it
			# round the grip would cross the firing thumb at the back.
			return PackedVector3Array([Vector3(-44,44,51), Vector3(-45,52,42), Vector3(-45,59,29),
				Vector3(-43,65,15), Vector3(-38,67,0), Vector3(-31,67,-12), Vector3(-25,66,-22)])
		"Magazine":
			return PackedVector3Array([Vector3(-38,42,53), Vector3(-25,48,53), Vector3(-10,44,51),
				Vector3(4,44,47), Vector3(17,42,42), Vector3(27,40,33), Vector3(31,39,27)])
		"Device":
			# Clear the web before curling over the top corner. The terminal
			# stays in the same place, as do the fingertip and thumb pad.
			return PackedVector3Array([Vector3(-44,43,51), Vector3(-43,51,42), Vector3(-39,57,33),
				Vector3(-35,64,27), Vector3(-30,71,24), Vector3(-26,78,21), Vector3(-23,82,18)])
		"Relax":
			return PackedVector3Array([Vector3(-38,40,53), Vector3(-25,49,51), Vector3(-11,57,46),
				Vector3(1,63,37), Vector3(10,66,25), Vector3(16,67,13), Vector3(18,66,6)])
	return PackedVector3Array([Vector3(-37,42,52), Vector3(-23,47,47), Vector3(-6,43,42),
		Vector3(10,36,37), Vector3(25,34,31), Vector3(32,33,20), Vector3(33,32,12)])
