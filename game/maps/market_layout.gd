class_name MarketLayout
extends RefCounted

const PATH := "res://data/maps/whitewell.json"
# Keep the original courtyard and all old routes in world space. Grid
# row zero is now 20 metres north of the original map boundary.
const NORTH := -20
const ORIGIN := Vector2i(0, NORTH)
const LABELS := {
	"T": "西側起點", "W": "西廊", "M": "白井中庭", "E": "東廊", "CT": "東側起點",
	"NW": "香料街", "A": "藍釉水塔", "NE": "北拱廊", "SW": "鹽車巷",
	"B": "陶窯廣場", "SE": "曬鹽場",
	"L": "織坊露臺", "D": "染坊貨場", "N": "北秤房", "S": "南窯廊",
	"A2": "藍帆棚市", "A3": "風車磨坊", "B2": "鹽倉拱院", "B3": "赤銅水槽",
	"NX": "北望臺", "SX": "南望臺",
}
# New features are measured from their north-west corner. The two slopes
# of each terrace share one rise and run. A low wall can sit on its flat top.
class Feature:
	var rect: Rect2i
	var height: float
	var run: int
	var base := 0.0
	var terrace_planes: Array[Plane] = []
	# Both the mesh baker and the runtime impact selector use this finish.
	var masonry := false
	var fabric := false
	var salt := false

	func _init(raw: Array) -> void:
		rect = Rect2i(raw[0], raw[1], raw[2], raw[3])
		height = raw[4]
		run = int(raw[5]) if raw.size() == 6 else 0
		if run > 0:
			# Same convex profile as build_map._terrace. Cache the planes so
			# the HUD and the simulation can test the same line off the physics tick.
			terrace_planes = [
				Plane(Vector3.DOWN, 0.0), Plane(Vector3.UP, height),
				Plane(Vector3.FORWARD, -rect.position.y), Plane(Vector3.BACK, rect.end.y),
				Plane(Vector3(-height, run, 0).normalized(), Vector3(rect.position.x, 0, 0)),
				Plane(Vector3(height, run, 0).normalized(), Vector3(rect.end.x, 0, 0)),
			]

	func center() -> Vector3:
		var mid := Vector2(rect.position) + Vector2(rect.size) * 0.5
		return Vector3(mid.x, base + height, mid.y)

	func deck() -> Rect2i:
		return rect.grow_individual(-run, 0, -run, 0)


var source: Dictionary
var size: Vector2i
var rooms: Dictionary
var ground := PackedByteArray()
var safe := PackedByteArray()
var upper := PackedByteArray()
var buildings: Array[MarketBuilding] = []
var shelters: Array[MarketBuilding] = []
var closed: Dictionary[String, Rect2i] = {}
var landmarks: Dictionary[String, Vector3] = {}
var _lots := PackedByteArray()
var solids: Array[Rect2i] = []
var terraces: Array[Feature] = []
var cover: Array[Feature] = []
var starts: Array[PackedVector3Array] = []
var candidates := PackedVector3Array()
var active_sites: Array[String] = ["A", "B"]
var goals := PackedVector3Array()
var error := ""


func read() -> bool:
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(PATH)) != OK or not json.data is Dictionary:
		return _fail("Invalid JSON " + PATH)
	return parse(json.data)


func parse(document: Dictionary) -> bool:
	error = ""
	source = document
	solids.clear()
	buildings.clear()
	shelters.clear()
	closed.clear()
	landmarks.clear()
	terraces.clear()
	cover.clear()
	starts.clear()
	candidates.clear()
	goals.clear()
	active_sites = ["A", "B"]
	if not document.has_all(["id", "rooms", "paths", "size_xz", "corridor_width", "solid",
			"zones", "zone_radius", "team_spawn_offsets", "tdm_anchors", "terraces", "cover"]):
		return _fail("Incomplete map")
	if not source.id is String or source.id != "whitewell_v6" or not source.rooms is Dictionary:
		return _fail("Unknown map ID or missing rooms")
	if not _coordinates(source.size_xz, 2):
		return _fail("Invalid size")
	size = Vector2i(source.size_xz[0], source.size_xz[1])
	if size != Vector2i(112, 120):
		return _fail("Invalid size")
	if not _whole(source.corridor_width) or int(source.corridor_width) % 2 != 0 or source.corridor_width <= 0:
		return _fail("Invalid corridor width")
	for key: String in ["paths", "solid", "zones", "team_spawn_offsets", "tdm_anchors", "terraces", "cover"]:
		if not source[key] is Array:
			return _fail("Invalid list " + key)
	rooms = source.rooms
	if (not rooms.has_all(LABELS.keys()) or rooms.size() != LABELS.size()
			or source.paths.size() != 38 or source.solid.size() != 1):
		return _fail("Invalid room ID or topology")
	ground.resize(size.x * size.y)
	ground.fill(0)
	for id: String in rooms:
		if not _paint_rect(rooms[id], true):
			return _fail("Room outside map or invalid dimensions " + id)
	var half_width := int(source.corridor_width) / 2
	for path: Variant in source.paths:
		if not path is Array or path.size() < 2 or not path[0] is String or not path[-1] is String:
			return _fail("Invalid path endpoints")
		var points: Array[Vector2i] = []
		for entry: Variant in path:
			if entry is String and rooms.has(entry):
				points.append(_point(rooms[entry]))
			elif _coordinates(entry, 2):
				points.append(_point(entry))
			else:
				return _fail("Invalid path element " + str(entry))
		for i in points.size() - 1:
			var a := points[i]
			var b := points[i + 1]
			if (a.x != b.x and a.y != b.y) or a == b:
				return _fail("Diagonal or empty path segment " + str(path))
			var shape := Rect2i(a.min(b), (b - a).abs()).grow(half_width)
			if not _paint(shape, 1):
				return _fail("Path outside map " + str(path))
	for raw: Variant in source.solid:
		if not _paint_rect(raw, false):
			return _fail("Invalid solid")
	if not _buildings():
		return false
	_inset()
	_indoor_routes()
	if (not _whole(source.zone_radius) or source.zone_radius != Tuning.PLANT_RADIUS
			or source.zones != ["A", "B"]
			or source.get("site_pools") != [["A", "A2", "A3"], ["B", "B2", "B3"]]):
		return _fail("Invalid zones")
	for pool: Array in source.site_pools:
		for zone: String in pool:
			if not fits(center(zone), Tuning.PLANT_RADIUS):
				return _fail("Zone intersects obstacle " + zone)
	if not _features():
		return false
	if source.team_spawn_offsets.size() != 5 or source.tdm_anchors.size() != 8:
		return _fail("Invalid spawn count")
	for anchor: Variant in source.tdm_anchors:
		if not anchor is String or not rooms.has(anchor) or anchor in ["M", "A", "B", "A2", "A3", "B2", "B3"]:
			return _fail("Invalid respawn room " + str(anchor))
		for offset: Variant in source.team_spawn_offsets:
			if not _coordinates(offset, 2):
				return _fail("Invalid spawn offset")
			var p := center(anchor) + Vector3(offset[0], 0, offset[1])
			if not fits(p, Tuning.RADIUS):
				return _fail("Spawn outside map or inside wall " + str(p))
			for previous in candidates:
				if previous.distance_to(p) <= Tuning.RADIUS * 2:
					return _fail("Overlapping spawns " + str(p))
			candidates.append(p)
	for team: String in Tuning.TEAM_CODES:
		var spawns := PackedVector3Array()
		for offset: Array in source.team_spawn_offsets:
			spawns.append(center(team) + Vector3(offset[0], 0, offset[1]))
		starts.append(spawns)
	for id: String in rooms:
		if id == "M":
			var half := Vector2(solids[0].size) * 0.5
			for x: int in [-1, 1]:
				for z: int in [-1, 1]:
					goals.append(center(id) + Vector3(x * (half.x + 2.0), 0, z * (half.y + 2.0)))
		else:
			goals.append(center(id))
	for terrace in terraces:
		goals.append(terrace.center())
	for house in buildings:
		goals.append(house.room(false))
		if house.upstairs:
			goals.append(house.room(true))
	for goal in goals:
		if not fits(goal, Tuning.RADIUS):
			return _fail("Unreachable destination " + str(goal))
	return true


func _fail(reason: String) -> bool:
	error = reason
	return false


static func _whole(v: Variant) -> bool:
	return typeof(v) in [TYPE_INT, TYPE_FLOAT] and is_finite(v) and int(v) == v


static func _coordinates(v: Variant, length: int) -> bool:
	if not v is Array or v.size() != length:
		return false
	for item: Variant in v:
		if not _whole(item):
			return false
	return true


static func _point(raw: Array) -> Vector2i:
	return Vector2i(raw[0], raw[1])


func _paint_rect(raw: Variant, walkable: bool) -> bool:
	if not _coordinates(raw, 4):
		return false
	var extent := Vector2i(raw[2], raw[3])
	if extent.x % 2 or extent.y % 2:
		return false
	var rect := Rect2i(_point(raw) - extent / 2, extent)
	if not walkable:
		solids.append(rect)
	return _paint(rect, 1 if walkable else 0)


func _paint(rect: Rect2i, value: int) -> bool:
	if not rect.has_area() or not Rect2i(ORIGIN, size).encloses(rect):
		return false
	for z in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			ground[(z - NORTH) * size.x + x] = value
	return true


func _buildings() -> bool:
	if not source.get("buildings") is Dictionary or not source.get("closed") is Dictionary \
			or not source.get("landmarks") is Dictionary or source.buildings.is_empty() or source.buildings.size() > 255:
		return _fail("Missing market buildings")
	var district := Rect2i(ORIGIN, size)
	var half_size := Vector2(rooms.CT[2], rooms.CT[3]) * 0.5
	var ct := Vector2(_point(rooms.CT))
	_lots.resize(ground.size())
	_lots.fill(0)
	for label: String in source.buildings:
		var plan: Variant = source.buildings[label]
		if label.is_empty() or not plan is Dictionary or not _coordinates(plan.get("corners"), 4) \
				or not plan.get("rotate", false) is bool or not plan.get("kind") is String:
			return _fail("Invalid building " + label)
		var area := _bounds(plan.corners)
		if not district.encloses(area.grow(1)) or not _vacant(area):
			return _fail("Overlap or invalid footprint " + label)
		var span := Vector2i(area.size.y, area.size.x) if plan.get("rotate", false) else area.size
		if plan.kind in MarketBuilding.TWO_STOREY:
			if span != Vector2i(MarketBuilding.WIDTH, MarketBuilding.DEPTH):
				return _fail("Invalid stair plan " + label)
		elif not _valid_openings(plan, span):
			return _fail("Invalid openings " + label)
		var house := MarketBuilding.new(label, plan, buildings.size())
		# Test both sides of every street threshold before painting any indoor
		# ground. A party wall cannot serve as a shortcut into the next shop.
		for cut: MarketBuilding.Opening in house.doors + house.windows:
			var tangent := cut.normal.cross(Vector3.UP)
			var mid := cut.center + cut.normal * 0.5
			for cell in cut.width:
				var point := mid + tangent * (cell - (cut.width - 1) * 0.5)
				if not walkable(floori(point.x), floori(point.z)) or building_at(point):
					return _fail("Opening has no street " + label + " " + str(point))
		for door in house.doors:
			if not fits(door.street(), 1.4) or house.obstructed(door.center - door.normal * 0.5, Tuning.RADIUS):
				return _fail("Blocked doorway " + label)
		for i in house.furniture.size():
			var box := house.furniture[i].box
			for j in i:
				if box.grow(-0.001).intersects(house.furniture[j].box):
					return _fail("Overlapping fixtures " + label)
			var foot := Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
			if not Rect2(area).encloses(foot):
				return _fail("Furniture outside " + label)
		buildings.append(house)
		if house.upstairs or house.kind in MarketBuilding.HOMES:
			# Both floors share a plan. Measure horizontally from the nearest
			# edge of the entire CT area, not just its centre or a single slot.
			var anchor := house.room(false)
			var point := Vector2(anchor.x, anchor.z)
			if point.distance_to(point.clamp(ct - half_size, ct + half_size)) >= Tuning.HOSTAGE_CLEARANCE:
				shelters.append(house)
		for z in range(area.position.y, area.end.y):
			for x in range(area.position.x, area.end.x):
				_lots[(z - NORTH) * size.x + x] = buildings.size()
		_paint(area, 1)
	if shelters.is_empty():
		return _fail("No rescue rooms")
	for label: String in source.closed:
		if not _coordinates(source.closed[label], 4) or source.buildings.has(label):
			return _fail("Invalid closed lot " + label)
		var area := _bounds(source.closed[label])
		if not district.encloses(area) or not _vacant(area):
			return _fail("Invalid closed footprint " + label)
		for other in closed.values():
			if area.intersects(other):
				return _fail("Closed buildings overlap " + label)
		closed[label] = area
	for label: String in source.landmarks:
		var pos: Variant = source.landmarks[label]
		if not pos is Array or pos.size() != 2:
			return _fail("Invalid landmark " + label)
		for axis: Variant in pos:
			if typeof(axis) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(axis):
				return _fail("Invalid landmark coordinate " + label)
		landmarks[label] = Vector3(pos[0], 0, pos[1])
	if not landmarks.has_all(["藍釉水塔", "西陶窯", "中陶窯", "東陶窯", "風車磨坊", "鹽倉拱廊", "西銅槽", "東銅槽"]) \
			or not closed.has_all(["東汲水房", "西汲水房"]):
		return _fail("Missing landmark")
	# Count even the water tower, vats and each kiln against the open share.
	return buildings.size() >= closed.size() + landmarks.size() or _fail("Fewer than half the buildings are accessible")


static func _bounds(corners: Array) -> Rect2i:
	var first := _point(corners)
	return Rect2i(first, Vector2i(corners[2], corners[3]) - first).abs()


func _vacant(area: Rect2i) -> bool:
	if not area.has_area() or solids[0].intersects(area):
		return false
	for z in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			if walkable(x, z):
				return false
	return true


static func _valid_openings(plan: Dictionary, span: Vector2i) -> bool:
	match plan.kind:
		"home":
			if span not in [Vector2i(17, 6), Vector2i(18, 8)]:
				return false
		"villa":
			if span != Vector2i(11, 11):
				return false
		"cottage":
			if span != Vector2i(10, 8):
				return false
		"dispensary", "press", "barber":
			if span != Vector2i(7, 8):
				return false
		"pharmacy", "books", "bakery":
			if span != Vector2i(8, 6):
				return false
		"freight", "cloth", "dispatch", "laundry":
			if span.x < 10 or span.y < 4:
				return false
		_:
			return false
	if not plan.get("doors") is Array or plan.doors.size() < 2 or not plan.get("windows") is Array or plan.windows.is_empty():
		return false
	var used := {"N": [], "S": [], "E": [], "W": []}
	for field: String in ["doors", "windows"]:
		var length := 3 if field == "doors" else 2
		for cut: Variant in plan[field]:
			if not cut is Array or cut.size() != 2 or not cut[0] is String or not used.has(cut[0]) or not _whole(cut[1]):
				return false
			var limit := span.x if cut[0] in ["N", "S"] else span.y
			var start := int(cut[1])
			if start < 1 or start + length >= limit:
				return false
			for i in range(start, start + length):
				if used[cut[0]].has(i):
					return false
				used[cut[0]].append(i)
	return true


func _indoor_routes() -> void:
	upper.resize(ground.size())
	upper.fill(0)
	for house in buildings:
		var area := house.bounds
		for z in range(area.position.y, area.end.y):
			for x in range(area.position.x, area.end.x):
				var p := house.local(Vector3(x + 0.5, 0, z + 0.5))
				var i := (z - NORTH) * size.x + x
				safe[i] = int(house.navigable(p, false))
				upper[i] = int(house.navigable(p, true))
	# The normal street erosion sees paint under each new wall. Reserve
	# one cell outside it except directly in front of an actual open door.
	for house in buildings:
		var area := house.bounds.grow(1)
		for z in range(area.position.y, area.end.y):
			for x in range(area.position.x, area.end.x):
				var point := Vector3(x + 0.5, 0, z + 0.5)
				if not building_at(point) and not house.navigable(house.local(point), false):
					safe[(z - NORTH) * size.x + x] = 0


func building_at(point: Vector3) -> MarketBuilding:
	var x := floori(point.x)
	var row := floori(point.z) - NORTH
	if x < 0 or row < 0 or x >= size.x or row >= size.y or _lots.is_empty():
		return null
	var lot := _lots[row * size.x + x]
	return buildings[lot - 1] if lot > 0 else null


func _inset() -> void:
	# Erode the eight neighbours as well, leaving a full metre of corner clearance.
	safe.resize(ground.size())
	safe.fill(0)
	for z in range(1, size.y - 1):
		for x in range(1, size.x - 1):
			var p := z * size.x + x
			if not ground[p]:
				continue
			safe[p] = 1
			for dz in [-size.x, 0, size.x]:
				if not ground[p + dz - 1] or not ground[p + dz] or not ground[p + dz + 1]:
					safe[p] = 0
					break


func _valid_feature(raw: Variant, length: int) -> bool:
	if not raw is Array or raw.size() != length or not _coordinates(raw.slice(0, 4), 4):
		return false
	if (typeof(raw[4]) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(raw[4])
			or raw[4] <= 0 or raw[4] > 2.5):
		return false
	var area := Rect2i(raw[0], raw[1], raw[2], raw[3])
	if not area.has_area() or not Rect2i(ORIGIN, size).encloses(area):
		return false
	for house in buildings:
		if house.bounds.intersects(area):
			return false
	for z in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			if not walkable(x, z):
				return false
	return true


func _features() -> bool:
	if source.terraces.size() != 6 or source.cover.size() != 36:
		return _fail("Expected six terraces and thirty-six cover pieces")
	for raw: Variant in source.terraces:
		if not _valid_feature(raw, 6) or not _whole(raw[5]) or raw[5] < 1:
			return _fail("Invalid terrace")
		var t := Feature.new(raw)
		if t.deck().size.x < 3 or t.rect.size.y < 4 or t.height > t.run * 0.5:
			return _fail("Terrace too narrow or too steep")
		for other in terraces:
			if t.rect.intersects(other.rect):
				return _fail("Overlapping terraces")
		# Only the two ramps connect to ground. Leave an inset on both
		# sides of the vertical drop, even where there is no parapet.
		var rear := t.rect.position.y if t.center().z < 40.0 else t.rect.end.y - 1
		var front := t.rect.end.y if t.center().z < 40.0 else t.rect.position.y
		var beyond := rear - 1 if rear < front else rear + 1
		for x in range(t.rect.position.x, t.rect.end.x):
			if walkable(x, beyond):
				return _fail("Open rear of terrace")
		_exclude(Rect2i(t.rect.position.x, front, t.rect.size.x, 0).grow(1))
		terraces.append(t)
	for raw: Variant in source.cover:
		if not _valid_feature(raw, 5):
			return _fail("Invalid cover")
		var c := Feature.new(raw)
		for other in cover:
			if c.rect.intersects(other.rect):
				return _fail("Overlapping cover")
		for t in terraces:
			if c.rect.intersects(t.rect):
				if not t.deck().encloses(c.rect) or c.height > 1.3:
					return _fail("Cover straddles a ramp or is too tall")
				c.base = t.height
		var district := location(c.center())
		c.masonry = c.base > 0.0 or (c.center().z >= 40 and district != LABELS.B2)
		c.fabric = district in [LABELS.L, LABELS.D, LABELS.A2]
		c.salt = district in [LABELS.M, LABELS.B2]
		_exclude(c.rect.grow(1))
		cover.append(c)
	if not source.get("arcades") is Dictionary or not source.arcades.has_all(["N", "S"]) or source.arcades.size() != 2:
		return _fail("Missing covered lanes")
	for id: String in source.arcades:
		var pair: Variant = source.arcades[id]
		if not _coordinates(pair, 2):
			return _fail("Invalid arcade support list")
		var room: Array = rooms[id]
		var extent := Vector2i(room[2], room[3])
		var roof := Rect2i(_point(room) - extent / 2, extent)
		for index in 2:
			var n := int(pair[index])
			if n < 0 or n >= cover.size() or not roof.encloses(cover[n].rect) \
					or (cover[n].height > Tuning.STAND) != (index == 1):
				return _fail("Invalid arcade window or pier")
	return true


func _exclude(area: Rect2i) -> void:
	var clipped := area.intersection(Rect2i(ORIGIN, size))
	for z in range(clipped.position.y, clipped.end.y):
		for x in range(clipped.position.x, clipped.end.x):
			safe[(z - NORTH) * size.x + x] = 0


func elevation(x: float, z: float) -> float:
	for t in terraces:
		var r := t.rect
		if z >= r.position.y and z <= r.end.y and x >= r.position.x and x <= r.end.x:
			return t.height * minf(1.0, minf(x - r.position.x, r.end.x - x) / t.run)
	return 0.0


func center(id: String) -> Vector3:
	return Vector3(rooms[id][0], 0, rooms[id][1])


# Draw the full nine-round schedule from a private stream. Replaying a
# round from its seed never consumes combat or bot randomness.
func select_sites(match_seed: int, round_id: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = match_seed ^ 0x57A1
	var schedule: Array[Vector2i] = []
	_draw_pairs(rng, schedule)
	var pair := schedule[(round_id - 1) % schedule.size()]
	for side in 2:
		active_sites[side] = source.site_pools[side][pair[side]]


# Draw without replacement. If a late pick leaves only sites from the
# preceding round, retry that pick instead of forcing a predictable cycle.
func _draw_pairs(rng: RandomNumberGenerator, schedule: Array[Vector2i]) -> bool:
	if schedule.size() == 9:
		return true
	var last := schedule[-1] if not schedule.is_empty() else Vector2i(-1, -1)
	var options: Array[Vector2i] = []
	for a in 3:
		for b in 3:
			var pair := Vector2i(a, b)
			if a != last.x and b != last.y and not schedule.has(pair):
				options.append(pair)
	while not options.is_empty():
		schedule.append(options.pop_at(rng.randi_range(0, options.size() - 1)))
		if _draw_pairs(rng, schedule):
			return true
		schedule.pop_back()
	return false


func in_zone(point: Vector3, id: String) -> bool:
	var index: int = source.zones.find(id)
	return index >= 0 and Vector3(point.x, 0, point.z).distance_squared_to(zone_center(index)) <= Tuning.PLANT_RADIUS ** 2


# Unlike the site circle, device reach includes elevation. A crate corner
# can separate two points even within arm's reach. Check only nearby actors.
func can_reach_device(feet: Vector3, device: Vector3) -> bool:
	if not device.is_finite() or feet.distance_squared_to(device) > Tuning.DISARM_RADIUS ** 2:
		return false
	var hand := feet + Vector3.UP * 0.85
	var panel := device + Vector3.UP * 0.09
	var location_xz := Vector2(device.x, device.z)
	for terrace in terraces:
		if not Rect2(terrace.rect).grow(Tuning.DISARM_RADIUS).has_point(location_xz):
			continue
		if not Geometry3D.segment_intersects_convex(hand, panel, terrace.terrace_planes).is_empty():
			return false
	for piece in cover:
		var r := piece.rect
		if not Rect2(r).grow(Tuning.DISARM_RADIUS).has_point(location_xz):
			continue
		var box := AABB(Vector3(r.position.x, piece.base, r.position.y),
			Vector3(r.size.x, piece.height, r.size.y))
		if box.intersects_segment(hand, panel) != null:
			return false
	return true


func walkable(x: int, z: int) -> bool:
	return x >= 0 and z >= NORTH and x < size.x and z < NORTH + size.y and ground[(z - NORTH) * size.x + x] != 0


func fits(point: Vector3, radius: float = Tuning.RADIUS) -> bool:
	if not point.is_finite() or not walkable(floori(point.x), floori(point.z)):
		return false
	var house := building_at(point)
	if house and house.obstructed(point, radius):
		return false
	for c in cover:
		if point.y >= c.base + c.height - 0.01:
			continue
		var offset := Vector2(point.x, point.z)
		var closest := offset.clamp(Vector2(c.rect.position), Vector2(c.rect.end))
		if offset.distance_squared_to(closest) < radius * radius - 0.0001:
			return false
	for z in range(floori(point.z - radius), floori(point.z + radius) + 1):
		for x in range(floori(point.x - radius), floori(point.x + radius) + 1):
			var dx := point.x - clampf(point.x, x, x + 1)
			var dz := point.z - clampf(point.z, z, z + 1)
			if dx * dx + dz * dz >= radius * radius - 0.0001:
				continue
			if not walkable(x, z):
				return false
			# A street-side capsule can touch a wall even though its own
			# centre is outside. Allow just the open part of the threshold.
			var lot := _lots[(z - NORTH) * size.x + x]
			if lot and buildings[lot - 1] != house and buildings[lot - 1].obstructed(point, radius):
				return false
	return true


func location(point: Vector3) -> String:
	var house := building_at(point)
	if house:
		return house.title + (" 2F" if house.upstairs and point.y >= MarketBuilding.RISE * 0.5 else " 1F")
	for id: String in rooms:
		var room: Array = rooms[id]
		if absf(point.x - room[0]) <= room[2] / 2.0 and absf(point.z - room[1]) <= room[3] / 2.0:
			return LABELS[id]
	return "北街" if point.z < 32 else ("南街" if point.z > 48 else "市集通道")


func rectangles() -> Array[Rect2i]:
	# Merge equal runs in successive rows. Used by both the mesh and radar.
	var output: Array[Rect2i] = []
	var last := {}
	for z in range(NORTH, NORTH + size.y):
		var next := {}
		var x := 0
		while x < size.x:
			if not walkable(x, z):
				x += 1
				continue
			var start := x
			while walkable(x, z):
				x += 1
			var span := Vector2i(start, x)
			if last.has(span):
				var index: int = last[span]
				output[index].size.y += 1
				next[span] = index
			else:
				next[span] = output.size()
				output.append(Rect2i(start, z, x - start, 1))
		last = next
	return output


func zone_index(point: Vector3) -> int:
	for index in source.zones.size():
		if in_zone(point, source.zones[index]):
			return index
	return -1


func zone_center(index: int) -> Vector3:
	return center(active_sites[index])
