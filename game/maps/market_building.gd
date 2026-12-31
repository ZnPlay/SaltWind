class_name MarketBuilding
extends RefCounted

# Each corner pair runs from the back of the shop to the corner between
# its two public entrances. Local X runs along the flight of stairs.
const RISE := 3.2
const WIDTH := 15
const DEPTH := 10
const STAIR_TOP := 4
const STAIR_FOOT := 11
const STAIR_EDGE := 3.7
const WALL := 0.24
const RISER_WALL := 0.15
const LANDING_WALL := 0.16

var entry_z := 1
var title: String
var bounds: Rect2i
var origin: Vector3
var along: Vector3
var across: Vector3
var style: int
var furniture: Array[AABB] = []


func _init(label: String, corners: Array, index: int) -> void:
	title = label
	style = index
	var start := Vector2i(corners[0], corners[1])
	var span := Vector2i(corners[2], corners[3]) - start
	bounds = Rect2i(start, span).abs()
	origin = Vector3(start.x, 0, start.y)
	along = Vector3(signi(span.x), 0, 0)
	across = Vector3(0, 0, signi(span.y))
	if absi(span.y) == WIDTH:
		var swap := along
		entry_z = 5
		along = across
		across = swap
	# Display counters, partitions, and storage. The footprints are shared
	# by the art, physics and indoor navigation.
	match index % 3:
		0:
			_piece(6, 8, 1, 2, RISE - 0.2, 0)
			_piece(9, 4, 2, 1, 1.1, 0)
			_piece(7, 6, 1, 2, 2.22, RISE)
		1:
			_piece(7, 6, 2, 1, 1.15, 0)
			_piece(5, 4, 1, 3, RISE - 0.2, RISE)
			_piece(10, 8, 2, 1, 1.24, RISE)
		2:
			_piece(7, 4, 1, 2, RISE - 0.2, 0)
			_piece(4, 9, 1, 1, 1.35, 0)
			_piece(8, 7, 1, 3, RISE - 0.2, RISE)


func _piece(x: int, z: int, w: int, d: int, height: float, level: float) -> void:
	var corner := at(x, z, level)
	var end := at(x + w, z + d, level + height)
	furniture.append(AABB(corner.min(end), (end - corner).abs()))


func at(x: float, z: float, height := 0.0) -> Vector3:
	return origin + along * x + across * z + Vector3.UP * height


func local(point: Vector3) -> Vector2:
	var offset := point - origin
	return Vector2(offset.dot(along), offset.dot(across))


func entrance(side: bool) -> Vector3:
	return at(12, DEPTH + 1.5) if side else at(WIDTH + 1.5, entry_z + 2)


func room(upper: bool) -> Vector3:
	return at(2.35, 7.0, RISE if upper else 0.0)


func floor_height(point: Vector3) -> float:
	var p := local(point)
	if p.y <= STAIR_EDGE and p.x >= STAIR_TOP and p.x <= STAIR_FOOT:
		return RISE * (STAIR_FOOT - p.x) / (STAIR_FOOT - STAIR_TOP)
	return RISE if point.y > RISE * 0.5 else 0.0


func obstructed(point: Vector3, radius: float) -> bool:
	var p := local(point)
	var inset := WALL + radius
	if p.x < inset or p.y < inset:
		return true
	if p.x > WIDTH - inset and (point.y >= RISE or p.y < entry_z + radius or p.y > entry_z + 4 - radius):
		return true
	if p.y > DEPTH - inset and (point.y >= RISE or p.x < 10 + radius or p.x > 14 - radius):
		return true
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
	for piece in furniture:
		if point.y < piece.end.y - 0.01 and point.y + Tuning.STAND > piece.position.y:
			var xz := Vector2(point.x, point.z)
			var corner := xz.clamp(Vector2(piece.position.x, piece.position.z), Vector2(piece.end.x, piece.end.z))
			if xz.distance_squared_to(corner) < radius * radius - 0.0001:
				return true
	return false


# Use the same metre grid on both floors. Only the two landing edges
# meet the slope. Keep a capsule's clearance from the solid stair sides.
func navigable(p: Vector2, upper: bool) -> bool:
	if not upper and (Rect2(13, entry_z + 1, 3, 2).has_point(p) or Rect2(11, 8, 2, 3).has_point(p)):
		return true
	if not Rect2(1, 1, WIDTH - 2, DEPTH - 2).has_point(p):
		return false
	if p.y < 3 and p.x >= STAIR_TOP and p.x < STAIR_FOOT:
		return upper
	if p.y < 5 and p.x > 3 and p.x < 12:
		if p.y >= 3 or (p.x < STAIR_TOP and not upper) or (p.x > STAIR_FOOT and upper):
			return false
	var feet := at(p.x, p.y, RISE if upper else 0.0)
	for piece in furniture:
		if piece.position.y == feet.y and piece.grow(0.6).has_point(feet):
			return false
	return true
