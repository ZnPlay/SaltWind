class_name MarketBuilding
extends RefCounted

# Local X follows the long wall (and stairs, where present). Corners can
# mirror the entire plan, including furniture, doorways and firing windows.
const RISE := 3.2
const WIDTH := 15
const DEPTH := 10
const STAIR_TOP := 4
const STAIR_FOOT := 11
const STAIR_EDGE := 3.7
const WALL := 0.24
const RISER_WALL := 0.15
const LANDING_WALL := 0.16
const TWO_STOREY := ["spice", "tea", "repair", "salt", "grocer", "coffee", "clinic", "post", "office"]
const HOMES := ["home", "villa", "cottage"]
# Metres from the captive in the building's own axes. Each formation fits
# the furniture on both floors, leaving the entrance and stairs clear.
const GUARDS := {
	"shop": [Vector2(1.25, 0.25), Vector2(0, -1.5), Vector2(1.25, -1.25), Vector2(-1.25, 0), Vector2(2.5, -0.5)],
	"foyer": [Vector2(0, 2.25), Vector2(1.25, 1), Vector2(-1, 1), Vector2(1.25, -0.25), Vector2(-1.25, -0.25)],
	"home": [Vector2(1.25, -0.5), Vector2(-1.5, -0.5), Vector2(-1.5, 0.5), Vector2(1.5, 0.5), Vector2(2.75, 0)],
	"villa": [Vector2(1.25, 0), Vector2(-1.5, 0.25), Vector2(1, 1.75), Vector2(-0.25, 2.5), Vector2(-1.5, 1.5)],
	"cottage": [Vector2(1.25, 0), Vector2(0, 1.5), Vector2(1.5, 1.5), Vector2(2.75, -1.25), Vector2(2.75, 0.75)],
}


class Opening:
	var wall: String
	var start: int
	var width: int
	var center: Vector3
	var normal: Vector3

	func street() -> Vector3:
		return center + normal * 1.5

	func inside() -> Vector3:
		return center - normal * 1.5

	# True at the opening and at the adjacent navigation cell on the street.
	func admits(point: Vector3, margin: float) -> bool:
		var delta := point - center
		return absf(normal.dot(delta)) <= 1.01 and absf(normal.cross(Vector3.UP).dot(delta)) <= width * 0.5 - margin


class Fixture:
	var item: String
	var box: AABB
	var face: Vector3


var title: String
var kind: String
var bounds: Rect2i
var origin: Vector3
var along: Vector3
var across: Vector3
var width: int
var depth: int
var style: int
var upstairs: bool
var doors: Array[Opening] = []
var windows: Array[Opening] = []
var furniture: Array[Fixture] = []
var _rooms: Array[Dictionary] = []
var _anchor := Vector2(2.35, 6.66)


func _init(label: String, plan: Dictionary, index: int) -> void:
	title = label
	style = index
	kind = plan.kind
	upstairs = kind in TWO_STOREY
	var corners: Array = plan.corners
	var start := Vector2i(corners[0], corners[1])
	var span := Vector2i(corners[2], corners[3]) - start
	bounds = Rect2i(start, span).abs()
	origin = Vector3(start.x, 0, start.y)
	along = Vector3(signi(span.x), 0, 0)
	across = Vector3(0, 0, signi(span.y))
	width = bounds.size.x
	depth = bounds.size.y
	if plan.get("rotate", false):
		width = bounds.size.y
		depth = bounds.size.x
		var swap := along
		along = across
		across = swap
	if upstairs:
		doors.append(_opening("E", 5 if plan.get("rotate", false) else 1, 4))
		doors.append(_opening("S", 10, 4))
		for door in doors:
			var window := _opening(door.wall, door.start, door.width)
			window.center.y = RISE
			windows.append(window)
		_storeys()
	else:
		for cut: Array in plan.doors:
			doors.append(_opening(cut[0], cut[1], 3))
		for cut: Array in plan.windows:
			windows.append(_opening(cut[0], cut[1], 2))
		if kind in HOMES:
			_home()
		else:
			_storefront()


func outward(wall: String) -> Vector3:
	match wall:
		"N": return -across
		"S": return across
		"E": return along
		_: return -along


func _opening(wall: String, start: int, span: int) -> Opening:
	var entry := Opening.new()
	entry.wall = wall
	entry.start = start
	entry.width = span
	entry.normal = outward(wall)
	var mid := start + span * 0.5
	entry.center = at(mid, depth if wall == "S" else 0) if wall in ["N", "S"] else at(width if wall == "E" else 0, mid)
	return entry


func at(x: float, z: float, height := 0.0) -> Vector3:
	return origin + along * x + across * z + Vector3.UP * height


func local(point: Vector3) -> Vector2:
	var offset := point - origin
	return Vector2(offset.dot(along), offset.dot(across))


func room(upper: bool) -> Vector3:
	return at(_anchor.x, _anchor.y, RISE if upper and upstairs else 0.0)


func _use_foyer(upper: bool) -> bool:
	# The two street-level east-lane doors look directly down the CT spawn.
	# Start around the corner without moving patrol or deathmatch waypoints.
	return not upper and kind in ["coffee", "repair"]


func hostage_start(upper: bool) -> Vector3:
	return at(12.5, 1.5) if _use_foyer(upper) else room(upper)


func guard_direction(captive: Vector3) -> Vector3:
	return across if kind == "villa" or _use_foyer(captive.y > 0) else along


func guard_start(captive: Vector3, slot: int) -> Vector3:
	var formation := "shop" if upstairs else kind
	if _use_foyer(captive.y > 0):
		formation = "foyer"
	var offset: Vector2 = GUARDS[formation][slot]
	return captive + along * offset.x + across * offset.y


func floor_height(point: Vector3) -> float:
	if not upstairs:
		return 0.0
	var p := local(point)
	if p.y <= STAIR_EDGE and p.x >= STAIR_TOP and p.x <= STAIR_FOOT:
		return RISE * (STAIR_FOOT - p.x) / (STAIR_FOOT - STAIR_TOP)
	return RISE if point.y > RISE * 0.5 else 0.0


func area_name(point: Vector3) -> String:
	var p := local(point)
	if upstairs and p.x >= STAIR_TOP and p.x < STAIR_FOOT and p.y <= STAIR_EDGE:
		return "樓梯"
	var second := upstairs and point.y >= RISE * 0.5
	for zone in _rooms:
		if zone.upper == second and zone.rect.has_point(p):
			return zone.name
	return "走廊"


func _area(label: String, x: float, z: float, w: float, d: float, upper := false) -> void:
	_rooms.append({"name": label, "rect": Rect2(x, z, w, d), "upper": upper})


# These exact boxes drive movement, projectile cover, the radar and art.
func _piece(item: String, x: float, z: float, w: float, d: float, height: float,
		facing := "S", upper := false) -> void:
	var y := RISE if upper else 0.0
	var corner := at(x, z, y)
	var end := at(x + w, z + d, y + height)
	var fixture := Fixture.new()
	fixture.item = item
	fixture.face = outward(facing)
	fixture.box = AABB(corner.min(end), (end - corner).abs())
	furniture.append(fixture)


func _partition(x: float, z: float, w: float, d: float, upper := false) -> void:
	_piece("wall", x, z, w, d, RISE - 0.2, "S", upper)


func _storeys() -> void:
	# Service rooms are behind the sales floor. A wide break in the wall
	# keeps the rear exit and the stair accessible even during a handoff.
	var cafe := kind in ["tea", "coffee"]
	var civic := kind in ["clinic", "post", "office"]
	var garage := kind == "repair"
	var counter := "掛號處" if kind == "clinic" else ("服務台" if civic or garage else "結帳區")
	var hall := "候診室" if kind == "clinic" else ("大廳" if civic else "販賣區")
	if cafe:
		hall = "用餐區"
	elif garage:
		hall = "維修區"
	_area("庫房", 0, 0, 4, 4)
	_area("診療室" if kind == "clinic" else "休息室", 0, 4, 5, 6)
	_area(counter, 5, 4, 5, 3)
	_area(hall, 5, 7, 10, 3)
	_area("門廳", 10, 0, 5, 7)
	# Offset the partitions in public buildings. A patient bay has a return
	# wall for privacy, while cafes have an open view past the service bar.
	_partition(4.86, 4, 0.18, 0.94 if cafe else 1.40)
	_partition(4.86, 8.35, 0.18, 1.41)
	if kind == "clinic":
		_partition(3.71, 8.35, 1.15, 0.18)
	elif cafe:
		_piece("shelf", 5.08, 4.15, 1.54, 0.76, 1.82)
	elif garage:
		_piece("crate", 0.38, 1.17, 1.54, 1.37, 1.19)
	_piece("locker", 0.29, 0.31, 3.3, 0.74, 2.16)
	_piece("bed" if kind == "clinic" else "sofa", 0.4, 8.66, 2.8, 1.04, 0.94, "N")
	var unit := "basin" if kind == "clinic" else ("bench" if garage else "kitchen")
	_piece(unit, 0.34, 3.04, 0.78, 2.42, 1.03, "E")
	_piece("desk" if civic else "till", 6.87, 4.68, 2.68, 0.8, 1.04)
	if cafe:
		_piece("dining", 6.66, 8.48, 2.3, 1.11, 0.85, "N")
	elif civic:
		_piece("sofa", 6.45, 8.8, 2.58, 0.91, 0.88, "N")
	elif garage:
		_piece("bench", 6.49, 8.74, 2.74, 0.9, 1.06, "N")
	else:
		_piece("shelf", 6.08, 8.91, 3.30, 0.76, 2.03, "N")
	# Private upper rooms alternate with stock rooms and offices. Leave
	# both observation bays clear so crouching at the sill remains viable.
	var flat := kind in ["spice", "grocer", "tea"]
	var infirmary := kind == "clinic"
	_area("臥室" if flat else ("病房" if infirmary else "辦公室"), 0, 4, 5.6, 6, true)
	_area("廚房" if flat else "檔案室", 5.6, 4, 4.4, 2.2, true)
	_area("客廳" if flat else "員工休息室", 5.6, 6.2, 9.4, 3.8, true)
	if flat:
		_area("餐廳", 0, 0, 4, 4, true)
		_piece("dining", 0.52, 0.32, 2.18, 1.14, 0.81, "S", true)
	elif civic:
		_area("文書處", 0, 0, 4, 4, true)
		_piece("desk", 0.58, 0.32, 2.26, 0.87, 0.93, "S", true)
	_area("儲藏室", 11, 0, 4, 4, true)
	_partition(5.50, 4, 0.18, 1.50, true)
	_partition(5.50, 8.37, 0.18, 1.39, true)
	_piece("bed" if flat or infirmary else "desk", 0.56, 8.33, 2.36, 1.33, 0.76, "N", true)
	_piece("locker", 0.32, 2.15, 0.68, 2.31, 2.15, "E", true)
	_piece("kitchen" if flat else "shelf", 6.31, 4.07, 3.04, 0.87, 1.04 if flat else 1.84, "S", true)
	_piece("dining" if kind in ["coffee", "repair"] else "sofa", 6.45, 8.7, 2.76, 1.01, 0.92, "N", true)
	if doors[0].start == 5:
		_piece("basin", 11.38, 0.32, 2.72, 0.7, 0.84, "S", true)
		_partition(11.2, 3.55, 1.32, 0.18, true)
	else:
		_piece("locker", 11.37, 0.31, 2.78, 0.52, 1.90, "S", true)


func _home() -> void:
	_anchor = Vector2(2.5, 3.5)
	if kind == "home":
		# A narrow row house. The private room opens into the lounge.
		_area("臥室", 0, 0, 4.7, depth)
		_area("客廳", 4.7, 0, 4.5, depth)
		_area("餐廳", 9.2, 0, 4.6, depth)
		_area("廚房", 13.8, 0, width - 13.8, depth)
		_partition(4.55, WALL, 0.18, 1.72)
		_partition(4.55, 4.93, 0.18, depth - 5.17)
		_piece("bed", 0.56, 0.36, 2.47, 1.35, 0.72)
		_piece("locker", 0.5, depth - 0.95, 2.85, 0.65, 2.12, "N")
		_piece("sofa", 5.49, depth - 1.35 if depth == 6 else 0.32, 2.97, 0.99, 0.92, "N" if depth == 6 else "S")
		_piece("dining", 9.23, 0.53 if depth == 6 else 5.46, 2.04, 1.24, 0.82)
		_piece("kitchen", width - 3.50, 0.32, 3.14, 0.81, 1.03)
		_piece("basin", width - 2.51, depth - 1.15, 2.19, 0.83, 0.90, "N")
		_partition(12.82 if depth == 6 else 14.08, 0.24, 0.18, 1.96)
		if depth > 6:
			_piece("shelf", 8.86, 0.32, 0.79, 2.98, 1.65, "E")
		return
	if kind == "villa":
		# Rear twin bedroom, bathroom and galley, front lounge and dining.
		_anchor = Vector2(3.5, 3.5)
		_area("臥室", 0, 0, 5.9, 5.8)
		_area("浴室", 5.9, 0, 2.6, 4.0)
		_area("廚房", 8.5, 0, 2.5, 6.2)
		_area("客廳", 0, 5.8, 5.5, 5.2)
		_area("餐廳", 5.5, 5.8, 5.5, 5.2)
		_partition(0.24, 5.84, 2.25, 0.18)
		_partition(5.51, 5.84, 0.83, 0.18)
		_partition(5.65, 0.24, 0.18, 5.60)
		_partition(8.48, 0.24, 0.18, 2.70)
		_piece("bed", 0.45, 0.46, 2.21, 1.36, 0.74)
		_piece("locker", 4.94, 0.32, 0.68, 1.87, 2.19, "W")
		_piece("basin", 6.01, 0.31, 2.33, 0.75, 0.89)
		_piece("kitchen", 9.83, 3.03, 0.84, 3.3, 1.01, "W")
		_piece("sofa", 0.55, 9.61, 3.43, 1.02, 0.91, "N")
		_piece("dining", 5.27, 7.18, 2.07, 1.25, 0.81)
		return
	# Corner cottages with a bedroom closed off from the two street doors.
	_area("臥室", 0, 0, 4.2, 5.3)
	_area("客廳", 0, 5.3, 5.4, 2.7)
	_area("廚房", 4.2, 0, 5.8, 2.2)
	_area("餐廳", 4.2, 2.2, 5.8, 3.1)
	_partition(4.07, 0.24, 0.18, 1.91)
	_partition(0.24, 5.48, 4.01, 0.18)
	_piece("bed", 0.44, 0.43, 2.27, 1.5, 0.74)
	_piece("locker", 0.3, 2.94, 0.66, 2.12, 2.1, "E")
	_piece("kitchen", 5.2, 0.31, 4.23, 0.81, 1.01)
	_piece("dining", 6.63, 1.82, 2.04, 1.12, 0.81)
	_piece("sofa", 0.37, 6.62, 2.52, 0.98, 0.93, "N")


func _storefront() -> void:
	# Smaller businesses have a public counter and separate stock/work bay.
	_area("工作區", 0, 0, 1.84, depth)
	_area("結帳區", width - 2.28, 0, 2.28, depth)
	_area("接待區" if kind in ["dispatch", "press", "barber", "freight"] else "販賣區", 1.84, 0, width - 4.12, depth)
	_anchor = Vector2(floorf(width * 0.5) + 0.5, floorf(depth * 0.5) + 0.5)
	var counter := "desk" if kind in ["dispatch", "press", "freight"] else "till"
	if kind in ["press", "barber"]:
		_anchor = Vector2(3.5, 4.5)
		_piece("desk" if kind == "press" else "till", 5.67, 1.02, 0.94, 2.30, 1.08, "W")
		_partition(0.24, 3.14, 1.84, 0.18)
		_piece("shelf" if kind == "press" else "basin", 0.33, 0.48, 0.79, 2.32, 1.89 if kind == "press" else 0.95, "E")
		_piece("sofa", 0.31, 4.55, 0.91, 2.49, 0.98, "E")
		_piece("bench" if kind == "press" else "barber", 1.34, 6.23, 1.17, 1.19, 1.01, "N")
	elif kind == "dispensary":
		_piece("shelf", 0.34, 0.36, 3.7, 0.63, 2.2)
		_piece("till", 3.35, 2.16, 2.95, 0.78, 1.06)
		_partition(2.22, 1.0, 0.18, 1.40)
		_piece("locker", 5.96, 5.87, 0.65, 1.72, 1.99, "W")
		_anchor = Vector2(3.5, 4.5)
	elif kind == "books":
		_piece("shelf", 0.36, 0.49, 0.67, 4.23, 2.2, "E")
		_piece("till", 6.65, 1.86, 0.92, 2.12, 1.05, "W")
		_piece("shelf", 5.16, 0.31, 2.42, 0.68, 1.94)
		_anchor = Vector2(3.5, 2.5)
	elif width == 8:
		_piece("oven" if kind == "bakery" else "shelf", 0.36, 0.32, 0.74, 1.33, 1.83, "E")
		_piece(counter, 6.65, 1.86, 0.92, 2.12, 1.05, "W")
		_piece("shelf", 4.96, 4.92 if kind != "bakery" else 0.32, 2.56, 0.71, 1.81,
			"N" if kind != "bakery" else "S")
		_partition(0.24, 4.21 if kind != "bakery" else 1.79, 1.43, 0.18)
		_anchor = Vector2(3.5, 2.5)
	else:
		_piece("washer" if kind == "laundry" else "shelf", 0.31, 0.55, 0.89, depth - 1.1, 1.18 if kind == "laundry" else 1.88, "E")
		_piece(counter, width - 1.26, 1.04, 0.88, depth - 2.08, 1.06, "W")
		if kind == "freight":
			_piece("crate", 1.29, 2.57, 1.72, 1.08, 1.46)
		else:
			_partition(1.21, 2.45, 1.01, 0.18)
		_anchor = Vector2(5.5, 2.5)


func obstructed(point: Vector3, radius: float) -> bool:
	var p := local(point)
	var inset := WALL + radius
	if p.x < inset or p.y < inset or p.x > width - inset or p.y > depth - inset:
		var clear := false
		if point.y < RISE - 0.6:
			for entry in doors:
				if entry.admits(point, radius):
					clear = true
					break
		if not clear:
			return true
	if upstairs and _stairs_block(point, p, radius):
		return true
	for fixture in furniture:
		var piece := fixture.box
		if point.y < piece.end.y - 0.01 and point.y + Tuning.STAND > piece.position.y:
			var xz := Vector2(point.x, point.z)
			var corner := xz.clamp(Vector2(piece.position.x, piece.position.z), Vector2(piece.end.x, piece.end.z))
			if xz.distance_squared_to(corner) < radius * radius - 0.0001:
				return true
	return false


func _stairs_block(point: Vector3, p: Vector2, radius: float) -> bool:
	if Rect2(STAIR_TOP, STAIR_EDGE, STAIR_FOOT - STAIR_TOP, 4 - STAIR_EDGE).grow(radius).has_point(p):
		return true
	if p.y < STAIR_EDGE:
		# The flight is a closed wedge. The low ceiling at the bottom and
		# the upstairs parapet are on opposite sides of the same edge.
		if p.x < STAIR_TOP:
			if p.x > STAIR_TOP - RISER_WALL - radius and point.y < RISE - 0.2:
				return true
		elif p.x <= STAIR_FOOT and point.y < floor_height(point) - 0.01:
			return true
		if absf(p.x - STAIR_FOOT - LANDING_WALL * 0.5) < radius + LANDING_WALL * 0.5 \
				and point.y + Tuning.STAND > RISE - 0.2 and point.y < RISE + 1.09:
			return true
	return false


# Keep each edge of the one-metre nav grid back from the physical frame.
func navigable(p: Vector2, upper: bool) -> bool:
	if upper and not upstairs:
		return false
	var feet := at(p.x, p.y, RISE if upper else 0.0)
	if not Rect2(1, 1, width - 2, depth - 2).has_point(p):
		if upper:
			return false
		for door in doors:
			if door.admits(feet, 0.95):
				return true
		return false
	if upstairs:
		if p.y < 3 and p.x >= STAIR_TOP and p.x < STAIR_FOOT:
			return upper
		if p.y < 5 and p.x > 3 and p.x < 12:
			if p.y >= 3 or (p.x < STAIR_TOP and not upper) or (p.x > STAIR_FOOT and upper):
				return false
	for fixture in furniture:
		var piece := fixture.box
		if is_equal_approx(piece.position.y, feet.y) and piece.grow(0.94).has_point(feet):
			return false
	return true
