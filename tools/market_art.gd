extends RefCounted

# All street widths come from the collision generator. Bay widths, glazing,
# utilities and paint vary independently of route selection and bot seeds.
const Batch = preload("res://tools/art_batch.gd")
const Balconies = preload("res://tools/market_balconies.gd")
const District = preload("res://tools/market_landmarks.gd")
const LIME := Color("eee8d8")
const CREAM := Color("f8e3bb")
const SAND := Color("daba92")
const ROSE := Color("dda787")
const STONE := Color("b3a491")
const SALT := Color("f1e3cc")
const OXIDE := Color("774634")
const SHADE := Color("332f2c")
const ZINC := Color("555655")
const WOOD := Color("71604b")
const SHUTTERS := [Color("48625f"), Color("3b5360"), Color("654835"), Color("76816c")]
var balconies := Balconies.new()
var layout: MarketLayout
var shell := MeshBatch.new()
var props := Batch.new()
var _sites: Array[Batch] = []
var basin := Batch.new()
var shades := Batch.new()
var facades: Dictionary[Vector2i, Batch] = {}
var fittings: Dictionary[Vector2i, Batch] = {}
var scattered := Batch.new()
var skyline := Batch.new()
var fronds := Batch.new()
var leaf_shadow := MeshBatch.new()
var rng := RandomNumberGenerator.new()
var front: Batch
var detail: Batch
var _addressed: Dictionary[String, bool] = {}


func _init(data: MarketLayout) -> void:
	layout = data
	rng.seed = 804


func site_piece() -> Batch:
	var piece := Batch.new()
	_sites.append(piece)
	return piece


static func _bounds(piece: Batch) -> AABB:
	var box := AABB(piece.vertices[0], Vector3.ZERO)
	for point in piece.vertices:
		box = box.expand(point)
	return box


# Put whole pieces in existing spatial batches. Never grow a facade's bounds,
# which would delay its LOD transitions and draw it through more doorways.
func group_sites() -> void:
	_roofs()
	var regions: Dictionary[Batch, AABB] = {}
	for batch: Batch in facades.values():
		regions[batch] = _bounds(batch)
		batch.facade_index_count = batch.indices.size()
	for piece in _sites:
		var area := _bounds(piece)
		var target := props
		var nearest := INF
		for batch: Batch in regions:
			var box := regions[batch]
			# Allow 0.1 mm of rounding where a crate and the street both
			# start at Y = 0. The vertices themselves never move.
			if box.grow(0.0001).encloses(area):
				var cost := area.get_center().distance_squared_to(box.get_center())
				if cost < nearest:
					nearest = cost
					target = batch
		var base := target.vertices.size()
		target.vertices.append_array(piece.vertices)
		target.normals.append_array(piece.normals)
		target.colors.append_array(piece.colors)
		for index in piece.indices:
			target.indices.append(base + index)
		for key: int in piece.panels:
			target.panels[base + key] = piece.panels[key]
	_sites.clear()


func ground(rect: Rect2i) -> void:
	var a := Vector3(rect.position.x, 0, rect.position.y)
	var dx := Vector3.RIGHT * rect.size.x
	var dz := Vector3.BACK * rect.size.y
	shell.quad(a, a + dz, a + dz + dx, a + dx, Color.WHITE)
	for i in floori(rect.get_area() * 0.11):
		var p := a + dx * rng.randf() + dz * rng.randf() + Vector3.UP * 0.003
		var u := Vector3.RIGHT.rotated(Vector3.UP, rng.randf() * PI) * rng.randf_range(0.012, 0.052)
		var v := u.rotated(Vector3.UP, 1.4)
		scattered.triangle(p - u, p + u, p + v, SALT.lerp(STONE, rng.randf()))


func street_batch(p: Vector3) -> Batch:
	var cell := Vector2i(floori(p.x / 20.0), floori(p.z / 20.0))
	if not facades.has(cell):
		facades[cell] = Batch.new()
		fittings[cell] = Batch.new()
	detail = fittings[cell]
	return facades[cell]


# Each block has one address and a single locked entrance. Other street
# boundaries are garden, quay or retaining walls, without pretend doorways.
func lot_at(p: Vector3) -> String:
	var cell := Vector2i(floori(p.x), floori(p.z))
	for label: String in layout.closed:
		if layout.closed[label].has_point(cell):
			return label
	return ""


func facade(p: Vector3, outward: Vector3, width: float, lot: String) -> void:
	front = street_batch(p)
	var b := Basis(Vector3.UP.cross(outward), Vector3.UP, outward)
	var a := p - b.x * width * 0.5
	var plaster := CREAM.lerp(SALT if p.z < 40 else ROSE, 0.54)
	var trim: Color = SHUTTERS[abs(lot.hash()) % SHUTTERS.size()] if lot else (Color("52777d") if p.z < 40 else Color("a45f46"))
	var end := a + b.x * width
	plaster = plaster.darkened(rng.randf_range(0.01, 0.12))
	shell.quad(a, end, end + Vector3.UP * 5, a + Vector3.UP * 5, plaster.darkened(0.10), plaster)
	front.box(p + b * Vector3(0, 4.93, -0.16), Vector3(width + 0.06, 0.18, 0.59), plaster, b)
	if width > 3:
		_service_line(a, b, width)
	var bays := maxi(1, roundi(width / 4.36))
	var step := width / bays
	var terrace: MarketLayout.Feature
	var foot := p + outward * 0.5
	for t in layout.terraces:
		if t.rect.has_point(Vector2i(floori(foot.x), floori(foot.z))):
			terrace = t
			break
	if terrace:
		var center := Vector3(terrace.center().x, terrace.height, p.z)
		front.signboard(center + b * Vector3(0, 1.79, 0.067), b.x * 0.86, b.y * 0.75, 10 if p.z < 40 else 11)
		for signum: int in [-1, 1]:
			front.face(center + b * Vector3(signum * 1.51, 1.52, 0.016), b.x * 0.19, b.y * 1.52, trim)
			_meter(center + b.x * signum * 2.2, b)
	for i in bays:
		var mid := a + b.x * (step * (i + 0.5))
		var lower := mid + b * Vector3(0, 0.195, 0.008)
		front.panel(lower, b.x * step * 0.5, b.y * 0.19, Batch.BLOCK, STONE, Rect2(0, 0.3, 1, 0.18))
		if lot:
			if step > 2.3 and not terrace:
				if not _addressed.has(lot) and i == bays / 2:
					_addressed[lot] = true
					if lot in ["西站", "東站", "舊茶棧", "港務局", "南織廠"]:
						_entrance(mid, b, plaster, p.z < 40)
					else:
						_shop(mid, b, step, trim, 0)
					_meter(mid + b.x * (step * 0.43), b)
				else:
					_window(mid + b.y * 1.62, b, 1.51, 1.31, trim, true)
				if i % 2:
					_service(mid + b.x * (step * 0.44), b)
				if i % 3 == 1:
					_aircon(mid + b * Vector3(-step * 0.34, 3.39, 0), b)
			if step >= 1.8 and not terrace:
				_window(mid + b.y * 4.02, b, minf(1.45, step * 0.42), 1.21, trim, false)
		elif not terrace:
			_screen(mid, b, step, trim, i)
		_litter(mid, b, step)


func _screen(p: Vector3, b: Basis, span: float, dye: Color, index: int) -> void:
	# Masonry piers, alternating tile friezes, timber screens and public
	# route plaques keep a closed garden edge recognisable at a distance.
	front.face(p + b * Vector3(0, 3.67, 0.019), b.x * span * 0.5, b.y * 0.093, dye)
	if span < 1.4:
		return
	var post := p + b * Vector3(-span * 0.5 + 0.122, 2.48, 0.023)
	front.box(post, Vector3(0.24, 4.96, 0.184), STONE, b)
	for y in [0.43, 4.46, 4.74]:
		front.box(post + b.y * (y - 2.48), Vector3(0.31, 0.156, 0.26), CREAM, b)
	var field := p + b.x * 0.11
	var panel := field + b * Vector3(0, 4.22, 0.02)
	front.panel(panel, b.x * (span * 0.5 - 0.19), b.y * 0.36, Batch.SLATS, dye.lightened(0.44))
	if span < 2.15:
		return
	var pattern := posmod(roundi(p.x * 0.35 + p.z * 1.22) + index, 5)
	if pattern == 0:
		_patch(field, b, span - 0.4)
	elif pattern == 1:
		front.panel(field + b * Vector3(0, 1.12, 0.014), b.x * (span * 0.5 - 0.19), b.y * 0.76, Batch.QUARRY, dye.lightened(0.5))
		front.signboard(field + b * Vector3(0, 2.43, 0.04), b.x * 0.49, b.y * 0.42, 13)
	elif pattern == 2:
		_service(field - b.x * span * 0.36, b)
		_meter(field + b.x * span * 0.13, b)
		for j in 2:
			front.panel(field + b * Vector3(0.36, 0.64 + j * 0.59, 0.03), b.x * 0.41, b.y * 0.18, Batch.AIRCON)
	else:
		var axis := b.x * (span * 0.5 - 0.19)
		front.panel(field + b * Vector3(0, 0.86, 0.016), axis, b.y * 0.48, Batch.BLOCK)
		front.face(field + b * Vector3(0, 1.39, 0.017), axis, b.y * 0.063, dye)
		if pattern == 4 and span > 3.0:
			_awning(field, b, span - 0.49, dye, 3.52)
			front.signboard(field + b * Vector3(0, 2.35, 0.024), b.x * 1.04, b.y * 0.33, 9 if p.z < 40 else 7)


func _service_line(p: Vector3, b: Basis, width: float) -> void:
	var a := p + b * Vector3(0, 4.62, 0.077)
	var droop := rng.randf_range(0.16, 0.68)
	for i in 7:
		var t := (i + 1) / 7.0
		var end := p + b * Vector3(width * t, 4.62 - sin(t * PI) * droop, 0.089)
		detail.rail(a, end, b.z, 0.043, SHADE)
		a = end


func _service(p: Vector3, b: Basis) -> void:
	var c := p + b * Vector3(0, 2.44, 0.078)
	var metal := ZINC.lerp(OXIDE, rng.randf())
	front.column(c, 4.84, 0.046, 0.046, metal, 6, b)
	for y in [-2.14, -0.45, 1.87]:
		detail.box(c + b.y * y, Vector3(0.114, 0.074, 0.137), metal.darkened(0.39), b)
	var outlet := p + b * Vector3(0, 0.128, 0.096)
	detail.column(outlet, 0.162, 0.048, 0.052, metal, 7, b * Basis(Vector3.RIGHT, -0.78))


func _meter(p: Vector3, b: Basis) -> void:
	var c := p + b * Vector3(0, 1.37, 0.073)
	front.box(c, Vector3(0.30, 0.485, 0.147), ZINC, b)
	front.panel(c + b.z * 0.075, b.x * 0.146, b.y * 0.235, Batch.METER)
	for i in 2:
		var base := c + b.x * (i - 0.5) * 0.09
		detail.rail(base - b.y * 0.20, base - b.y * 1.35, b.z, 0.028, SHADE)


func _aircon(p: Vector3, b: Basis) -> void:
	var c := p + b.z * 0.249
	var tin := Color("b7b3a6").darkened(rng.randf_range(0, 0.24))
	front.box(c, Vector3(0.92, 0.56, 0.39), tin, b)
	var fan := c + b * Vector3(-0.126, 0, 0.197)
	front.panel(fan + b.x * 0.126, b.x * 0.454, b.y * 0.273, Batch.AIRCON, Color.WHITE.lerp(tin, 0.32))
	for side: int in [-1, 1]:
		var pos := c + b.x * 0.461 * side
		detail.panel(
			pos, -side * b.z * 0.145, b.y * 0.203, Batch.SLATS, Color("bbb9a9"), Rect2(0.10, 0.14, 0.32, 0.68)
		)
	for x in [-0.34, 0.34]:
		detail.box(c + b * Vector3(x, -0.304, -0.046), Vector3(0.045, 0.05, 0.492), OXIDE, b)


func _shop(p: Vector3, b: Basis, span: float, trim: Color, style: int) -> void:
	var w := minf(span - 0.83, 3.14)
	var c := p + b * Vector3(0, 1.214, 0.044)
	front.face(c, b.x * (w * 0.5 + 0.08), b.y * 1.212, SHADE)
	var metal := Color("dfd9ce").lerp(trim, 0.09 + 0.17 * style)
	front.panel(c + b.z * 0.006, b.x * w * 0.5, b.y * 1.193, Batch.SHUTTER, metal)
	front.box(c + b.y * 1.214, Vector3(w + 0.23, 0.24, 0.29), ZINC, b)
	for side: int in [-1, 1]:
		front.box(c + b.x * side * (w * 0.5 + 0.023), Vector3(0.095, 2.40, 0.15), ZINC, b)
		detail.face(c + b * Vector3(side * (w * 0.5 + 0.023), 0, 0.078), b.x * 0.016, b.y * 1.179, metal)
		detail.box(c + b * Vector3(side * w * 0.29, -0.95, 0.043), Vector3(0.23, 0.056, 0.045), SHADE, b)
	front.face(c + b * Vector3(0, -1.153, 0.012), b.x * w * 0.5, b.y * 0.051, ZINC)
	if style != 0:
		var sign := p + b * Vector3(0, 2.902, 0.124)
		var sw := minf(w, 2.39) * 0.5
		front.box(sign, Vector3(sw * 2 + 0.08, 0.72, 0.083), SHADE, b)
		front.signboard(sign + b.z * 0.044, b.x * sw, b.y * 0.338, rng.randi_range(0, 9))
	if style in [0, 2]:
		_awning(p, b, w + 0.36, trim if style == 0 else OXIDE, 2.81 if style == 0 else 3.33)


func _entrance(p: Vector3, b: Basis, wall: Color, blue: bool) -> void:
	var c := p + b * Vector3(0, 1.186, 0.036)
	var w := 0.654 if blue else 0.788
	front.face(c, b.x * (w + 0.049), b.y * 1.186, SHADE)
	front.panel(c + b.z * 0.005, b.x * w, b.y * 1.151, Batch.BLUE if blue else Batch.GATE)
	front.box(c + b * Vector3(0, 1.237, 0.038), Vector3(2 * w + 0.46, 0.179, 0.236), wall.darkened(0.19), b)
	front.box(c + b * Vector3(0, -1.144, 0.062), Vector3(2 * w + 0.21, 0.085, 0.27), STONE, b)
	for signum: float in [-1.0, 1.0]:
		front.box(c + b.x * signum * (w + 0.09), Vector3(0.142, 2.36, 0.136), wall.darkened(0.17), b)
		detail.box(c + b * Vector3(signum * 0.087, -0.125, 0.063), Vector3(0.034, 0.186, 0.054), ZINC, b)
		for h in [-0.83, 0.76]:
			detail.face(c + b * Vector3(signum * (w - 0.092), h, 0.015), b.x * 0.114, b.y * 0.027, SHADE)
	if blue:
		front.face(c + b.z * 0.013, b.x * 0.016, b.y * 1.135, SHADE)
		var shift := p + b.y * 2.593
		front.signboard(shift + b * Vector3(0.69, -0.08, 0.211), b.x * 0.099, b.y * 0.088, 13)


func _window(p: Vector3, b: Basis, w: float, h: float, trim: Color, bars: bool) -> void:
	balconies.window(p, b, w, trim)
	var c := p + b.z * 0.034
	var dx := b.x * w * 0.5
	var dy := b.y * h * 0.5
	front.face(c, dx + b.x * 0.071, dy + b.y * 0.078, STONE.darkened(0.30))
	front.face(c + b.z * 0.008, dx, dy, SHADE)
	var open := rng.randf() < 0.55 or bars
	front.box(c - dy - b.y * 0.047, Vector3(w + 0.26, 0.095, 0.255), STONE, b)
	if open:
		front.panel(c + b.z * 0.013, dx * 0.95, dy * 0.95, Batch.WINDOW)
		front.face(c + b.z * 0.020, b.x * 0.031, dy, trim)
		front.face(c + b.z * 0.021 + b.y * h * 0.17, dx, b.y * 0.024, trim)
		if bars:
			for i in 7:
				detail.face(c + b.z * 0.088 + dx * (i - 3) * 0.303, b.x * 0.011, dy, SHADE)
			for i: int in [-1, 1]:
				detail.face(c + b.z * 0.099 + dy * i * 0.671, dx, b.y * 0.013, SHADE)
	else:
		front.panel(c + b.z * 0.019, dx * 0.966, dy * 0.966, Batch.BLUE if trim.b > trim.r else Batch.GREEN)
		front.face(c + b.z * 0.039, b.x * 0.024, dy, SHADE)
		for i: int in [-1, 1]:
			detail.face(c + dy * i * 0.68 + b.z * 0.031, dx * 0.94, b.y * 0.042, trim)


func _patch(p: Vector3, b: Basis, span: float) -> void:
	var c := p + b * Vector3(0, 1.15, 0.023)
	front.panel(c, b.x * minf(1.35, span * 0.44), b.y * 1.15, Batch.BRICK, Color("e4dfd1"))
	var count := 4 if span > 3.0 else 2
	for i in count:
		var shift := (i + 0.5) / count - 0.5
		detail.face(c + b * Vector3(shift * 1.81, 0.647, 0.008), b.x * 0.036, b.y * 0.069, STONE)


func _awning(p: Vector3, b: Basis, width: float, dye: Color, height: float) -> void:
	var center := p + b * Vector3(0, height, 0.057)
	var reach := b * Vector3(0, -0.338, 1.15)
	var canvas := dye.lerp(SAND, 0.28)
	for i in 6:
		var u := (i / 6.0) - 0.5
		var v := ((i + 1) / 6.0) - 0.5
		var a := center + b.x * u * width
		var c := center + b.x * v * width
		var lip := a + reach - b.y * (0.03 * cos(u * PI))
		var edge := c + reach - b.y * (0.03 * cos(v * PI))
		var tint := canvas.lightened(0.12) if i == 4 else canvas
		shades.quad(a, lip, edge, c, tint)
		shades.quad(c, edge, lip, a, tint.darkened(0.20))
		shades.quad(lip - b.y * 0.126, edge - b.y * 0.126, edge, lip, tint)
	for side: int in [-1, 1]:
		var start := center + b.x * side * width * 0.456
		var beam := b * Basis(Vector3.RIGHT, -0.223)
		shades.box(start + b * Vector3(0, -0.498, 0.52), Vector3(0.041, 0.04, 1.133), ZINC, beam)


func _litter(p: Vector3, b: Basis, width: float) -> void:
	# Sand banks feather out along sheltered wall edges. Fold them into
	# local trim so distant banks disappear with the other small debris.
	var lee := sin(p.x * 2.31 + p.z * 1.28)
	if width > 2.0 and lee > -0.22:
		var peak := p + b * Vector3(-width * 0.16, 0.06 + 0.055 * lee, 0.086)
		var base := p + b.y * 0.002
		var a := base - b.x * width * 0.46
		var edge := base + b.z * (0.37 + 0.31 * lee)
		var end := base + b.x * width * 0.47
		detail.triangle(a, edge, peak, Color("cfaf7e"))
		detail.triangle(peak, edge, end, Color("d9bd90"))
		detail.triangle(a, peak, end, Color("b69466"))
	for i in floori(width * 2.25):
		var c := p + b * Vector3(rng.randf_range(-0.46, 0.46) * width, 0.006, rng.randf_range(0.10, 0.58))
		var r := rng.randf_range(0.018, 0.091)
		var v := b.x.rotated(b.y, rng.randf_range(0.0, PI))
		var tip := c + b.y * r * 0.48
		var a := c - v * r
		var k := c + v * r
		var mid := c + b.y.cross(v) * r * 1.21
		detail.triangle(a, k, mid, WOOD)
		detail.triangle(a, tip, k, STONE)
		detail.triangle(k, tip, mid, SALT.darkened(rng.randf_range(0.04, 0.54)))
		detail.triangle(mid, tip, a, STONE)
	if rng.randf() < 0.25:
		var start := p + b.x * width * 0.38 + b.z * 0.134
		for i in 14:
			var side := b.x.rotated(b.y, rng.randf_range(-PI, PI))
			var tip := start + side * rng.randf_range(0.035, 0.165) + b.y * rng.randf_range(0.055, 0.28)
			var a := start + b.y.cross(side) * 0.031
			var k := start - b.y.cross(side) * 0.031
			var leaf := Color("666335").lerp(Color("90904a"), rng.randf())
			detail.triangle(a, k, tip, leaf)
			detail.triangle(k, a, tip, leaf)


func _roofs() -> void:
	for label: String in layout.closed:
		var area := layout.closed[label]
		var mid := Vector2(area.position) + Vector2(area.size) * 0.5
		var p := Vector3(mid.x, 0, mid.y)
		var trim: Color = SHUTTERS[abs(label.hash()) % SHUTTERS.size()]
		var material := (CREAM if p.z < 40 else ROSE).darkened(0.06)
		# Both pumping houses have their own skyline meshes.
		if label in ["東汲水房", "西汲水房"]:
			continue
		var tall := area.size.x < area.size.y
		var b := Basis(Vector3.UP, PI * 0.5 if (tall and p.x < 56) else (-PI * 0.5 if tall else (PI if p.z > 40 else 0.0)))
		var span := maxf(area.size.x, area.size.y) - 0.59
		var thickness := minf(area.size.x, area.size.y) - 0.57
		var h := rng.randf_range(1.92, 3.03)
		var top := p + b.y * (5.0 + h)
		front = street_batch(p)
		front.box(top - b.y * (h * 0.5 + 0.14), Vector3(span, h + 0.28, thickness), material, b)
		front.box(top, Vector3(span + 0.24, 0.16, thickness + 0.24), CREAM, b)
		var count := maxi(2, roundi(span / 3.1))
		for i in count:
			var at := top + b * Vector3(((i + 0.5) / count - 0.5) * span, -h * 0.51, thickness * 0.5 + 0.014)
			_window(at, b, 1.24, 1.26, trim, false)
		var tank := top + b.x * span * 0.28
		front.column(tank + b.y * 0.705, 1.25, 0.585, 0.562, Color("726f65"), 12)
		front.column(tank + b.y * 1.381, 0.12, 0.571, 0.21, ZINC, 12)
		for y in [0.31, 0.98]:
			front.column(tank + b.y * y, 0.039, 0.587, 0.587, SHADE, 12)
		var pole := top - b.x * span * 0.27
		front.box(pole + b.y * 1.147, Vector3(0.041, 2.24, 0.041), ZINC)
		front.box(pole + b.y * 2.13, Vector3(1.234, 0.023, 0.029), ZINC, b)
		for i in 5:
			front.box(pole + b * Vector3((i - 2) * 0.253, 2.136, 0), Vector3(0.018, 0.025, 0.734 - i * 0.062), ZINC, b)


func well(p: Vector3, size: Vector2) -> void:
	District.new().cistern(basin, p, size)


func landmarks(data: MarketLayout) -> void:
	District.new().dress(skyline, props, data, fronds, leaf_shadow)
