extends RefCounted

# The baked trim, collision and navmesh start from the same wall openings.
const Batch = preload("res://tools/art_batch.gd")
const Balconies = preload("res://tools/market_balconies.gd")
const Furnishings = preload("res://tools/room_fittings.gd")
const H := MarketBuilding.RISE
const T := MarketBuilding.WALL
const TOP := MarketBuilding.STAIR_TOP
const FOOT := MarketBuilding.STAIR_FOOT
const EDGE := MarketBuilding.STAIR_EDGE
const OAK := Color("79583f")
const PLASTER := Color("eddebf")
const LIMESTONE := Color("cabba6")
const IRON := Color("494747")
const SIGNS := {
	"spice": 3, "tea": 1, "repair": 2, "salt": 7, "grocer": 4, "coffee": 5,
	"clinic": 14, "post": 15, "office": 16, "pharmacy": 8, "bakery": 0,
	"dispatch": 6, "cloth": 9, "barber": 18, "press": 17, "books": 19,
	"laundry": 20, "freight": 21, "dispensary": 8,
}
const DYES := [Color("467774"), Color("526c88"), Color("a36737"),
	Color("65816b"), Color("ad5438"), Color("446a78"), Color("3f776a"), Color("996237")]
var layout: MarketLayout
var house: MarketBuilding
var shell: MeshBatch
var trim: Batch
var solid: Callable
var dye: Color
var galleries: Balconies
var sign_id: int
var plaster: Color


func _init(district: MarketLayout) -> void:
	layout = district


func build(building: MarketBuilding, walls: MeshBatch, shop: Batch, detail: Batch, collision: Callable, decor: Balconies) -> void:
	house = building
	shell = walls
	trim = shop
	solid = collision
	galleries = decor
	sign_id = SIGNS.get(house.kind, 22)
	dye = DYES[house.style % DYES.size()]
	plaster = PLASTER.lerp(Color("f7f4eb") if house.origin.z < 40 else Color("d99771"), 0.32)
	var height := H * (2 if house.upstairs else 1)
	for wall: String in ["N", "E", "S", "W"]:
		_elevation(wall, height)
	_block(0, 0, height - 0.2, house.width, house.depth, 0.2, true)
	var extent := (house.at(house.width, house.depth) - house.origin).abs()
	var mid := house.at(house.width * 0.5, house.depth * 0.5, height)
	trim.box(mid, extent + Vector3(0.28, 0.15, 0.28), LIMESTONE)
	if house.upstairs:
		# The floor wraps the stairwell. Leave headroom on the incline and
		# close off the wedge below so a crouched actor cannot get trapped.
		_block(0, 4, H - 0.2, house.width, house.depth - 4, 0.2)
		_block(0, 0, H - 0.2, TOP, 4, 0.2)
		_block(FOOT, 0, H - 0.2, house.width - FOOT, 4, 0.2)
		_block(TOP, EDGE, 0, FOOT - TOP, 4 - EDGE, H * 2 - 0.2)
		_block(TOP - MarketBuilding.RISER_WALL, T, 0, MarketBuilding.RISER_WALL, EDGE - T, H - 0.2)
		_block(FOOT, T, H, MarketBuilding.LANDING_WALL, EDGE - T, 1.1)
		_flight()
	var furnishings := Furnishings.new(shop, detail, dye, house)
	for item in house.furniture:
		var box := item.box
		solid.call(box.get_center(), box.size)
		if item.item == "wall":
			_partition(box.get_center(), box.size)
			trim.box(box.get_center() - Vector3.UP * 1.4, box.size * Vector3(1, 0, 1) + Vector3(0.06, 0.20, 0.06), OAK)
		else:
			furnishings.decorate(item)
	for level in [0.0, H] if house.upstairs else [0.0]:
		_room(level, detail)


# Room partitions are sealed directly against the floor and ceiling.
# Omit buried faces from both the lighting atlas and the depth pass.
func _partition(center: Vector3, size: Vector3) -> void:
	var dx := Vector3.RIGHT * (size.x * 0.5)
	var dy := Vector3.UP * (size.y * 0.5)
	var dz := Vector3.BACK * (size.z * 0.5)
	var paint := plaster.lightened(0.06)
	for s in [-1, 1]:
		shell.face(center + dz * s, dx * s, dy, paint)
		shell.face(center + dx * s, -dz * s, dy, paint)


func _block(x: float, z: float, y: float, width: float, depth: float, height: float, roof := false) -> void:
	if width <= 0 or depth <= 0:
		return
	var center := house.at(x + width * 0.5, z + depth * 0.5, y + height * 0.5)
	var size := (house.at(width, depth, height) - house.origin).abs()
	if roof:
		# The roof meets four walls. Floor slabs are kept solid at the stairwell.
		var dx := Vector3.RIGHT * size.x * 0.5
		var dz := Vector3.BACK * size.z * 0.5
		var dy := Vector3.UP * height * 0.5
		shell.face(center + dy, dx, -dz, plaster)
		shell.face(center - dy, dx, dz, plaster)
	else:
		shell.box(center, size, plaster)
	solid.call(center, size)


func _elevation(wall: String, height: float) -> void:
	var across := wall in ["N", "S"]
	var span := house.width if across else house.depth
	var edge := house.at(house.width if wall == "E" else 0, house.depth if wall == "S" else 0)
	var axis := house.along if across else house.across
	var normal := house.outward(wall)
	var cuts: Array[MarketBuilding.Opening] = []
	for door in house.doors:
		if door.wall == wall:
			cuts.append(door)
	for window in house.windows:
		if window.wall == wall:
			_window(window)
			if not house.upstairs:
				cuts.append(window)
	cuts.sort_custom(func(a, b): return a.start < b.start)
	# Strips in the other direction already close the two corners.
	var first := 0.0 if across else T
	for i in cuts.size():
		var cut := cuts[i]
		_wall(edge, normal, axis, first, cut.start, height)
		# Two cottages have a door adjoining a window. Close the exposed
		# end of its sill and the short step between the lintels.
		if i > 0 and cut.start == first:
			var end := edge + axis * first - normal * T * 0.5
			var direction := axis if house.doors.has(cut) else -axis
			var across_end := Vector3.UP.cross(direction) * (T * 0.5)
			shell.face(end + Vector3.UP * 0.575, across_end, Vector3.UP * 0.575, plaster)
			shell.face(end + Vector3.UP * 2.415, across_end, Vector3.UP * 0.025, plaster)
		var mid := cut.center - normal * T * 0.5
		if house.doors.has(cut):
			_portal(cut)
			if house.upstairs:
				_panel(mid, normal, cut.width, 2.62, H + 1.10)
				_panel(mid, normal, cut.width, H + 2.59, height)
			else:
				_panel(mid, normal, cut.width, 2.44, height)
		else:
			_panel(mid, normal, cut.width, 0, 1.15)
			_panel(mid, normal, cut.width, 2.39, height)
		first = cut.start + cut.width
	_wall(edge, normal, axis, first, span if across else span - T, height)


func _panel(base: Vector3, normal: Vector3, span: float, low: float, high: float, pier := false) -> void:
	var size := Vector3.UP.cross(normal).abs() * span + normal.abs() * T + Vector3.UP * (high - low)
	var center := base + Vector3.UP * ((low + high) * 0.5)
	# Only the front and back faces are continuous. A full-height pier
	# closes a jamb at either end. Lintels and sills meet those jambs.
	var side := Vector3.UP.cross(normal) * (span * 0.5)
	var rise := Vector3.UP * ((high - low) * 0.5)
	var out := normal * (T * 0.5)
	shell.face(center + out, side, rise, plaster)
	shell.face(center - out, -side, rise, plaster)
	if pier:
		shell.face(center + side, -out, rise, plaster)
		shell.face(center - side, out, rise, plaster)
	else:
		if low > 0:
			shell.face(center - rise, side, out, plaster)
		if high < H * (2 if house.upstairs else 1):
			shell.face(center + rise, side, -out, plaster)
	solid.call(center, size)


func _wall(edge: Vector3, normal: Vector3, axis: Vector3, first: float, last: float, height: float) -> void:
	var span := last - first
	if span < 0.01:
		return
	var center := edge + axis * (first + last) * 0.5
	_panel(center - normal * T * 0.5, normal, span, 0, height, true)
	var right := Vector3.UP.cross(normal)
	var up := Vector3.UP
	var face := center + normal * 0.013
	var inside := center - normal * (T + 0.018)
	trim.panel(face + up * 0.26, right * span * 0.5, up * 0.25, Batch.BLOCK)
	for level in [0.0, H] if house.upstairs else [0.0]:
		var base: Vector3 = face + up * level
		trim.box(base + up * (H - 0.09), right.abs() * span + up * 0.12 + normal.abs() * 0.11, dye)
		var back: Vector3 = inside + up * level
		trim.box(back + up * 0.099, right.abs() * span + up * 0.18 + normal.abs() * 0.035, OAK)
		trim.box(back + up * 2.82, right.abs() * span + up * 0.08 + normal.abs() * 0.055, dye)
		var count := maxi(1, roundi(span / 3.1))
		for i in count:
			var shift := span * ((i + 0.5) / count - 0.5)
			var at := base + right * shift
			if span < 2.1:
				continue
			var w := minf(0.76, span / count * 0.29)
			var near := at + normal * 0.4
			if layout.walkable(floori(near.x), floori(near.z)) and not layout.building_at(near):
				trim.panel(at + up * 1.66, right * w, up * 0.72, Batch.SLATS, dye.lightened(0.36))
				trim.box(at + up * 0.91, axis.abs() * (2 * w + 0.18) + normal.abs() * 0.19 + up * 0.10, LIMESTONE)
				if level > 0:
					galleries.window(at + up * 1.66, Basis(right, up, normal), 2 * w, dye)
			if span < 3.2 or i != count / 2:
				continue
			var art := back + up * 1.92 + right * shift
			if _hung_clear(art, normal, right):
				trim.box(art, right.abs() * 1.22 + up * 0.89 + normal.abs() * 0.064, OAK)
				var picture := 26 + (i + house.style + int(level / H) + int(axis.z != 0)) % 4
				trim.signboard(art - normal * 0.037, -right * 0.56, up * 0.4, picture)


func _hung_clear(p: Vector3, normal: Vector3, right: Vector3) -> bool:
	var extent := normal.abs() * 0.19 + right.abs() * 1.28 + Vector3.UP * 0.95
	var frame := AABB(p - extent * 0.5, extent)
	for item in house.furniture:
		var occupied := item.box
		if item.item in ["kitchen", "basin"] or (house.kind == "clinic" and item.item == "bed"):
			occupied.size.y = 2.43
			occupied = occupied.grow(0.12)
		if occupied.intersects(frame):
			return false
	if house.upstairs:
		var local := house.local(p)
		if local.y < 4.0 or (local.x < 1.0 and absf(local.y - 6.6) < 1.5):
			return false
	return true


func _portal(cut: MarketBuilding.Opening) -> void:
	var normal := cut.normal
	var right := Vector3.UP.cross(normal)
	var up := Vector3.UP
	var mid := cut.center
	var half := cut.width * 0.5
	var h := 2.62 if house.upstairs else 2.44
	for s in [-1, 1]:
		var jamb: Vector3 = mid + right * ((half + 0.081) * s)
		trim.box(jamb + up * (h * 0.5) - normal * 0.12, right.abs() * 0.15 + up * h + normal.abs() * 0.36, dye)
		trim.box(jamb + up * 0.22, right.abs() * 0.17 + up * 0.44 + normal.abs() * 0.19, LIMESTONE)
	var lift := 3.29 if house.upstairs else 2.81
	var sh := 0.46 if house.upstairs else 0.28
	var sw := 1.71 if house.upstairs else 1.12
	trim.box(mid + up * lift + normal * 0.06, right.abs() * (2 * sw + 0.12) + up * (2 * sh + 0.085) + normal.abs() * 0.14, OAK)
	trim.signboard(mid + up * lift + normal * 0.134, right * sw, up * sh, sign_id)
	trim.signboard(mid + up * (h + 0.275) - normal * (T + 0.025), -right * 0.54, up * 0.19, 25)
	# Consistent striped shade and dyed jambs identify a usable entrance.
	_canopy(mid + up * (lift + sh + 0.14), normal, 9 if house.upstairs else 7)


# Make one canopy per door. Only the two outside stripes need end caps.
# The edge at the back is set in the wall.
func _canopy(base: Vector3, normal: Vector3, pieces: int) -> void:
	var band := Vector3.UP.cross(normal) * 0.25
	var up := Vector3.UP
	for i in pieces:
		var color := dye if i % 2 == 0 else PLASTER
		var p := base + band * (2 * i + 1 - pieces)
		trim.face(p + normal * 0.55 + up * 0.026, band, -normal * 0.55, color)
		trim.face(p + normal * 0.53 - up * 0.026, band, normal * 0.53, color)
		trim.face(p + normal * 1.10 - up * 0.0565, band, up * 0.0825, color)
		trim.face(p + normal * 1.06 - up * 0.0825, -band, up * 0.0565, color)
		trim.face(p + normal * 1.08 - up * 0.139, band, normal * 0.02, color)
	for side in [-1, 1]:
		var edge: Vector3 = base + band * side * pieces
		trim.face(edge + normal * 0.53, -normal * side * 0.53, up * 0.026, dye)
		trim.face(edge + normal * 1.08 - up * 0.0565, -normal * side * 0.02, up * 0.0825, dye)


func _window(cut: MarketBuilding.Opening) -> void:
	var n := cut.normal
	var r := Vector3.UP.cross(n)
	var up := Vector3.UP
	var c := cut.center
	var bottom := 1.10 if house.upstairs else 1.15
	var top := 2.59 if house.upstairs else 2.39
	for s in [-1, 1]:
		var mid: Vector3 = c + r * (cut.width * 0.5 + 0.055) * s
		trim.box(mid + up * ((top + bottom) * 0.5) - n * 0.11, r.abs() * 0.11 + n.abs() * 0.34 + up * (top - bottom), OAK)
		trim.panel(mid + up * 1.8 + r * (0.33 * s) + n * 0.038, r * 0.27, up * 0.62, Batch.SLATS, dye.lightened(0.23))
	for level in [bottom - 0.067, top + 0.067]:
		trim.box(c + up * level - n * 0.112, r.abs() * (cut.width + 0.27) + up * 0.134 + n.abs() * 0.44, dye)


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


func _room(level: float, detail: Batch) -> void:
	var up := Vector3.UP
	var normal := house.across
	var right := up.cross(normal)
	var padding := 4.0 if house.upstairs else T
	var depth := house.depth - padding - T
	var z := padding + depth * 0.5
	var spans := maxi(1, roundi(house.width / 3.25))
	var step := (house.width - 2 * T) / spans
	var rows := maxi(1, roundi(depth / 3))
	for i in spans:
		var x := T + step * (i + 0.5)
		var beam := house.at(x, z, level + H - 0.30)
		trim.box(beam, normal.abs() * depth + up * 0.18 + right.abs() * 0.14, OAK)
		for j in rows:
			var floor_center := house.at(x, padding + depth * (j + 0.5) / rows, level + 0.008)
			var tile := Batch.TIMBER if house.kind in MarketBuilding.HOMES or level > 0 else Batch.QUARRY
			trim.panel(floor_center, right * step * 0.5, -normal * depth * 0.5 / rows, tile, PLASTER.lightened(0.12))
		if i % 2 == 0 or spans == 2:
			var bulb := beam - up * 0.14
			trim.box(bulb, right.abs() * 0.29 + up * 0.10 + normal.abs() * 0.82, IRON)
			trim.box(bulb - up * 0.075, right.abs() * 0.24 + up * 0.054 + normal.abs() * 0.77, Color("fff7cb"))
	if house.upstairs:
		var wall := house.at(7.5, 4.02, level)
		var flat := level > 0.0 and house.kind in ["spice", "tea", "grocer"]
		if not flat:
			trim.signboard(wall + up * 2.44, right * 0.83, up * 0.29, 23 if level > 0 else sign_id)
		if level > 0.0 and not flat:
			trim.signboard(house.at(2.41, T + 0.01, level + 1.84), right * 0.74, up * 0.32, sign_id)
		_rug(house.room(level > 0), right, normal, 1.39, 1.28)
		_display(detail, level)
	elif house.kind in MarketBuilding.HOMES:
		_rug(house.room(false), right, normal, 1.31, 1.29)
	else:
		_rug(house.room(false), right, normal, 1.51, 0.86)


func _rug(origin: Vector3, right: Vector3, normal: Vector3, w: float, d: float) -> void:
	var c := origin + Vector3.UP * 0.016
	trim.panel(c, right * w, -normal * d, Batch.CANVAS, dye.lightened(0.18))
	for s in [-1, 1]:
		for inset in [0.08, 0.15]:
			trim.face(c + Vector3.UP * 0.003 + normal * (d - inset) * s,
				right * (w - inset), -normal * 0.016, LIMESTONE)
			trim.face(c + Vector3.UP * 0.003 + right * (w - inset) * s,
				right * 0.016, -normal * (d - inset), LIMESTONE)


# Shallow displays fit behind the capsule clearance on the back wall.
# Keep the goods in the distance-capped fittings batch, off the sightlines.
func _display(detail: Batch, y: float) -> void:
	if y > 0:
		return
	var up := Vector3.UP
	var n := house.along
	var r := up.cross(n)
	var wall := house.at(T + 0.025, 6.63, y)
	var ledge := r.abs() * 1.57 + n.abs() * 0.23 + up * 0.044
	if house.kind == "repair":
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
			if house.kind in ["spice", "salt"]:
				# Spices and salt are sold in shallow clay bowls.
				var spice: Color = [Color("ac4634"), Color("ecad38"), Color("907c41")][(i + row) % 3]
				detail.column(p + up * 0.054, 0.108, 0.068, 0.113, OAK, 8)
				detail.column(p + up * 0.174, 0.132, 0.112, 0.012, spice if house.kind == "spice" else PLASTER, 8)
			elif house.kind in ["grocer", "clinic", "post", "office"]:
				# The grocer keeps labelled tins in two alternating colours.
				var tin := dye if (i + row) % 2 == 0 else Color("c28b3a")
				detail.column(p + up * 0.14, 0.28, 0.096, 0.096, tin, 8)
				detail.face(p + up * 0.157 + n * 0.098, r * 0.052, up * 0.032, PLASTER)
			else:
				# Tea and coffee pots with a contrasting rim and lid.
				var glaze := dye if i % 2 else LIMESTONE
				detail.column(p + up * 0.122, 0.244, 0.083, 0.11, glaze, 8)
				detail.column(p + up * 0.273, 0.058, 0.115, 0.038, IRON, 8)
