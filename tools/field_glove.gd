extends RefCounted

# A single pattern folded into fitted poses. Millimetres, left-handed grip
# space: +Y toward the index finger, +X into the palm, -Z along the fingers.
# The trigger hand mirrors the finished cage and has its own thumb and index.
const Cage = preload("res://tools/glove_cage.gd")
const Kit = preload("res://tools/kit_geometry.gd")
const AO = preload("res://tools/kit_ao.gd")
const LEATHER := Color(0.241, 0.254, 0.252, Kit.LEATHER)
const BACK := Color(0.342, 0.333, 0.302, Kit.LEATHER)
const RUBBER := Color(0.116, 0.129, 0.137, Kit.LEATHER)
const LINING := Color(0.152, 0.165, 0.171, Kit.LEATHER)
const LEFT := ["Rail", "Magazine", "Brace", "Relax", "Device", "Guard"]
const RIGHT := ["Trigger", "Press", "Handle", "Cycle", "Point"]
const WIDTH := [10.7, 11.2, 10.8, 9.4]
const OFFSET := [34.0, 11.5, -11.0, -31.8]
const LENGTH := [0.95, 1.0, 0.956, 0.817]
# Wrist centres and half-widths in glove space (mm). Fitted palm rings
# override the position, keeping each original Z for the pattern UVs.
const WRIST_ROWS := {
	"Rail": [Vector4(-76,-79,79,29), Vector4(-70,-66,72,34), Vector4(-58,-51,64,41), Vector4(-46,-33,53,44)],
	"Neutral": [Vector4(-54,-20,107,28), Vector4(-54,-20,94,34), Vector4(-53,-16,80,37), Vector4(-49,-10,65,40)],
	"Trigger": [Vector4(-11,-21,101,28), Vector4(-12,-16,88,34), Vector4(-14,-7,72,39), Vector4(-21,-6,55,42)],
	"Brace": [Vector4(-47,-30,99,28), Vector4(-44,-25,88,34), Vector4(-40,-17,77,37), Vector4(-40,-10,64,40)],
	"Magazine": [Vector4(-67,-32,105,28), Vector4(-64,-29,92,34), Vector4(-57,-22,80,37), Vector4(-50,-14,65,40)],
	"Device": [Vector4(-83,-51,94,28), Vector4(-77,-44,84,34), Vector4(-66,-32,75,37), Vector4(-53,-18,62,40)]
}
# Six rings of ten vertices from the cuff to the knuckles. The thumb
# saddle wraps around the backstrap. All three index poses share it.
const GRIP_PALM := [
	Vector3(-22.6,7,101), Vector3(-28.9,-7,101), Vector3(-31,-21,101), Vector3(-28.9,-35,101), Vector3(-22.6,-49,101),
	Vector3(7.2,-49,101), Vector3(9.1,-35,101.1), Vector3(10.2,-21,101.2), Vector3(10.2,-7,101.2), Vector3(8.9,7,101.2),
	Vector3(-25.8,18,88.7), Vector3(-32.7,1,89), Vector3(-35,-16,89.1), Vector3(-32.7,-33,89), Vector3(-25.8,-50,88.7),
	Vector3(9.2,-50,87.1), Vector3(14,-33,87.4), Vector3(18.8,-16,87.9), Vector3(21.3,1,88.3), Vector3(20.4,18,88.5),
	Vector3(-26.9,32,74.2), Vector3(-33.5,12.5,75.1), Vector3(-35.7,-7,75.5), Vector3(-33.5,-26.5,75.4), Vector3(-26.9,-46,74.8),
	Vector3(7,-46,69.8), Vector3(13.9,-26.5,69.7), Vector3(22.2,-7,70.3), Vector3(31.3,12.5,70.4), Vector3(32,26,71),
	Vector3(-29,38,61), Vector3(-37.4,15,59.3), Vector3(-39.3,-6,60.1), Vector3(-37.4,-27,60.4), Vector3(-31.5,-48,60.2),
	Vector3(-0.9,-48,51), Vector3(6.9,-27,47.8), Vector3(16.4,-6,46.9), Vector3(27.5,7,47.1), Vector3(31,22,57),
	Vector3(-42,35,38), Vector3(-53.7,19.5,41.7), Vector3(-55.7,-3,42.5), Vector3(-53.7,-25.5,43.7), Vector3(-47.8,-48,45.2),
	Vector3(-16.9,-48,38.2), Vector3(-9.3,-25.5,34.4), Vector3(-0.4,-3,33.9), Vector3(10.7,12,35.4), Vector3(16,21,36),
	Vector3(-44,46,25), Vector3(-49.4,23,24.4), Vector3(-51.3,0,25.1), Vector3(-49.4,-23,27.2), Vector3(-44,-46,30.5),
	Vector3(-20.1,-46,28.9), Vector3(-18.9,-23,25.1), Vector3(-18.3,0,22.9), Vector3(-17.9,23,22.3), Vector3(-18.4,46,23.3)
]
# Four corners per ring blend the broad saddle into a round thumb.
const GRIP_WEB := [
	Vector3(34,29,61), Vector3(-13,52,62), Vector3(-20,47,34), Vector3(19,25,32),
	Vector3(36,35,55), Vector3(-1,58,57), Vector3(-4,50,30), Vector3(26,28,30),
	Vector3(39,41,46), Vector3(11,64,46), Vector3(9,52,25), Vector3(30,31,30)
]
# The wrist enters from below the rail. Twist the heel rings to meet it,
# then fold the thumb pad against the flat on the near side of the guard.
const RAIL_PALM := [
	Vector3(-104,-52,48), Vector3(-111,-59,36), Vector3(-113,-67,24), Vector3(-111,-74,12), Vector3(-104,-80,0),
	Vector3(-77,-94,6), Vector3(-73,-90,21), Vector3(-72,-84,34), Vector3(-73,-77,47), Vector3(-78,-68,60),
	Vector3(-97,-41,55), Vector3(-104,-49,41), Vector3(-107,-57,26), Vector3(-104,-66,10), Vector3(-97,-77,-4),
	Vector3(-65,-93,3), Vector3(-61,-88,21), Vector3(-60,-80,38), Vector3(-61,-70,54), Vector3(-66,-57,68),
	Vector3(-84,-28,63), Vector3(-92,-34,47), Vector3(-96,-44,28), Vector3(-93,-56,8), Vector3(-85,-68,0),
	Vector3(-50,-80,8), Vector3(-44,-73,23), Vector3(-43,-62,39), Vector3(-43,-51,58), Vector3(-49,-41,71),
	Vector3(-67,-9,65), Vector3(-80,-16,46), Vector3(-84,-27,29), Vector3(-81,-42,12), Vector3(-71,-58,6),
	Vector3(-38,-65,21), Vector3(-32,-52,27), Vector3(-30,-37,32), Vector3(-25,-33,34), Vector3(-20,-29,47),
	Vector3(-55,18,41), Vector3(-68,3,36), Vector3(-71,-12,30), Vector3(-68,-30,17), Vector3(-60,-51,12),
	Vector3(-32,-55,20), Vector3(-28,-34,24), Vector3(-27,-14,24), Vector3(-24,-5,27), Vector3(-18,3,28),
	Vector3(-50,41,26), Vector3(-63,20,26), Vector3(-64,-2,22), Vector3(-60,-24,19), Vector3(-53,-46,14),
	Vector3(-32,-48,16), Vector3(-29,-25,18), Vector3(-27,-3,23), Vector3(-26,19,24), Vector3(-21,32,26)
]
const RAIL_WEB := [
	Vector3(-10,-22,59), Vector3(-45,5,70), Vector3(-43,20,35), Vector3(-14,5,27),
	Vector3(-4,-11,59), Vector3(-33,10,66), Vector3(-33,24,30), Vector3(-6,8,28),
	Vector3(0,2,58), Vector3(-27,15,61), Vector3(-27,25,28), Vector3(-3,11,30)
]
# In the first-person view the forearm comes up from beside the stock.
# Roll the palm under the thumb and bring the heel closer to the guard.
# The last two rings and all four fingers stay on the same contact points.
const SUPPORT_PALM := [
	Vector3(-61.6,-77.4,69.7), Vector3(-72.6,-79,56.2), Vector3(-78.6,-82.2,45.2), Vector3(-78.8,-88.8,32.1), Vector3(-68.7,-97.4,20.1),
	Vector3(-46.6,-105.4,14.8), Vector3(-39.3,-106.2,25.6), Vector3(-35.9,-100.5,36.8), Vector3(-36.7,-94.3,47.9), Vector3(-40.1,-85.6,57.9),
	Vector3(-58.6,-62.6,73.8), Vector3(-68,-64.4,63), Vector3(-75.9,-69,49.8), Vector3(-76.1,-76.6,32.2), Vector3(-67.2,-87.7,15.2),
	Vector3(-44.7,-98.4,12.9), Vector3(-37.4,-96.2,23.7), Vector3(-34,-89,34.9), Vector3(-32.5,-78.8,45.4), Vector3(-35.4,-70.1,57.2),
	Vector3(-48,-46.6,78.5), Vector3(-65.3,-46.9,70.5), Vector3(-73.4,-50.5,53.4), Vector3(-72.9,-62.1,30.2), Vector3(-63.1,-74.3,12.7),
	Vector3(-39.1,-85.4,13.5), Vector3(-32.2,-78.7,24.3), Vector3(-26.1,-70.6,32.6), Vector3(-22.4,-58.4,40.4), Vector3(-23.9,-52.7,51.4),
	Vector3(-38.9,-25.9,75.1), Vector3(-62.1,-24.9,69.5), Vector3(-72.8,-30.6,51.7), Vector3(-71.2,-44.9,25.9), Vector3(-60.3,-59,9.7),
	Vector3(-34.2,-68.6,13.3), Vector3(-27.3,-53.5,21.4), Vector3(-25,-43.4,24.7), Vector3(-19.7,-35.9,28.8), Vector3(-11.9,-30.7,35.4),
	Vector3(-44.5,5.7,60.3), Vector3(-64.8,3.2,61.4), Vector3(-73.2,-11.8,46.8), Vector3(-71.4,-30.4,26.8), Vector3(-58.4,-52.1,11),
	Vector3(-32.3,-55.7,20.2), Vector3(-27.7,-34.6,24.1), Vector3(-27.6,-14.6,24.1), Vector3(-24.7,-4.7,25.2), Vector3(-20.1,2.1,26),
	Vector3(-52.5,38.9,39), Vector3(-66.8,19.1,41.9), Vector3(-68.3,-2.3,32.2), Vector3(-64.3,-24,25.2), Vector3(-53.7,-46,15.8),
	Vector3(-31.8,-48.3,15.8), Vector3(-29.5,-25.3,17.8), Vector3(-27.8,-3.3,22.9), Vector3(-27.2,18.7,23.2), Vector3(-21.9,31.7,25.4)
]
const SUPPORT_WEB := [
	Vector3(-1.6,-28.3,41.8), Vector3(-32.3,-16.3,73.6), Vector3(-46.8,11.7,57.7), Vector3(-15.9,6.7,26.9),
	Vector3(3.8,-21.1,41.9), Vector3(-22.4,-7.1,71.3), Vector3(-39.7,16.9,52.7), Vector3(-10.9,8.9,28),
	Vector3(6.8,-9.1,39.9), Vector3(-12.5,0.9,66.8), Vector3(-30.7,20.9,47.5), Vector3(-5.4,13.9,30.3)
]
const GUARD_FINGERS := [
	[Vector2(-29,-5), Vector2(-16,-14), Vector2(-2,-14), Vector2(8,-6),
		Vector2(8,7), Vector2(-3,18), Vector2(-16,22)],
	[Vector2(-28,-5), Vector2(-15,-13), Vector2(0,-13), Vector2(10,-4),
		Vector2(9,10), Vector2(-2,21), Vector2(-14,25)],
	[Vector2(-27,-2), Vector2(-15,-10), Vector2(-2,-10), Vector2(7,-1),
		Vector2(6,12), Vector2(-4,22), Vector2(-14,25)],
	[Vector2(-26,0), Vector2(-16,-5), Vector2(-5,-5), Vector2(3,2),
		Vector2(3,13), Vector2(-5,22), Vector2(-15,24)]
]
# A low saddle lets the thumb cross the index below the knife guard.
const HANDLE_WEB := [
	Vector3(31,24,48), Vector3(-13,42,51), Vector3(-20,45,32), Vector3(17,23,24),
	Vector3(34,31,45), Vector3(-1,49,48), Vector3(-4,47,30), Vector3(24,24,22),
	Vector3(37,34,43), Vector3(11,52,45), Vector3(10,48,23), Vector3(29,26,22)
]

var cage: Cage
var power_grip := false
var fitted_rail := false
var stance: String
var tier: int


# Third-person gloves use the same continuous pattern with fewer rings,
# baked into the uniform and carried by its existing shoulder bones.
func carried(right: bool, smooth: bool) -> Array:
	tier = 0
	fitted_rail = false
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
		fitted_rail = key == "Rail"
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
	# Keep the thenar pad behind the backstrap even as the index extends.
	power_grip = stance in ["Trigger", "Press", "Point", "Handle"]
	var label := "Trigger" if power_grip else stance
	var rows: Array = WRIST_ROWS.get(label, WRIST_ROWS.Neutral)
	var heel: Vector4 = rows[0]
	var prev := _palm(heel.x, heel.y, heel.z, heel.w, 20, 0)
	for i in 4:
		cage.faces.append(PackedInt32Array([prev[i], prev[9-i], prev[8-i], prev[i+1]]))
	var broad := stance in ["Rail", "Brace", "Device"]
	var rim := -40.0 if broad else -32.5
	var layers := [
		rows[1], rows[2], rows[3],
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
		if stance == "Brace":
			# Round the base of the thumb where it rests beneath the firing hand.
			if k <= 2 and not inside:
				var pad: float = [0.0, 0.0, 0.42, 0.78, 1.0, 0.58, 0.14, 0.0][row]
				p.x -= 7.0 * (pad * (1.0 - k * 0.33))
			if k == 0 and row in [4, 5, 6]:
				p.y -= 5.0 if row == 6 else 11.0
			if inside and row in [2, 3, 4]:
				p.x += [7.0, 11.0, 9.0][row - 2] * arch
		if stance == "Guard" and inside:
			# Cup the palm behind the four curled fingertips.
			p.x += [0.0, 0.0, 1.0, 3.0, 4.5, 4.5, 1.5, 0.0][row] * arch
		if stance == "Rail":
			if row < 6:
				var form := SUPPORT_PALM if fitted_rail else RAIL_PALM
				p = form[row * 10 + i]
			else:
				if row == 6:
					p.z = 14.0 - v * 0.9
				if inside:
					p.x -= 3.5
		if power_grip and row < 6:
			p = GRIP_PALM[row * 10 + i]
			if stance == "Handle":
				# Drop the heel toward the pommel as the fingers close.
				p.y -= [21.0, 16.0, 10.0, 5.0, 2.0, 0.0][row]
				p.z -= [12.0, 11.0, 8.0, 5.0, 2.0, 0.0][row]
				if row == 3 and i >= 7:
					p.z -= 8.0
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
			lift += (i - 1.5) * 1.8 * smoothstep(0, 5, k)
		var shorten := 1.0 - float(LENGTH[i])
		if stance in ["Press", "Trigger", "Handle", "Cycle"]:
			shorten *= 0.47
		if stance == "Guard" or (i == 0 and stance == "Point"):
			shorten = 0.0
		p = p.lerp(path[0], shorten * smoothstep(0, 6, k))
		var curl := smoothstep(0, 6, k)
		if stance == "Relax":
			p.x += (i - 1) * curl * 4.1
			p.y += (i - 1) * curl * 9.0
			lift += (1.5 - i) * curl * 0.6
		elif stance == "Guard":
			lift += [0.2, -0.5, -0.3, 1.2][i] * curl
		elif stance == "Handle":
			p.x += [0.0, 0.2, 0.6, 1.95][i] * curl
			p.y += [0.0, 1.1, 0.45, -1.0][i] * curl
			lift += [-0.4, -1.5, -1.5, -1.0][i] * curl
		elif stance == "Rail":
			p.y += [2.3, 1.9, 0.2, -2.2][i] * curl
			lift += (1.0 - i) * curl * 0.91
		elif stance == "Brace":
			# Shorten the wrap toward the little finger as the grip tapers.
			p.x -= [5.0, 6.0, 8.0, 18.0][i] * curl * smoothstep(2.0, 6.0, k)
			p.y += [0.0, 3.4, 4.6, 8.6][i] * curl
			lift += [0.0, 0.4, 1.6, 5.0][i] * smoothstep(-1.0, 5.0, k)
		elif stance == "Magazine":
			p.y += [1.5, 1.8, 0.7, -2.8][i] * curl
		elif stance == "Point" and i > 0:
			p.x -= (4 - i) * curl * 0.72
			p.y -= (4 - i) * curl * 0.68
			lift -= i * curl * 0.55
		knots.append(Vector3(p.x, y + lift, p.y))
	var prev := base
	for j in range(1, knots.size()):
		var p := knots[j]
		var to := knots[mini(j + 1, knots.size() - 1)]
		var tangent := to - knots[j - 1]
		var radial := Vector3(-tangent.z, 0.0, tangent.x).normalized()
		var width: float = WIDTH[i] * (1.0 - 0.024 * j)
		var cut := Vector2(-11.0 * j, 33.75 - 22.5 * i)
		var edge := Vector3.UP
		if stance == "Guard":
			width *= 1.056
			edge *= 1.0 + 0.045 * smoothstep(0, 2, j)
		elif stance == "Handle":
			edge *= 1.0 + 0.18 * smoothstep(0, 2, j)
		elif stance == "Rail":
			# The coarser cage keeps wider knuckles after a single subdivision.
			edge *= 1.0 + (0.060 if tier == 0 else 0.13) * smoothstep(1, 4, j)
		# Paired support rings make the grip ridges part of the same
		# surface, including while the index straightens to press a key.
		if tier == 2 and j in [2, 4, 6]:
			var crease := _section(knots[j-1].lerp(p, 0.78), radial, edge, width * 0.92, LINING, cut + Vector2(2.4, 0))
			cage.join(prev, crease)
			prev = crease
		var dye := BACK if j in [1, 3, 5] else LEATHER
		if j >= 6:
			dye = RUBBER.lerp(LEATHER, 0.36)
		var ring := _section(p, radial, edge, width * (0.52 if j == knots.size() - 1 else 1.0), dye, cut)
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
		"Cycle":
			return PackedVector2Array([Vector2(-28,-7), Vector2(-23,-18), Vector2(-11,-23),
				Vector2(1,-23), Vector2(12,-19), Vector2(17,-9), Vector2(17,0)])
		"Guard":
			# Fold the fingertips toward the palm, little finger first.
			return PackedVector2Array(GUARD_FINGERS[i])
		"Handle":
			return PackedVector2Array([Vector2(-31,-9), Vector2(-26,-22), Vector2(-13,-30),
				Vector2(3,-33), Vector2(21,-25), Vector2(30,-12), Vector2(31,2)])
		"Rail":
			return PackedVector2Array([Vector2(-43,-5), Vector2(-41,-18), Vector2(-34,-31),
				Vector2(-23,-39), Vector2(-9,-43), Vector2(3,-44), Vector2(9,-43)])
		"Brace":
			if i > 0:
				return PackedVector2Array([Vector2(-44,-7), Vector2(-41,-19), Vector2(-32,-32),
					Vector2(-20,-39), Vector2(-6,-43), Vector2(9,-43), Vector2(21,-39)])
			return PackedVector2Array([Vector2(-44,-7), Vector2(-40,-20), Vector2(-33,-29),
				Vector2(-24,-35), Vector2(-11,-40), Vector2(4,-42), Vector2(11,-39)])
		"Device":
			return PackedVector2Array([Vector2(-41,-7), Vector2(-36,-17), Vector2(-26,-23),
				Vector2(-11,-25), Vector2(6,-24), Vector2(20,-23), Vector2(27,-20)])
		"Magazine":
			return PackedVector2Array([Vector2(-32,-9), Vector2(-31,-26), Vector2(-26,-36),
				Vector2(-16,-43), Vector2(-3,-45), Vector2(11,-44), Vector2(17,-41)])
		"Relax":
			return PackedVector2Array([Vector2(-34,-7), Vector2(-33,-23), Vector2(-28,-36),
				Vector2(-21,-46), Vector2(-12,-53), Vector2(-1,-57), Vector2(6,-58)])
	return PackedVector2Array([Vector2(-32,-10), Vector2(-27,-24), Vector2(-14,-31),
		Vector2(1,-32), Vector2(17,-30), Vector2(26,-20), Vector2(27,-10)])


func _thumb(base: PackedInt32Array) -> void:
	var path := _thumb_curve()
	var prev := base
	var origin := (cage.points[base[0]] + cage.points[base[2]]) * 0.5
	var across := Vector3.RIGHT
	var web: Array = GRIP_WEB if power_grip else (RAIL_WEB if stance == "Rail" else [])
	if fitted_rail:
		web = SUPPORT_WEB
	elif stance == "Handle":
		web = HANDLE_WEB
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
		if power_grip:
			radius = [17.0, 16.15, 13.6, 13.0, 12.4, 11.0, 6.0][i]
		elif stance == "Rail":
			radius = [17.2, 16.5, 15.1, 14.1, 13.1, 11.8, 6.0][i]
		elif stance == "Brace":
			radius = [18.0, 17.0, 14.5, 12.1, 11.9, 10.7, 5.5][i]
		if tier == 2 and i in [2, 4]:
			var crease := _section(a.lerp(path[i], 0.73), -back, across, radius * 0.94, LINING, cut - Vector2(0, 2.8), true)
			if not web.is_empty() and i == 2:
				# Keep the extra fold between the sculpted rings even
				# as the thumb opens to release the grip.
				for j in 4:
					var start: Vector3 = web[4 + j]
					cage.points[crease[j]] = start.lerp(web[8 + j], 0.73)
			cage.join(prev, crease)
			prev = crease
		var dye := LEATHER.lerp(BACK, 0.4) if i < 4 else LEATHER
		var ring := _section(path[i], -back, across, radius, dye, cut, true)
		if not web.is_empty() and i < 3:
			for j in 4:
				cage.points[ring[j]] = web[i * 4 + j]
		cage.join(prev, ring)
		prev = ring
	cage.faces.append(prev)


func _section(p: Vector3, across: Vector3, edge: Vector3, r: float, tone: Color,
		cut: Vector2, thumb := false) -> PackedInt32Array:
	# Back of each finger runs across the first edge.
	var a := across * r
	var b := edge * r
	var inside := tone.lerp(LINING, 0.60)
	# Keep the longitudinal seams at the sides, clear of the thumb web.
	var uv := Vector2(9.0, 0) if thumb else Vector2(0, 11.25)
	return PackedInt32Array([cage.vertex(p - a + b, tone, cut + uv),
		cage.vertex(p - a - b, tone, cut - uv),
		cage.vertex(p + a - b, inside, cut - uv),
		cage.vertex(p + a + b, inside, cut + uv)])


func _thumb_curve() -> PackedVector3Array:
	if stance == "Guard":
		return PackedVector3Array([Vector3(-41,43,52), Vector3(-32,52,46), Vector3(-18,56,40),
			Vector3(-2,57,33), Vector3(14,51,25), Vector3(27,39,22), Vector3(32,24,21)])
	if stance == "Handle":
		# Seat the thumb on the outside of the bent index, below the guard.
		return PackedVector3Array([Vector3(-7,36,51), Vector3(7,38,47), Vector3(22,40,36),
			Vector3(32,39,25), Vector3(39,35,14), Vector3(44.5 if tier == 0 else 43,28,1),
			Vector3(42 if tier == 0 else 41,23,-10)])
	if power_grip:
		return PackedVector3Array([Vector3(-7,40,51), Vector3(7,44.4,47), Vector3(19,45.7,39), Vector3(27,51,28),
			Vector3(30,52.1,15.4), Vector3(31,56,-0.6), Vector3(31,55,-15)])
	match stance:
		"Rail":
			if fitted_rail:
				return PackedVector3Array([Vector3(-20.9,-13.3,53.9), Vector3(-14,-4.3,50.4), Vector3(-10,6.7,48.8),
					Vector3(-4.4,20.9,49.2), Vector3(-1.5,32.3,46.9), Vector3(-1.1,43.1,45.3), Vector3(-2.4,51,43.6)])
			return PackedVector3Array([Vector3(-29,-3,51), Vector3(-18,4,49), Vector3(-14,13,45),
				Vector3(-8,25,43.8), Vector3(-5,35,43), Vector3(-4.2,46,42), Vector3(-4,52,40)])
		"Magazine":
			return PackedVector3Array([Vector3(-38,42,53), Vector3(-27,48,51), Vector3(-15,48,48),
				Vector3(-2,44,47), Vector3(12,40,45), Vector3(22,34,40), Vector3(27,31,34)])
		"Brace":
			return PackedVector3Array([Vector3(-27.3,38.3,47.1), Vector3(-24.5,44.9,36.3), Vector3(-22,48.6,24.6), Vector3(-21.1,51.7,13.9),
				Vector3(-21.3,56.3,3.6), Vector3(-22.8,63,-6.1), Vector3(-20.5,70.9,-11.6)])
		"Device":
			return PackedVector3Array([Vector3(-47,42,52), Vector3(-45,51,43), Vector3(-41,59,34),
				Vector3(-36,65,28), Vector3(-31,71,25), Vector3(-26,77,22), Vector3(-23,80,19)])
		"Relax":
			return PackedVector3Array([Vector3(-40,39,54), Vector3(-33,49,55), Vector3(-24,57,56),
				Vector3(-12,63,57), Vector3(0,66,57), Vector3(12,67,55), Vector3(22,67,52)])
		"Cycle":
			return PackedVector3Array([Vector3(-37,42,51), Vector3(-26,48,44), Vector3(-12,47,36),
				Vector3(2,42,28), Vector3(10,35,17), Vector3(13,28,9), Vector3(12,23,1.6)])

	return PackedVector3Array([Vector3(-37,42,52), Vector3(-23,47,47), Vector3(-6,43,42),
		Vector3(10,36,37), Vector3(25,34,31), Vector3(32,33,20), Vector3(33,32,12)])
