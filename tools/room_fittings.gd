extends RefCounted

# Furniture is built offline in object coordinates. One persistent local
# batch carries silhouettes, a second one carries small, distance-culled trim.
const Batch = preload("res://tools/art_batch.gd")
const OAK := Color("81583b")
const WOOD := Color("ab8259")
const PALE := Color("e3d4b8")
const METAL := Color("575452")
const DARK := Color("302e2b")
const GLASS := Color("29404a")
const RUST := Color("ad5737")
const UP := Vector3.UP
var main: Batch
var detail: Batch
var dye: Color
var kind: String
var origin: Vector3
var right: Vector3
var face: Vector3
var half: float
var depth: float
var height: float


func _init(geometry: Batch, fine: Batch, paint: Color, use: String) -> void:
	main = geometry
	detail = fine
	dye = paint
	kind = use


func decorate(fixture: MarketBuilding.Fixture) -> void:
	var box := fixture.box
	face = fixture.face
	right = UP.cross(face)
	origin = box.get_center() - UP * box.size.y * 0.5
	half = right.abs().dot(box.size) * 0.5
	depth = face.abs().dot(box.size) * 0.5
	height = box.size.y
	var floor := _at(0, 0.023, 0)
	# A short contact shadow stays visible without screen-space effects.
	main.face(floor, right * (half + 0.026), -face * (depth + 0.026), Color("494035"))
	match fixture.item:
		"bed": _bed()
		"sofa", "barber": _sofa()
		"dining": _dining()
		"till", "desk", "bench": _counter(fixture.item)
		"shelf", "locker": _storage(fixture.item == "locker")
		"kitchen", "basin": _sink(fixture.item == "kitchen")
		"washer": _washer()
		"oven": _oven()
		"crate": _crate()
		_:
			push_error("Unrecognised fitting " + fixture.item)


func _at(x: float, y: float, z: float) -> Vector3:
	return origin + right * x + UP * y + face * z


func _box(x: float, y: float, z: float, w: float, h: float, d: float, color: Color, fine := false) -> void:
	var batch := detail if fine else main
	batch.box(_at(x, y, z), right.abs() * w + UP * h + face.abs() * d, color)


func _front(x: float, y: float, z: float, w: float, h: float, color: Color) -> void:
	main.face(_at(x, y, z), right * w * 0.5, UP * h * 0.5, color)


func _base(h: float, color: Color) -> void:
	_box(0, 0.065, 0, half * 2 - 0.09, 0.12, depth * 2 - 0.11, DARK)
	_box(0, h * 0.5 + 0.052, 0, half * 2 - 0.015, h - 0.104, depth * 2 - 0.02, color)


func _bed() -> void:
	_base(0.36, OAK)
	var linen := Color("bfd2d1") if kind == "clinic" else Color("e4dac5")
	_box(0, 0.435, 0, 2 * half - 0.05, 0.19, 2 * depth - 0.04, linen)
	_box(-half + 0.039, height * 0.5, 0, 0.078, height, 2 * depth, OAK)
	_box(-half + 0.43, 0.61, 0, 0.56, 0.16, depth * 1.65, linen.lightened(0.28))
	_box(0.34, 0.54, 0, half * 2 - 0.79, 0.084, depth * 2, dye)
	main.panel(_at(0.34, 0.585, 0), right * (half - 0.405), -face * depth, Batch.CANVAS, dye.lightened(0.31))
	for dx in [0.10, 0.18]:
		detail.face(_at(half - dx, 0.591, 0), right * 0.019, -face * depth, PALE)
	if kind == "clinic":
		for s in [-1, 1]:
			_box(0.14, 0.72, s * (depth - 0.026), half * 1.51, 0.05, 0.05, METAL)
			for x in [-0.63, 0.63]:
				_box(x, 0.54, s * (depth - 0.026), 0.042, 0.36, 0.042, METAL)


func _sofa() -> void:
	var leather := dye.lerp(PALE, 0.15).darkened(0.12)
	_base(0.34, leather.darkened(0.28))
	var count := maxi(1, roundi((half * 2 - 0.27) / 0.82))
	var step := (half * 2 - 0.32) / count
	for i in count:
		var x := (i - (count - 1) * 0.5) * step
		_box(x, 0.413, 0.1, step - 0.021, 0.172, depth * 2 - 0.20, leather.lightened(0.12))
		_box(x, (height + 0.36) * 0.5, -depth + 0.116, step - 0.019, height - 0.36, 0.232, leather)
		main.panel(_at(x, (height + 0.5) * 0.5, -depth + 0.24), right * (step - 0.051) * 0.5,
			UP * (height - 0.53) * 0.5, Batch.CANVAS, leather.lightened(0.37))
		_box(x, 0.82, -depth + 0.254, 0.038, 0.038, 0.014, OAK, true)
	for side in [-1, 1]:
		var x: float = (half - 0.078) * side
		_box(x, 0.47, 0, 0.155, 0.39, depth * 2, leather.darkened(0.06))
		_box(x, 0.68, 0, 0.164, 0.05, depth * 2, OAK)
	if half > 0.95:
		var pillow := _at(half - 0.50, 0.684, -0.036)
		main.box(pillow, Vector3(0.432, 0.406, 0.156), Color("cf914e"), Basis(right, UP, face) * Basis(Vector3.BACK, -0.26))


func _dining() -> void:
	# The bench seats tuck under the ends of a trestle table.
	_box(0, height - 0.05, 0, half * 2, 0.10, depth * 1.46, WOOD)
	main.panel(_at(0, height + 0.004, 0), right * half, -face * depth * 0.73, Batch.TIMBER, PALE)
	for side in [-1, 1]:
		_box(half * 0.68 * side, height * 0.45, 0, 0.12, height * 0.9, depth * 1.25, OAK)
		_box(0, 0.456, (depth - 0.128) * side, half * 1.18, 0.068, 0.254, dye)
		for s in [-1, 1]:
			_box(s * half * 0.50, 0.21, side * (depth - 0.126), 0.066, 0.42, 0.08, OAK)
		var center := _at(0.41 * side, height, side * 0.19)
		detail.column(center + UP * 0.02, 0.04, 0.113, 0.151, PALE, 12)
		detail.column(center + UP * 0.063 + right * 0.22, 0.125, 0.051, 0.064, dye, 8)
	_box(0, 0.32, 0, half * 1.42, 0.09, 0.088, OAK)
	detail.column(_at(0, height + 0.09, 0), 0.18, 0.10, 0.13, RUST, 9)
	detail.column(_at(0, height + 0.24, 0), 0.14, 0.13, 0.049, RUST, 9)


func _counter(item: String) -> void:
	_base(height - 0.08, dye.darkened(0.16))
	main.panel(_at(0, height * 0.5, depth), right * (half - 0.045), UP * (height * 0.5 - 0.12), Batch.TIMBER, dye.lightened(0.42))
	_box(0, height - 0.04, 0, 2 * half + 0.03, 0.08, 2 * depth + 0.02, WOOD)
	main.panel(_at(0, height + 0.003, 0), right * half, -face * depth, Batch.TIMBER, PALE)
	if item == "bench":
		_box(half * 0.58, height + 0.092, 0, 0.31, 0.19, 0.26, Color("994130"))
		for i in 3:
			_box(0.09 - i * 0.11, height + 0.027, 0.03, 0.037, 0.042, 0.29, METAL, true)
		return
	if item == "till":
		main.signboard(_at(0, height * 0.55, depth + 0.009), right * minf(0.56, half * 0.78), UP * 0.197, 24)
	else:
		_front(0, height * 0.54, depth + 0.013, half * 1.34, 0.092, PALE)
	var x := half * 0.45
	_box(x, height + 0.044, 0, 0.45, 0.088, 0.344, METAL)
	_box(x, height + 0.16, -0.079, 0.076, 0.212, 0.077, DARK)
	_box(x, height + 0.31, -0.079, 0.418, 0.259, 0.061, DARK)
	_front(x, height + 0.31, -0.046, 0.365, 0.21, GLASS.lightened(0.24))
	for i in 3:
		detail.face(_at(x - 0.03, height + 0.367 - i * 0.039, -0.043), right * (0.071 + 0.034 * i), UP * 0.007, PALE)
	_box(-x, height + 0.027, 0.054, 0.33, 0.054, 0.23, PALE, true)
	_box(-x + 0.064, height + 0.065, 0.09, 0.014, 0.014, 0.151, METAL, true)


func _storage(closed: bool) -> void:
	if closed:
		_base(height, dye.darkened(0.42))
		var count := maxi(2, roundi(half * 2 / 0.62))
		var step := (half * 2 - 0.08) / count
		for i in count:
			var x := (i - (count - 1) * 0.5) * step
			main.panel(_at(x, height * 0.5 + 0.032, depth), right * (step - 0.031) * 0.50,
				UP * (height * 0.5 - 0.081), Batch.TIMBER, dye.lightened(0.26))
			_box(x + step * 0.33, height * 0.5, depth + 0.023, 0.036, 0.236, 0.037, PALE)
			for j in 3:
				detail.face(_at(x, height - 0.17 - j * 0.06, depth + 0.009), right * (step * 0.27), UP * 0.014, DARK)
		return
	_box(0, height * 0.5, -depth + 0.033, 2 * half, height, 0.066, OAK.darkened(0.32))
	for s in [-1, 1]:
		_box(s * (half - 0.044), height * 0.5, 0, 0.088, height, depth * 2, OAK)
	var stock := [RUST, PALE, Color("ce994b"), dye, Color("72815e"), Color("c6b197")]
	var count := maxi(3, roundi(half * 2 / 0.36))
	var step := (half * 2 - 0.19) / count
	for row in 5:
		var y := 0.049 + row * (height - 0.098) * 0.25
		_box(0, y, 0, half * 2 - 0.16, 0.087, 2 * depth, WOOD)
		if row == 4:
			continue
		# Keep a recessed row of stock on Low when the individual tins
		# or folded cloth have been culled from the fittings mesh.
		if kind in ["grocer", "spice", "pharmacy", "dispensary", "salt", "cloth"]:
			var stock_h := (height - 0.098) * 0.25 - 0.15
			_box(0, y + 0.044 + stock_h * 0.5, -0.057, half * 2 - 0.24, stock_h, 0.13, stock[(row + 3) % 6])
		for i in count:
			var color: Color = stock[(3 * i + 5 * row + i / 3) % stock.size()]
			var x := (i - (count - 1) * 0.5) * step
			var h := minf((height - 0.1) * 0.25 - 0.12, 0.22 + 0.04 * ((i + row) % 3))
			if kind in ["books", "press", "home"]:
				# Spines are facing the public aisle. Keep the back of every
				# bundle flush against the same rail.
				for j in 3:
					var spine := x + (j - 1) * step * 0.31
					var book_h := h - 0.034 * ((i + j) % 3)
					_box(spine, y + 0.043 + book_h * 0.5, 0.01, step * 0.29, book_h,
						depth * 1.47, stock[(2 * i + row + j) % 6])
					detail.face(_at(spine, y + 0.08, 0.014 + depth * 0.735), right * (step * 0.106), UP * 0.012, PALE)
			elif kind == "cloth":
				for j in 3:
					_box(x, y + 0.08 + j * 0.075, 0, step * 0.91, 0.068, depth * 1.62, color.lightened(j * 0.12), true)
			elif kind in ["grocer", "spice", "pharmacy", "dispensary", "salt"]:
				detail.column(_at(x, y + 0.04 + h * 0.5, depth * 0.31), h, step * 0.34, step * 0.34, color, 7)
				detail.column(_at(x, y + 0.048 + h, depth * 0.31), 0.025, step * 0.35, step * 0.35, PALE, 7)
			else:
				_box(x, y + 0.042 + h * 0.5, 0, step * 0.91, h, depth * 1.62, color, true)
				detail.face(_at(x, y + 0.08 + h * 0.35, depth * 0.82), right * (step * 0.32), UP * 0.027, PALE)


func _sink(kitchen: bool) -> void:
	_base(height - 0.09, OAK)
	_box(0, height - 0.045, 0, half * 2 + 0.03, 0.09, depth * 2 + 0.025, PALE)
	var count := maxi(2, roundi(half * 2 / 0.63))
	var step := (half * 2 - 0.04) / count
	for i in count:
		var x := (i - (count - 1) * 0.5) * step
		_front(x, height * 0.5, depth + 0.005, step - 0.025, height - 0.26, dye.lightened(0.32))
		_box(x, height - 0.23, depth + 0.026, step * 0.50, 0.031, 0.036, METAL)
	var inset := half * -0.46
	_box(inset, height + 0.007, 0, 0.68, 0.019, 0.52, METAL)
	_box(inset, height + 0.022, 0, 0.597, 0.016, 0.418, GLASS)
	_box(inset, height + 0.174, -0.28, 0.045, 0.34, 0.045, METAL)
	_box(inset, height + 0.345, -0.156, 0.046, 0.046, 0.28, METAL)
	_box(inset, height + 0.31, -0.037, 0.048, 0.09, 0.049, METAL, true)
	if kitchen:
		_box(-inset, height + 0.014, 0, 0.88, 0.03, 0.581, DARK)
		for i in [-1, 1]:
			for j in [-1, 1]:
				detail.column(_at(-inset + i * 0.209, height + 0.041, j * 0.13), 0.02, 0.11, 0.107, METAL, 9)
		detail.column(_at(-inset + 0.21, height + 0.15, 0.13), 0.2, 0.129, 0.164, RUST, 10)
		detail.column(_at(-inset + 0.21, height + 0.26, 0.13), 0.026, 0.16, 0.13, PALE, 10)


func _washer() -> void:
	var count := maxi(2, roundi(2 * half))
	var step := 2 * half / count
	for i in count:
		var x := -half + step * (i + 0.5)
		_box(x, height * 0.5, 0, step - 0.022, height, depth * 2, PALE)
		_front(x, height - 0.17, depth + 0.003, step - 0.059, 0.21, METAL)
		var basis := Basis(right, UP, face) * Basis(Vector3.RIGHT, PI * 0.5)
		main.column(_at(x, 0.47, depth + 0.021), 0.064, 0.367, 0.323, DARK, 12, basis)
		main.column(_at(x, 0.47, depth + 0.058), 0.02, 0.266, 0.267, GLASS, 12, basis)


func _oven() -> void:
	_base(height, METAL)
	for y in [0.53, 1.31]:
		_front(0, y, depth, half * 1.72, 0.59, DARK)
		_front(0, y, depth + 0.01, half * 1.58, 0.38, Color("99512e"))
		_box(0, y + 0.24, depth + 0.056, half * 1.31, 0.052, 0.071, PALE)


func _crate() -> void:
	_base(height, OAK)
	main.panel(_at(0, height * 0.5, depth), right * half, UP * height * 0.5, Batch.TIMBER)
	for s in [-1, 1]:
		_box(half * 0.76 * s, height * 0.5, 0, 0.069, height + 0.01, depth * 2 + 0.03, METAL)
