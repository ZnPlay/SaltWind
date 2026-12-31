extends RefCounted

const Batch = preload("res://tools/art_batch.gd")
const WALL := Color("d8c9af")
const MORTAR := Color("978779")
const LIMESTONE := Color("e3daca")
const METAL := Color("4e5150")
const DARK := Color("342f28")
const GLASS := Color("283337")
const RUST := Color("744638")
const BLUE := Color("427080")
const WHITE := Color("ddd8bf")
var rng := RandomNumberGenerator.new()


func cistern(basin: Batch, p: Vector3, size: Vector2) -> void:
	# Every side meets the unchanged six-metre solid, including its top slab.
	basin.box(p + Vector3.UP * 1.193, Vector3(size.x - 0.12, 2.383, size.y - 0.12), MORTAR)
	basin.box(p + Vector3.UP * 0.149, Vector3(size.x, 0.298, size.y), MORTAR)
	basin.box(p + Vector3.UP * 2.39, Vector3(size.x, 0.22, size.y), LIMESTONE)
	basin.column(p + Vector3.UP * 2.504, 0.01, 2.53, 2.53, METAL, 24)
	for i in 4:
		var b := Basis(Vector3.UP, i * PI / 2)
		var mid := p + b.z * 2.947
		for j in 2:
			basin.panel(
				mid + b * Vector3((j - 0.5) * 2.927, 1.291, 0),
				b.x * 1.463,
				b.y * 0.992,
				Batch.QUARRY,
				Color("eceae8")
			)
		for end in [-1, 1]:
			basin.box(mid + b * Vector3(end * 2.806, 1.28, 0.012), Vector3(0.27, 2.02, 0.065), WALL, b)
		for y in [0.316, 2.23]:
			basin.box(mid + b * Vector3(0, y, 0.026), Vector3(5.89, 0.049, 0.054), LIMESTONE, b)
		# Inset inspection covers and a small enamel market plaque replace the
		# repeated ornament on the original blockout.
		if i % 2 == 1:
			var panel := mid + b * Vector3(1.215, 1.476, 0.026)
			basin.box(panel, Vector3(0.825, 0.729, 0.018), METAL, b)
			basin.signboard(panel + b.z * 0.015, b.x * 0.392, b.y * 0.342, 12)
		for v in [-1.97, -0.61]:
			var c := mid + b * Vector3(v, 0.776, 0.022)
			basin.face(c, b.x * 0.268, b.y * 0.195, MORTAR)
			basin.face(c + b.z * 0.006, b.x * 0.217, b.y * 0.149, DARK)
			for k in 6:
				basin.face(c + b * Vector3(0, (k - 2.5) * 0.051, 0.014), b.x * 0.217, b.y * 0.012, METAL)


func dress(town: Batch, lines: Batch, data: MarketLayout, foliage: Batch, shadow: MeshBatch) -> void:
	rng.seed = 840
	_outer_market(town, data)
	_tower(town, data.landmarks["藍釉水塔"])
	_kilns(town, data)
	_arch(town, Vector3(20.74, 0, 40))
	_arch(town, Vector3(90.44, 0, 40))
	_water_house(town, Vector3(73.5, 0, 25.0), 10.46)
	_water_house(town, Vector3(39.10, 0, 45.5), 9.57)
	for point: Vector3 in [
		Vector3(48, 4.16, 29.66),
		Vector3(59, 4.05, 50.64),
		Vector3(71.7, 4.15, 36.5),
		Vector3(42, 4.1, 50),
		Vector3(15.2, 4.11, 30.64),
		Vector3(90.6, 4.45, 50.46),
		Vector3(63.1, 4.42, 4.6),
		Vector3(70.7, 4.5, 74.2),
		Vector3(31, 4.3, 8.5),
		Vector3(15, 4.24, 50.6),
		Vector3(111, 3.9, 46.5),
		Vector3(101.3, 6.39, 76.5),
		Vector3(13.4, 6.39, 72.3),
		Vector3(73, 4.1, 74.8)
	]:
		_palm(town, point, foliage, shadow)
	for pair in [
		[Vector3(40.37, 6.48, 30.76), Vector3(41.43, 6.84, 47.13)],
		[Vector3(62.19, 6.33, 30.82), Vector3(63.22, 6.87, 49.24)],
		[Vector3(35.14, 5.52, 32.8), Vector3(39.97, 6.71, 43.33)],
		[Vector3(85.55, 5.72, 32.86), Vector3(86.28, 5.70, 47.15)]
	]:
		for point: Vector3 in pair:
			assert(not data.walkable(floori(point.x), floori(point.z)) or data.building_at(point))
			var base := Vector3(point.x, 3.18 if data.building_at(point) else 4.13, point.z)
			_beam(lines, base, point + Vector3.UP * 0.24, 0.099, METAL)
			lines.box(point, Vector3(0.24, 0.33, 0.143), DARK)
		_wires(lines, pair[0], pair[1], 3)
	for id: String in ["T", "W", "CT", "E", "A", "B", "NW", "NE", "SW", "SE"]:
		var center := data.center(id)
		var ns := id in ["CT", "T", "W", "E"]
		var axis := Vector3.BACK if ns else Vector3.RIGHT
		var half := axis * float(data.rooms[id][3 if ns else 2]) * 0.5
		var start := center - half + Vector3.UP * rng.randf_range(4.5, 4.77)
		var end := center + half + Vector3.UP * rng.randf_range(4.5, 4.77)
		# Anchor cables to solid parapets even where the room opens into a lane.
		var side := axis.cross(Vector3.UP)
		for offset: float in [-3.55, 3.58, -4.53, 4.65, 0]:
			var from: Vector3 = start + side * offset - axis * 0.073
			var to: Vector3 = end + side * offset + axis * 0.073
			if (
				not data.walkable(floori(from.x), floori(from.z))
				and not data.walkable(floori(to.x), floori(to.z))
			):
				_wires(lines, from, to, 2)
				break
	# Lightweight arid ridge beyond the playable blocks.
	for i in 43:
		var angle := TAU * i / 43.0
		var c := Vector3(56, 0, 40) + Vector3(cos(angle) * 103, 0, sin(angle) * 89)
		var h := rng.randf_range(6.8, 14.0)
		town.column(c, h * 2, 22.0, rng.randf_range(0.9, 4.3), Color("b8a398"), 7)


# Distinct silhouettes for the four outer courtyards. All towers sit
# behind solid walls. The hanging fabric starts above the jump envelope.
func _outer_market(town: Batch, data: MarketLayout) -> void:
	var up := Vector3.UP
	var p := data.center("A2")
	for i in 3:
		var x := -6.1 + 4.65 * i
		var left := p + Vector3(x, 5.23, -9.05)
		var right := left + Vector3(3.84, -0.26, 0)
		var tip := p + Vector3(x + 4.71, 5.42, 9.03)
		var low := (left + right + tip) / 3.0 - up * 0.77
		var cloth := BLUE if i != 1 else Color("c69557")
		for edge in [[left, right], [right, tip], [tip, left]]:
			town.triangle(edge[0], edge[1], low, cloth.darkened(0.10))
			town.triangle(edge[1], edge[0], low, cloth)
			_beam(town, edge[0], edge[1], 0.035, WHITE)
		for end: Vector3 in [left, right, tip]:
			_beam(town, end - up * 0.96, end + up * 0.17, 0.09, DARK)

	p = data.landmarks["風車磨坊"]
	town.column(p + up * 6.4, 9.2, 2.74, 1.85, WALL, 16)
	town.column(p + up * 11.82, 1.8, 2.36, 0.22, BLUE, 16)
	town.column(p + up * 9.25, 0.48, 2.15, 2.15, MORTAR, 16)
	var hub := p + Vector3(0, 10.38, 2.52)
	for i in 4:
		var b := Basis(Vector3.BACK, i * PI * 0.5 + 0.43)
		town.box(hub + b.y * 2.16, Vector3(0.18, 4.5, 0.17), DARK, b)
		town.box(hub + b * Vector3(0.56, 2.72, 0.08), Vector3(1.03, 3.22, 0.07), WHITE, b)
		for j in 6:
			town.box(hub + b * Vector3(0.54, 1.22 + j * 0.6, 0.13), Vector3(1.1, 0.06, 0.06), RUST, b)
	town.column(hub + Vector3.FORWARD * 0.49, 1.62, 0.44, 0.32, METAL, 14, Basis(Vector3.RIGHT, PI * 0.5))

	p = data.landmarks["鹽倉拱廊"] + up * 7.6
	for i in range(-2, 3):
		var pillar := p + Vector3(i * 4.2, 0, 0)
		town.box(pillar - up * 2.33, Vector3(1.1, 4.75, 1.87), LIMESTONE)
		town.box(pillar, Vector3(1.43, 0.37, 2.1), MORTAR)
		if i == 2:
			break
		var mid := pillar + Vector3.RIGHT * 2.1
		for j in 12:
			var arch := Basis(Vector3.BACK, (j - 5.5) * PI / 12.0)
			town.box(mid + arch.y * 1.82, Vector3(0.51, 0.62, 1.74), WHITE if j % 2 else WALL, arch)
	town.box(p + up * 2.25, Vector3(18.1, 0.48, 2.05), MORTAR)
	town.box(p + up * 2.72, Vector3(18.3, 0.46, 2.22), LIMESTONE)

	p = (data.landmarks["西銅槽"] + data.landmarks["東銅槽"]) * 0.5
	for side: int in [-1, 1]:
		var vat := p + Vector3.RIGHT * (side * 3.3)
		town.column(vat + up * 6.08, 5.9, 2.5, 2.51, Color("b56437"), 20)
		town.column(vat + up * 9.48, 0.9, 2.65, 0.56, Color("54847b"), 20)
		for j in 4:
			town.column(vat + up * (5.48 + j * 1.15), 0.12, 2.55, 2.55, DARK, 20)
		town.column(vat + up * 10.82, 1.9, 0.26, 0.26, METAL)
	town.column(p + up * 11.68, 7.12, 0.26, 0.26, METAL, 10, Basis(Vector3.BACK, PI * 0.5))


func _arch(town: Batch, p: Vector3) -> void:
	# The two shallow crossings are above the maximum jump height.
	town.box(p + Vector3.UP * 4.52, Vector3(2.92, 1.023, 6.8), WALL)
	for s: float in [-1.0, 1.0]:
		var b := Basis(Vector3.UP, s * PI * 0.5)
		var edge := p + Vector3.UP * 3.30 + b.z * 1.465
		town.box(edge + b * Vector3(0, 1.67, 0.05), Vector3(6.08, 0.139, 0.25), LIMESTONE, b)
		for i in 18:
			var a := PI * i / 18.0
			var c := PI * (i + 1) / 18.0
			var x := b.x * (cos(a) * 3.0) + b.y * (sin(a) * 0.73)
			var y := b.x * (cos(c) * 3.0) + b.y * (sin(c) * 0.73)
			town.quad(
				edge + y,
				edge + x,
				edge + b.x * x.dot(b.x) + b.y * 0.732,
				edge + b.x * y.dot(b.x) + b.y * 0.732,
				WALL
			)
			town.quad(edge + x, edge + y, edge + y - b.z * 1.468, edge + x - b.z * 1.468, WALL.darkened(0.2))
			var start := edge + b.z * 0.027
			var color := WALL.darkened(0.045 * (i % 4))
			town.quad(start + y, start + x, start + x + b.y * 0.225, start + y + b.y * 0.225, color)
		for i: int in [-1, 1]:
			town.signboard(
				edge + b * Vector3(i * 1.95, 1.174, 0.035), b.x * 0.31, b.y * 0.275, 10 if i * s > 0 else 11
			)


func _tower(town: Batch, p: Vector3) -> void:
	var up := Vector3.UP
	var b := Basis.IDENTITY
	town.column(p + up * 6.162, 9.45, 1.69, 1.34, WALL, 22)
	town.column(p + up * 10.09, 1.61, 1.417, 2.83, LIMESTONE, 32)
	town.column(p + up * 12.26, 2.97, 2.83, 2.831, BLUE, 36)
	for h in [10.92, 11.10, 13.43, 13.69]:
		town.column(p + up * h, 0.092, 2.891, 2.891, WHITE, 36)
	town.column(p + up * 14.03, 0.654, 2.94, 0.516, METAL, 32)
	for i in 12:
		b = Basis(up, TAU * i / 12)
		town.box(p + b * Vector3(0, 12.283, 2.832), Vector3(0.059, 2.858, 0.032), BLUE.darkened(0.16), b)
		town.box(p + b * Vector3(0, 8.397, 1.44), Vector3(0.29, 0.617, 0.048), DARK, b)
		var point := p + b * Vector3(0, 14.24, 2.80)
		town.box(point, Vector3(0.029, 0.95, 0.028), DARK, b)
		var next := p + up * 14.24 + b.z.rotated(up, TAU / 12) * 2.80
		_beam(town, point + up * 0.45, next + up * 0.45, 0.038, METAL)
	var c := p + Vector3(0, 12.245, 2.92)
	town.signboard(c, Vector3.RIGHT * 0.94, up * 0.822, 10)
	var aerial := p + up * 15.132
	town.box(aerial, Vector3(0.032, 2.648, 0.032), DARK)
	town.box(aerial + up * 0.97, Vector3(0.886, 0.03, 0.05), DARK)


func _kilns(town: Batch, data: MarketLayout) -> void:
	for i: int in [-1, 0, 1]:
		var c := data.landmarks[["西陶窯", "中陶窯", "東陶窯"][i + 1]]
		var h := 11.78 if i == 0 else 8.92
		var clay := Color("ac6652").darkened(absf(i) * 0.12)
		# The western two chimney bases sit on the kiln office roof.
		var base := MarketBuilding.RISE * 2 if i <= 0 else 2.48
		town.column(c + Vector3.UP * (base + 8.02) * 0.5, 8.02 - base, 2.25 if i <= 0 else 3.17, 1.31, clay, 18)
		town.column(c + Vector3.UP * (7.15 + (h - 7.15) / 2), h - 7.15, 1.67, 0.99, clay, 18)
		for y in [0.0, 0.47, 1.82]:
			var radius: float = 1.107 + y * 0.154
			town.column(c + Vector3.UP * (h - y), 0.24, radius, radius, RUST, 18)
		for j in 12:
			var b := Basis(Vector3.UP, j * TAU / 12)
			town.face(c + b * Vector3(0, h - 1.12, 1.211), b.x * 0.151, b.y * 0.362, DARK)
		if i == 0:
			town.signboard(c + Vector3(0, 8.71, -1.612), Vector3.LEFT * 0.864, Vector3.UP * 0.765, 11)


func _water_house(town: Batch, p: Vector3, h: float) -> void:
	var top := p + Vector3.UP * h
	town.box(p + Vector3.UP * (h * 0.5), Vector3(3.96, h, 3.97), WALL)
	town.box(top, Vector3(4.15, 0.25, 4.175), LIMESTONE)
	town.box(top + Vector3.UP * 0.94, Vector3(2.10, 1.72, 2.12), WALL)
	town.box(top + Vector3.UP * 1.84, Vector3(2.29, 0.12, 2.24), LIMESTONE)
	for i in 4:
		var b := Basis(Vector3.UP, TAU * i / 4)
		town.box(top + b * Vector3(0, -1.94, 2.016), Vector3(4, 0.158, 0.19), MORTAR, b)
		for x in [-1.1, 0, 1.1]:
			var center := top + b * Vector3(x, -0.989, 1.99)
			town.face(center, b.x * 0.349, b.y * 0.622, DARK)
			town.face(center + b.z * 0.02, b.x * 0.033, b.y * 0.617, MORTAR)
		town.face(top + b * Vector3(0, 0.886, 1.071), b.x * 0.476, b.y * 0.432, GLASS)
	town.box(top + Vector3(0.474, 3.19, 0.225), Vector3(0.042, 3.421, 0.058), METAL)
	town.box(top + Vector3(0.474, 4.38, 0.225), Vector3(1.75, 0.042, 0.058), METAL)


func _palm(town: Batch, base: Vector3, foliage: Batch, shadow: MeshBatch) -> void:
	var top := (
		base + Vector3(rng.randf_range(-0.66, 0.66), rng.randf_range(4.8, 7.1), rng.randf_range(-0.5, 0.5))
	)
	var axis := Basis(Quaternion(Vector3.UP, base.direction_to(top)))
	town.column((base + top) * 0.5, base.distance_to(top), 0.22, 0.14, Color("674f39"), 8, axis)
	town.column(top - Vector3.UP * 0.25, 0.91, 0.22, 0.41, Color("594831"), 7)
	for i in 17:
		var a := float(i) * 2.39996
		var f := Vector3(cos(a), 0, sin(a))
		var r := f.cross(Vector3.UP)
		var high := rng.randf_range(0.12, 0.62)
		var stretch := rng.randf_range(1.9, 3.72)
		var dye := Color("61674d").lerp(Color("b8bf86"), rng.randf())
		var last := top
		var width := stretch * 0.179
		# Five strips carry one shared cutout. Fewer, narrower solid strips
		# proxy the sun occlusion at bake time. They never enter the scene.
		var bank := r.rotated(f, rng.randf_range(-0.93, 0.93))
		for j in 5:
			var t := float(j + 1) / 5.0
			var next := top + f * (t * stretch) + Vector3.UP * stretch * (1.73 * t * high - t * t * 0.889)
			var extent := bank * width
			foliage.panels[foliage.vertices.size()] = Rect2(j * 0.2, 0, 0.2, 1)
			foliage.quad(last - extent, next - extent, next + extent, last + extent, dye)
			var low := extent * (sin(0.85 * PI * t) * 0.60)
			shadow.quad(last - low, next - low, next + low, last + low, dye)
			last = next


func _wires(lines: Batch, a: Vector3, b: Vector3, count: int) -> void:
	for c in count:
		var drop := rng.randf_range(0.24, 0.945)
		# Group service lines into thick bundles. Single strands become
		# flickering dashes in a 720p image with no multisampling.
		if c == 0:
			continue
		var offset := Vector3.UP * (c - count * 0.5) * 0.16
		var side := a.direction_to(b).cross(Vector3.UP).normalized()
		var cable := Color("45413a") if c == 1 else Color("645b52")
		var prev := a + offset
		for j in 12:
			var t := (j + 1) / 12.0
			var end := a.lerp(b, t) + offset - Vector3.UP * (t * (1.0 - t) * 4.0 * drop)
			# The same pair of cross sections is shared along the curve,
			# avoiding end caps at every segment.
			for axis: Vector3 in [Vector3.UP, side]:
				var r := axis * 0.022
				lines.quad(prev - r, end - r, end + r, prev + r, cable)
				lines.quad(prev + r, end + r, end - r, prev - r, cable)
			prev = end


func _beam(target: Batch, a: Vector3, b: Vector3, width: float, tint: Color) -> void:
	var axis := Basis(Quaternion(Vector3.UP, a.direction_to(b)))
	target.box((a + b) * 0.5, Vector3(width, a.distance_to(b), width), tint, axis)
