extends RefCounted

# All structural pieces share the collision baker and masonry mesh. Paint,
# timber and shop fittings are batched with the nearest street frontage.
const Batch = preload("res://tools/art_batch.gd")
const H := MarketBuilding.RISE
const W := MarketBuilding.WIDTH
const D := MarketBuilding.DEPTH
const T := MarketBuilding.WALL
const TOP := MarketBuilding.STAIR_TOP
const FOOT := MarketBuilding.STAIR_FOOT
const EDGE := MarketBuilding.STAIR_EDGE
const OAK := Color("79583f")
const PLASTER := Color("eddebf")
const LIMESTONE := Color("cabba6")
const IRON := Color("494747")
const SIGNS := [3, 1, 2, 7, 4, 5]
const DYES := [Color("467774"), Color("526c88"), Color("a36737"),
	Color("65816b"), Color("ad5438"), Color("446a78")]
var house: MarketBuilding
var shell: MeshBatch
var trim: Batch
var solid: Callable
var dye: Color


func build(building: MarketBuilding, walls: MeshBatch, shop: Batch, detail: Batch, collision: Callable) -> void:
	house = building
	shell = walls
	trim = shop
	solid = collision
	dye = DYES[house.style]
	_block(0, 0, 0, W, T, H * 2)
	_block(0, T, 0, T, D - T, H * 2)
	_front(false, house.entry_z)
	_front(true, 10)
	_block(0, 0, H * 2 - 0.2, W, D, 0.2)
	# The floor wraps the stairwell. Keep the head of the stair open and
	# close off the space under it so a crouched actor cannot get trapped.
	_block(0, 4, H - 0.2, W, D - 4, 0.2)
	_block(0, 0, H - 0.2, TOP, 4, 0.2)
	_block(FOOT, 0, H - 0.2, W - FOOT, 4, 0.2)
	_block(TOP, EDGE, 0, FOOT - TOP, 4 - EDGE, H * 2 - 0.2)
	_block(TOP - MarketBuilding.RISER_WALL, T, 0, MarketBuilding.RISER_WALL, EDGE - T, H - 0.2)
	_block(FOOT, T, H, MarketBuilding.LANDING_WALL, EDGE - T, 1.1)
	_flight()
	for piece in house.furniture:
		solid.call(piece.get_center(), piece.size)
		if piece.size.y > H - 0.3:
			shell.box(piece.get_center(), piece.size, PLASTER.darkened(0.09))
		else:
			_cabinet(piece)
	for level in [0.0, H]:
		_room(level)
		_display(detail, level)


func _block(x: float, z: float, y: float, width: float, depth: float, height: float) -> void:
	if width <= 0 or depth <= 0:
		return
	var center := house.at(x + width * 0.5, z + depth * 0.5, y + height * 0.5)
	var size := (house.at(width, depth, height) - house.origin).abs()
	shell.box(center, size, PLASTER)
	solid.call(center, size)


func _front(side: bool, start: int) -> void:
	var normal := house.across if side else house.along
	var edge := house.at(0, D) if side else house.at(W, 0)
	var axis := house.along if side else house.across
	var span := W if side else D
	var right := Vector3.UP.cross(normal)
	var up := Vector3.UP
	var mid := edge + axis * (start + 2)
	# A real passage below and a firing window above. The sill is just
	# above jump height. No painted panes or physics walls across the view.
	for segment in [Vector2(0, start), Vector2(start + 4, span)]:
		var length: float = segment.y - segment.x
		var center: Vector3 = edge + axis * (segment.x + length * 0.5) + up * H - normal * T * 0.5
		var size := axis.abs() * length + normal.abs() * T + up * H * 2
		shell.box(center, size, PLASTER)
		solid.call(center, size)
		for level in [0, H]:
			var face: Vector3 = center - up * (H - level) + normal * (T * 0.5 + 0.012)
			trim.panel(face + up * 0.25, right * length * 0.5, up * 0.25, Batch.BLOCK)
			if length >= 3.0:
				var w := minf(1.28, length * 0.27)
				trim.panel(face + up * 1.62, right * w, up * 0.82, Batch.SHUTTER, dye.lightened(0.3))
				trim.box(face + up * 0.76, axis.abs() * (2 * w + 0.18) + normal.abs() * 0.29 + up * 0.10, LIMESTONE)
	for band in [Vector2(2.62, H + 1.10), Vector2(H + 2.59, H * 2)]:
		var center: Vector3 = mid - normal * T * 0.5 + up * (band.x + band.y) * 0.5
		var size: Vector3 = axis.abs() * 4.0 + normal.abs() * T + up * (band.y - band.x)
		shell.box(center, size, PLASTER)
		solid.call(center, size)
	for s in [-1, 1]:
		var jamb: Vector3 = mid + right * (2.08 * s)
		trim.box(jamb + up * 1.34, axis.abs() * 0.16 + up * 2.68 + normal.abs() * 0.21, dye)
		trim.box(jamb + up * (H + 1.83), axis.abs() * 0.16 + up * 1.67 + normal.abs() * 0.19, OAK)
		trim.panel(jamb + up * (H + 1.82) + right * (0.40 * s) + normal * 0.03,
			right * 0.31, up * 0.72, Batch.SLATS, dye.lightened(0.23))
	for y in [2.72, H + 1.04, H + 2.68, H * 2 - 0.09]:
		trim.box(mid + up * y, axis.abs() * 4.53 + up * 0.17 + normal.abs() * 0.49, dye)
	trim.box(mid + up * 3.29 + normal * 0.06, axis.abs() * 4.04 + up * 1.04 + normal.abs() * 0.14, OAK)
	trim.signboard(mid + up * 3.29 + normal * 0.133, right * 1.92, up * 0.47, SIGNS[house.style])
	# The setback and the striped canopy identify open entrances from afar.
	for i in 9:
		var color := dye if i % 2 == 0 else PLASTER
		var p: Vector3 = mid + up * 3.92 + right * (i - 4) * 0.5 + normal * 0.54
		trim.box(p, axis.abs() * 0.5 + up * 0.052 + normal.abs() * 1.09, color)
		trim.box(p + normal * 0.54 - up * 0.064, axis.abs() * 0.5 + up * 0.15 + normal.abs() * 0.04, color)


func _flight() -> void:
	var up := Vector3.UP
	var normal := house.along
	var start := house.at(FOOT, (T + EDGE) * 0.5)
	var run := float(FOOT - TOP)
	var width := EDGE - T
	var rise := H / 20.0
	# Match each tread centre to the smooth capsule ramp within half a step.
	trim.face(house.at(TOP, (T + EDGE) * 0.5, H - rise * 0.25) + normal * 0.001,
		up.cross(normal) * width * 0.5, up * rise * 0.25, LIMESTONE)
	for i in 20:
		var p := start - normal * (run * (i + 0.5) / 20) + up * rise * (i + 0.5)
		var right := up.cross(normal)
		trim.panel(p, right * width * 0.5, -normal * (run / 40.0), Batch.QUARRY, LIMESTONE)
		var lip := p + normal * (run / 40.0)
		trim.face(lip - up * rise * 0.5, right * width * 0.5, up * rise * 0.5, dye)
		trim.face(lip - up * 0.015 + normal * 0.005, right * width * 0.5, up * 0.015, LIMESTONE)
	var rail := (up * H - normal * run)
	for s in [-1, 1]:
		var p: Vector3 = start + up * 0.96 + house.across * s * (width * 0.5 - 0.07)
		var basis := Basis(Quaternion(Vector3.RIGHT, rail.normalized()))
		trim.box(p + rail * 0.5, Vector3(rail.length(), 0.082, 0.082), OAK, basis)
		for i in 5:
			trim.box(p + rail * (i * 0.25) - up * 0.47, Vector3(0.042, 0.97, 0.042), IRON)


func _room(y: float) -> void:
	var up := Vector3.UP
	var normal := house.across
	var right := up.cross(normal)
	# Weathered timber beams and chalked slats on the long stair wall.
	for x in [2.0, 6.0, 10.0, 13.0]:
		trim.box(house.at(x, 6.9, y + H - 0.30), normal.abs() * 5.79 + up * 0.20 + right.abs() * 0.17, OAK)
	var center := house.at(7.5, 4.01, y)
	for i in 4:
		trim.panel(center + up * 0.53 + right * (i - 1.5) * 1.75, right * 0.875, up * 0.52,
			Batch.BLOCK, dye.lightened(0.46))
	trim.box(center + up * 1.05, right.abs() * 7 + up * 0.08 + normal.abs() * 0.05, OAK)
	trim.box(center + up * 2.02, right.abs() * 2.28 + up * 0.81 + normal.abs() * 0.068, OAK)
	trim.signboard(center + up * 2.02 + normal * 0.04, right * 1.08, up * 0.34, SIGNS[house.style])
	# A runner and painted door surrounds visually lead back out to the street.
	var rug := house.at(2.3, 7.0, y + 0.008)
	var forward := up.cross(right)
	trim.panel(rug, right * 1.42, forward * 1.91, Batch.CANVAS, dye.lightened(0.14))
	for s in [-1, 1]:
		for inset in [0.08, 0.13]:
			trim.face(rug + up * 0.002 + forward * (1.91 - inset) * s,
				right * (1.42 - inset), forward * 0.016, LIMESTONE)
			trim.face(rug + up * 0.002 + right * (1.42 - inset) * s,
				right * 0.016, forward * (1.91 - inset), LIMESTONE)
	var outer := house.at(0, D - T - 0.012, y)
	for x in [0.5, 2.5, 4.5, 6.5, 8.5]:
		var column: Vector3 = outer + house.along * (x + 0.87)
		trim.panel(column + up * 0.49, -right * 0.865, up * 0.47, Batch.TIMBER, dye.lightened(0.45))
		trim.box(column + up * 0.99, right.abs() * 1.75 + up * 0.058 + normal.abs() * 0.05, OAK)
		if x > 5:
			continue
		trim.box(column + up * 1.95, right.abs() * 1.52 + up * 1.63 + normal.abs() * 0.044, OAK)
		trim.panel(column + up * 1.95 - normal * 0.024, -right * 0.71, up * 0.77,
			Batch.SLATS if x != 2.5 else Batch.WINDOW, Color("d8cabc"))
	for x in [9.91, 14.09]:
		trim.box(outer + house.along * x + up * 1.32,
			right.abs() * 0.16 + up * 2.64 + normal.abs() * 0.09, dye)
	trim.box(outer + house.along * 12 + up * 2.71, right.abs() * 4.34 + up * 0.18 + normal.abs() * 0.09, dye)
	var wall := house.at(T + 0.008, 6.6, y)
	var tangent := up.cross(house.along)
	for i in 3:
		var p := wall + tangent * ((i - 1) * 1.73)
		trim.panel(p + up * 1.52, tangent * 0.83, up * 1.39, Batch.TIMBER, Color("d4bda4"))
		trim.panel(p + up * 1.86 + house.along * 0.01, tangent * 0.65, up * 0.77,
			Batch.CANVAS if house.style % 2 else Batch.SLATS, dye.lightened(0.5))
	for x in [3.6, 11.6]:
		var lamp := house.at(x, 6.55, y + H - 0.246)
		trim.box(lamp, Vector3(0.82, 0.10, 0.29), IRON)
		trim.box(lamp - up * 0.07, Vector3(0.77, 0.054, 0.24), Color("fff7cb"))


# Shallow displays fit behind the capsule clearance on the back wall.
# Keep the goods in the distance-capped fittings batch, off the sightlines.
func _display(detail: Batch, y: float) -> void:
	var up := Vector3.UP
	var n := house.along
	var r := up.cross(n)
	var wall := house.at(T + 0.025, 6.6, y)
	var ledge := r.abs() * 1.57 + n.abs() * 0.23 + up * 0.044
	if house.style == 2:
		# Garage. A spanner rack with a row of open jaws.
		detail.box(wall + up * 1.69 + n * 0.06, ledge, IRON)
		for i in 6:
			var tool := wall + r * (i - 2.5) * 0.216 + up * 1.72 + n * 0.1
			var length := 0.54 - i * 0.044
			detail.box(tool + up * (0.05 - length * 0.5), r.abs() * 0.049 + n.abs() * 0.026 + up * length, LIMESTONE)
			for s in [-1, 1]:
				detail.box(tool + up * 0.078 + r * 0.047 * s,
					r.abs() * 0.035 + n.abs() * 0.03 + up * 0.093, LIMESTONE)
		return
	for row in 2:
		var shelf := wall + up * (1.38 + row * 0.54) + n * 0.099
		detail.box(shelf, ledge, OAK)
		for i in 5:
			var p := shelf + r * (i - 2) * 0.27 + up * 0.022
			if house.style in [0, 3]:
				# Spices and salt are sold in shallow clay bowls.
				var spice: Color = [Color("ac4634"), Color("ecad38"), Color("907c41")][(i + row) % 3]
				detail.column(p + up * 0.054, 0.108, 0.068, 0.113, OAK, 8)
				detail.column(p + up * 0.174, 0.132, 0.112, 0.012, spice if house.style == 0 else PLASTER, 8)
			elif house.style == 4:
				# The grocer keeps labelled tins in two alternating colours.
				var tin := dye if (i + row) % 2 == 0 else Color("c28b3a")
				detail.column(p + up * 0.14, 0.28, 0.096, 0.096, tin, 8)
				detail.face(p + up * 0.157 + n * 0.098, r * 0.052, up * 0.032, PLASTER)
			else:
				# Tea and coffee pots with a contrasting rim and lid.
				var glaze := dye if i % 2 else LIMESTONE
				detail.column(p + up * 0.122, 0.244, 0.083, 0.11, glaze, 8)
				detail.column(p + up * 0.273, 0.058, 0.115, 0.038, IRON, 8)


func _cabinet(piece: AABB) -> void:
	var up := Vector3.UP
	var center := piece.get_center()
	var half := piece.size * 0.5
	trim.box(center, piece.size - Vector3.ONE * 0.02, OAK)
	for n: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
		var r := up.cross(n)
		var face := center + n * n.abs().dot(half)
		var x := r.abs().dot(half)
		trim.panel(face, r * (x - 0.035), up * (half.y - 0.04), Batch.TIMBER)
		trim.box(face + up * (half.y - 0.17), r.abs() * x * 1.95 + up * 0.18 + n.abs() * 0.014, dye)
		for s in [-1, 1]:
			trim.box(face + r * s * (x - 0.04), r.abs() * 0.074 + up * half.y * 2 + n.abs() * 0.017, IRON)
	trim.panel(center + up * half.y, Vector3.RIGHT * half.x, Vector3.FORWARD * half.z, Batch.TIMBER)
