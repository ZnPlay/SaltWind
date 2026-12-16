extends RefCounted

const HONEY := Color("eac08c")
const IVORY := Color("f0d6aa")
const CHALK := Color("f1e5c8")
const OCHRE := Color("ca7754")
const SALT := Color("ffefcd")
const TEAL := Color("007c85")
const LAKE := Color("2fb2be")
const INDIGO := Color("244b64")
const CLAY := Color("a44e38")
const WOOD := Color("6c422d")
const SHADE := Color("27202a")
const GOLD := Color("ffb64b")
const RUST := Color("d94a2c")
var shell := MeshBatch.new()
var props := MeshBatch.new()
var basin := MeshBatch.new()
var shades := MeshBatch.new()
var facades: Dictionary[Vector2i, MeshBatch] = {}
var fittings: Dictionary[Vector2i, MeshBatch] = {}
var details := MeshBatch.new()
var scattered := details
var skyline := MeshBatch.new()
var rng := RandomNumberGenerator.new()


func _init() -> void:
	rng.seed = 701


func stone_material(street := true) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://game/maps/limestone.gdshader")
	for kind in ["lime", "travertine"]:
		mat.set_shader_parameter(kind, load("res://assets/materials/" + kind + ".res"))
	mat.set_shader_parameter("street", street)
	return mat


func ground(rect: Rect2i) -> void:
	var a := Vector3(rect.position.x, 0, rect.position.y)
	var dx := Vector3.RIGHT * rect.size.x
	var dz := Vector3.BACK * rect.size.y
	shell.quad(a, a + dz, a + dz + dx, a + dx, Color("deb98e"))
	for i in floori(rect.get_area() * 0.26):
		var p := a + dx * rng.randf() + dz * rng.randf() + Vector3.UP * 0.004
		var u := Vector3.RIGHT.rotated(Vector3.UP, rng.randf() * PI) * rng.randf_range(0.012, 0.072)
		var v := u.rotated(Vector3.UP, 1.4)
		details.triangle(p - u, p + u, p + v, IVORY.lerp(HONEY, rng.randf()).darkened(0.13))


func facade(p: Vector3, normal: Vector3, width: float) -> void:
	# Keep adjacent shopfronts batched. Separate sectors let the renderer
	# discard the other side of town and omit tiny trim from low-quality shadows.
	var cell := Vector2i(floori(p.x / 20.0), floori(p.z / 20.0))
	if not facades.has(cell):
		facades[cell] = MeshBatch.new()
		fittings[cell] = MeshBatch.new()
	details = fittings[cell]
	var trim := facades[cell]
	var u := Vector3.UP.cross(normal)
	var basis := Basis(u, Vector3.UP, normal)
	var north := p.z < 30
	var south := p.z > 50
	var wall: Color = [HONEY, IVORY, CHALK][rng.randi_range(0, 2)]
	var accent := CLAY if south else (TEAL if north else WOOD)
	if not south and not north and int(p.x + p.z) % 3 == 0:
		accent = INDIGO
	if south and rng.randf() > 0.32:
		wall = OCHRE.lightened(0.22)
	var a := p - u * width * 0.5
	var b := p + u * width * 0.5
	shell.quad(a, b, b + Vector3.UP * 5, a + Vector3.UP * 5, wall.darkened(0.13), wall)
	# Low, shaded plinths and a cornice separate the walkable silhouette from the skyline.
	trim.box(p + basis * Vector3(0, 0.221, -0.04), Vector3(width, 0.44, 0.15), wall.darkened(0.25), basis)
	trim.box(p + basis * Vector3(0, 0.46, 0), Vector3(width, 0.048, 0.084), accent, basis)
	trim.box(p + basis * Vector3(0, 4.88, -0.16), Vector3(width + 0.12, 0.23, 0.62), wall, basis)
	trim.box(p + basis * Vector3(0, 4.687, 0.0), Vector3(width, 0.075, 0.16), wall.darkened(0.27), basis)
	var bays := maxi(1, floori(width / 3.85))
	var step := width / bays
	var facade_kind := rng.randi_range(0, 3)
	for i in bays:
		var mid := a + u * (step * (i + 0.5))
		var pattern := posmod(int(mid.x * 81 + mid.z * 23), 7)
		# Hand-set bands of turquoise, amber or terracotta mark each district.
		if step > 2.2 and (pattern % 2 == 0 or north):
			_frieze(trim, mid, basis, step - 0.05, accent if accent != WOOD else TEAL)
		if step > 3.2 and pattern in [2, 3, 5]:
			_pilaster(trim, mid - u * (step * 0.5 - 0.22), basis, wall, accent)
		if step >= 3.0:
			if (i + facade_kind) % 3 == 0:
				_door(trim, mid, basis, accent, wall)
			else:
				_window(trim, mid, basis, accent, wall)
			if step >= 3.7 and pattern in [2, 6]:
				_lantern(trim, mid + basis * Vector3(1.26, 2.64, 0.09), basis)
			if step >= 4.0 and pattern == 1:
				_hanging_rug(trim, mid - u * 1.37, basis, accent)
			if i > 0:
				var rib := mid - u * step * 0.5 + Vector3.UP * 2.44
				trim.box(rib, Vector3(0.22, 4.58, 0.172), wall.darkened(0.1), basis)
			if i % 2 == 0:
				_awning(mid, basis, minf(4.1, step - 0.3),
					[RUST, TEAL, Color("d79243"), INDIGO][(i + facade_kind) % 4])
		if step > 1.9:
			trim.box(mid + basis * Vector3(0, 3.97, 0), Vector3(0.70, 0.80, 0.1), wall.darkened(0.28), basis)
			trim.box(mid + basis * Vector3(0, 3.97, 0.052), Vector3(0.51, 0.62, 0.05), SHADE, basis)
			for slat in 3:
				details.box(mid + basis * Vector3(0.156 * (slat - 1), 3.97, 0.08),
					Vector3(0.035, 0.63, 0.045), WOOD, basis)
			trim.box(mid + basis * Vector3(0, 3.56, 0.01), Vector3(0.95, 0.12, 0.31), wall, basis)
		if step > 3.4 and rng.randf() < 0.61:
			_rooftop(mid - normal * 1.9, basis, step, wall, accent)
	for i in floori(width / 1.5):
		var c := a + u * (0.64 + 1.5 * i) + Vector3.UP * 4.54
		details.box(c, Vector3(0.148, 0.131, 0.51), WOOD, basis)
	# A broad contact shade fades into the ground without requiring SSAO.
	var base := Vector3.UP * 0.009
	var reach := normal * 0.21
	shell.quad(b + base, a + base, a + base + reach, b + base + reach,
		Color("967153"), Color("deb98e"))


func _door(trim: MeshBatch, p: Vector3, b: Basis, accent: Color, wall: Color) -> void:
	var mid := p + Vector3.UP * 1.62
	var wood := WOOD if rng.randf() < 0.55 else accent.darkened(0.12)
	trim.box(p + b * Vector3(0, 0.812, 0.046), Vector3(1.94, 1.624, 0.056), SHADE, b)
	for side in [-1, 1]:
		trim.box(p + b * Vector3(side * 0.476, 0.816, 0.078), Vector3(0.915, 1.626, 0.025), wood, b)
		trim.box(p + b * Vector3(side * 1.08, 0.815, 0.057), Vector3(0.235, 1.63, 0.11), wall, b)
		for plank in 5:
			var x: float = side * (0.101 + 0.188 * plank)
			var dye := wood.lerp(HONEY, 0.047 * (plank % 3))
			details.face(p + b * Vector3(x, 0.815, 0.094), b.x * 0.089, b.y * 0.8, dye)
			details.face(p + b * Vector3(x - 0.09, 0.815, 0.094), b.x * 0.006, b.y * 0.8, SHADE)
			for h in [0.306, 1.40]:
				details.face(p + b * Vector3(x, h, 0.117), b.x * 0.015, b.y * 0.014, GOLD)
		for h in [0.3, 1.4]:
			trim.box(p + b * Vector3(side * 0.48, h, 0.088), Vector3(0.84, 0.093, 0.045), SHADE, b)
		details.box(p + b * Vector3(side * 0.128, 0.92, 0.11), Vector3(0.086, 0.151, 0.041), GOLD, b)
	for i in 10:
		var u := Vector3(cos(PI * i / 10.0), 1.285 * sin(PI * i / 10.0), 0)
		var v := Vector3(cos(PI * (i + 1) / 10.0), 1.285 * sin(PI * (i + 1) / 10.0), 0)
		var rim := mid + b.z * 0.11
		trim.quad(rim + b * u * 0.945, rim + b * u * 1.20, rim + b * v * 1.20,
			rim + b * v * 0.945, wall if i % 2 == 0 else wall.darkened(0.18))
		var arch := rim + b.z * 0.008
		trim.quad(arch + b * u * 0.921, arch + b * u * 0.964, arch + b * v * 0.964,
			arch + b * v * 0.921, GOLD if i % 3 == 1 else SHADE)
		var key := arch + b * ((u + v) * 0.54) + b.z * 0.003
		var knot := b * Basis(Vector3.BACK, PI / 4.0 + (i + 0.5) * PI / 10.0)
		details.face(key, knot.x * 0.061, knot.y * 0.061, TEAL if accent == WOOD else accent)
		var inner := mid + b.z * 0.076
		trim.triangle(inner, inner + b * u * 0.97, inner + b * v * 0.97, wood)
	for side in [-1.0, 1.0]:
		var post := p + b * Vector3(side * 1.08, 0.0, 0.095)
		trim.box(post + b.y * 0.21, Vector3(0.32, 0.42, 0.114), wall.darkened(0.24), b)
		trim.box(post + b.y * 1.604, Vector3(0.356, 0.118, 0.116), wall, b)
		details.face(post + b.y * 1.49 + b.z * 0.042, 0.123 * b.x, 0.018 * b.y, GOLD)
		var hilt := p + b * Vector3(0.15 * side, 0.94, 0.151)
		for i in 8:
			var a := b * Basis(Vector3.BACK, TAU * i / 8.0)
			details.face(hilt + a.y * 0.074, a.x * 0.036, a.y * 0.013, GOLD)
	var glass := mid + b.y * 0.22 + b.z * 0.112
	for i in 12:
		var arc := b * Basis(Vector3.BACK, i * TAU / 12.0)
		var tip := glass + arc.y * (0.58 if i % 2 == 0 else 0.42)
		details.triangle(glass - arc.x * 0.108, glass + arc.x * 0.108, tip,
			GOLD if i % 2 == 0 else IVORY)
	trim.box(mid + b.z * 0.096, Vector3(1.93, 0.072, 0.036), SHADE, b)


func _window(trim: MeshBatch, p: Vector3, b: Basis, accent: Color, wall: Color) -> void:
	trim.box(p + b * Vector3(0, 1.73, 0.023), Vector3(1.55, 1.40, 0.056), wall.darkened(0.22), b)
	trim.box(p + b * Vector3(0, 1.73, 0.055), Vector3(1.37, 1.22, 0.05), SHADE, b)
	for i in [-1, 1]:
		trim.box(p + b * Vector3(0.36 * i, 1.73, 0.087), Vector3(0.627, 1.16, 0.028), accent, b)
		for x in [-0.273, 0.273]:
			trim.face(p + b * Vector3(0.36 * i + x, 1.73, 0.135), b.x * 0.031, b.y * 0.56, accent.lightened(0.12))
		for step in 5:
			details.box(p + b * Vector3(0.36 * i, 1.3 + 0.213 * step, 0.114),
				Vector3(0.53, 0.032, 0.043), accent.darkened(0.45), b)
	if posmod(int(p.x * 11.0 + p.z * 31.0), 3) == 1:
		_planter(trim, p + b * Vector3(-0.17, 1.09, 0.118), b)
	trim.box(p + b * Vector3(0, 1.04, 0), Vector3(1.847, 0.105, 0.259), wall, b)


func _awning(p: Vector3, b: Basis, width: float, dye: Color) -> void:
	for side in [-1, 1]:
		var point: Vector3 = p + b.x * (width * 0.446 * side)
		var arm := b * Basis(Vector3.RIGHT, -0.36)
		shades.box(point + b * Vector3(0, 3.176, 0.68), Vector3(0.061, 0.073, 1.45), WOOD,
			b * Basis(Vector3.RIGHT, 0.36))
		shades.box(point + b * Vector3(0, 2.725, 0.65), Vector3(0.052, 0.07, 1.42), WOOD, arm)
	var start := p + b * Vector3(-width * 0.5, 3.47, 0.1)
	var step := b.x * width / 9
	var overhang := b * Vector3(0, -0.51, 1.275)
	shades.box(p + b * Vector3(0, 2.99, 1.328), Vector3(width + 0.32, 0.065, 0.08), WOOD, b)
	for i in 9:
		var a := start + step * i
		var c := a + step
		var color := dye if i % 2 == 0 else dye.lerp(IVORY, 0.52)
		shades.quad(a, c, c + overhang, a + overhang, color)
		shades.quad(c, a, a + overhang, c + overhang, color.darkened(0.17))
		var hem := Vector3.DOWN * (0.19 if i % 2 else 0.235)
		var lower := a + overhang + hem + b.z * 0.005
		shades.face(lower + step * 0.5 + b.y * 0.041, step * 0.498, b.y * 0.014, GOLD)
		var middle := lower + step * 0.5 + b.y * 0.12
		var seal := b * Basis(Vector3.BACK, PI * 0.25)
		details.face(middle, seal.x * 0.036, seal.y * 0.036, CHALK)
		shades.quad(a + overhang + hem, c + overhang + hem, c + overhang, a + overhang, color)
		details.triangle(a + overhang + hem, a + overhang + hem + step * 0.5 + Vector3.DOWN * 0.055,
			c + overhang + hem, SALT)


func _rooftop(p: Vector3, b: Basis, span: float, wall: Color, trim: Color) -> void:
	var h := rng.randf_range(1.25, 3.65)
	p += b.x * sin(p.x * 42.0 + p.z) * 0.028 - b.z * cos(p.z * 33.0 + p.x) * 0.04
	skyline.box(p + Vector3.UP * (4.78 + h / 2), Vector3(span - 0.07, h, 3.3), wall.darkened(0.09), b)
	skyline.box(p + Vector3.UP * (4.74 + h), Vector3(span + 0.21, 0.23, 3.5), wall, b)
	var roof := p + Vector3.UP * (4.86 + h)
	var style := posmod(int(p.x * 17 + p.z * 7), 5)
	if style == 1 or style == 3:
		var blocks := floori(span / 0.76)
		for i in blocks:
			var x := span * ((i + 0.5) / blocks - 0.5)
			skyline.box(roof + b * Vector3(x, 0.194, 1.38), Vector3(0.42, 0.41, 0.3), wall, b)
			skyline.box(roof + b * Vector3(x, 0.418, 1.38), Vector3(0.3, 0.09, 0.32), wall.lightened(0.16), b)
	elif style == 0:
		var flue := roof + b.x * span * 0.273
		skyline.box(flue + b.y * 0.506, Vector3(0.73, 1.08, 0.74), wall, b)
		skyline.box(flue + b.y * 1.02, Vector3(0.8, 0.12, 0.8), trim, b)
		skyline.column(flue + b.y * 1.32, 0.62, 0.31, 0.22, CLAY, 8)
	for signum: float in [-1, 1]:
		var side := b * Basis(Vector3.UP, PI * 0.5 * signum)
		var edge := roof + side.z * (span * 0.5 - 0.021)
		skyline.face(edge - side.y * 0.362, side.x * 1.61, side.y * 0.048, trim)
		for x in [-0.74, 0.0, 0.74]:
			var window: Vector3 = edge + side.x * x - side.y * 0.964
			skyline.face(window, side.x * 0.178, side.y * 0.292, wall.darkened(0.34))
			skyline.face(window + side.z * 0.009, side.x * 0.127, side.y * 0.218, SHADE)
	for side in [-1, 1]:
		skyline.box(p + b * Vector3(side * 0.64, 4.12 + h, 1.66), Vector3(0.45, 0.67, 0.09), trim, b)


func well(p: Vector3, size: Vector2) -> void:
	# Square 6 x 6 base. The circular basin is inset into its top.
	basin.box(p + Vector3.UP * 1.2, Vector3(size.x - 0.12, 2.38, size.y - 0.12), CHALK)
	basin.box(p + Vector3.UP * 0.17, Vector3(size.x, 0.34, size.y), HONEY)
	basin.box(p + Vector3.UP * 2.33, Vector3(size.x, 0.26, size.y), SALT)
	basin.column(p + Vector3.UP * 2.47, 0.06, 2.83, 2.83, TEAL, 28)
	basin.column(p + Vector3.UP * 2.495, 0.025, 2.51, 2.51, INDIGO, 28)
	for side in 4:
		var b := Basis(Vector3.UP, side * PI / 2.0)
		var u := b.x
		var v := b.z
		var start := p + v * 2.962
		for h in [0.365, 0.616, 1.902, 2.184]:
			basin.face(start + v * 0.035 + Vector3.UP * h, u * 2.985, Vector3.UP * 0.022, GOLD)
		for j in 19:
			var center := start + u * (j - 9) * 0.304 + v * 0.033
			basin.face(center + Vector3.UP * 0.506, u * 0.121, Vector3.UP * 0.048, INDIGO)
			basin.face(center + Vector3.UP * 2.056, u * 0.1, Vector3.UP * 0.052, LAKE)
		basin.box(start + Vector3.UP * 0.503, Vector3(5.96, 0.175, 0.059), TEAL, b)
		basin.box(start + Vector3.UP * 2.06, Vector3(5.96, 0.22, 0.059), TEAL, b)
		for i in 5:
			var point := start + u * ((i - 2) * 1.1) + Vector3.UP * 1.265
			var tilt := b * Basis(Vector3.BACK, PI / 4.0)
			basin.box(point, Vector3(0.721, 0.721, 0.025), HONEY.darkened(0.21), tilt)
			basin.box(point + v * 0.018, Vector3(0.574, 0.574, 0.026), TEAL, tilt)
			basin.box(point + v * 0.032, Vector3(0.336, 0.336, 0.022), SALT, b)
			for petal in 8:
				var axis := b * Basis(Vector3.BACK, TAU * petal / 8.0)
				var tile := point + v * 0.050
				basin.quad(tile + axis.x * 0.046, tile + axis.y * 0.145, tile - axis.x * 0.046,
					tile - axis.y * 0.022, INDIGO if petal % 2 else TEAL)
				basin.triangle(tile + axis.y * 0.223 - axis.x * 0.046,
					tile + axis.y * 0.223 + axis.x * 0.046, tile + axis.y * 0.318, SALT)
			basin.face(point + v * 0.055, tilt.x * 0.043, tilt.y * 0.043, GOLD)
			for z in 4:
				var face := tilt.rotated(v, PI * z / 2.0)
				details.box(point + v * 0.042 + face.x * 0.207, Vector3(0.153, 0.102, 0.01), SALT, face)
		for i in 20:
			details.box(start + u * (i - 9.5) * 0.29 + Vector3.UP * 2.06 + v * 0.033,
				Vector3(0.101, 0.101, 0.01), SALT, b * Basis(Vector3.BACK, PI / 4))


func landmarks(data: MarketLayout) -> void:
	# The smaller two lookout towers are on the closed islands around the court.
	_lookout(Vector3(70.1, 0, 33.45), 11.7, HONEY, CLAY)
	_lookout(Vector3(39.38, 0, 47.12), 12.5, CHALK, INDIGO)
	for point: Vector3 in [Vector3(48, 4.03, 29.68), Vector3(59, 4.05, 50.64),
			Vector3(67.5, 4.1, 34.7), Vector3(41.5, 4.26, 47), Vector3(19.2, 4.16, 35.64),
			Vector3(92.6, 4.45, 44.46), Vector3(63.1, 4.42, 4.6), Vector3(70.7, 4.5, 74.2)]:
		_palm(point)
	_bunting(Vector3(45.4, 6.72, 30.65), Vector3(46.98, 6.12, 49.32))
	_bunting(Vector3(62.3, 6.3, 30.56), Vector3(64.16, 6.7, 49.1))
	var north: Vector3 = data.center("A") - Vector3.BACK * (data.rooms.A[3] * 0.5 + 3.7)
	_tower(north)
	var south: Vector3 = data.center("B") + Vector3.BACK * (data.rooms.B[3] * 0.5 + 3.2)
	for i in [-1, 0, 1]:
		var base: Vector3 = south + Vector3.RIGHT * 5.1 * i
		var height := 8.1 if i == 0 else 6.6
		skyline.column(base + Vector3.UP * ((height + 2.0) / 2), height - 2.0, 3.1, 1.42, CLAY, 12)
		skyline.column(base + Vector3.UP * height, 0.4, 1.73, 1.71, OCHRE, 12)
		skyline.column(base + Vector3.UP * (height + 1.26), 2.2, 1.04, 0.89, OCHRE, 12)
		skyline.column(base + Vector3.UP * (height + 2.38), 0.35, 1.06, 1.06, CLAY, 12)
		for band in [0.60, 0.86, 1.72, 1.96]:
			var rad: float = 1.09 - band * 0.066
			skyline.column(base + Vector3.UP * (height + band), 0.087, rad, rad, IVORY, 12)
		for i2 in 12:
			var facing := Basis(Vector3.UP, TAU * (i2 + 0.5) / 12.0)
			var point := base + facing * Vector3(0, height + 1.31, 0.976)
			skyline.face(point, facing.x * 0.14, facing.y * 0.261, SHADE)
	for id: String in ["T", "CT", "NW", "NE", "SW", "SE", "A", "B", "W", "E"]:
		var color := TEAL if id in ["CT","NE","E","A","SE"] else RUST
		var point := data.center(id)
		var half := Vector2(data.rooms[id][2], data.rooms[id][3]) * 0.5
		_festival_line(point + Vector3(0, 4.97, -half.y * 0.57), half.x * 2.0, color)
		if id in ["CT", "T", "NW", "NE", "SW", "SE"]:
			_festival_line(point + Vector3(0, 4.74, half.y * 0.63), half.x * 2.0, color)
			var dx := -half.x - 1.5 if point.x < data.size.x * 0.5 else half.x + 1.5
			_palm(point + Vector3(dx, 4.3, half.y * 0.56))
			_palm(point + Vector3(dx, 4.7, -half.y * 0.38))
	for i in 27:
		var angle := TAU * i / 27.0
		var center := Vector3(data.size.x * 0.5, 0, data.size.y * 0.5)
		var base := center + Vector3(cos(angle), 0, sin(angle)) * 96.0
		var h := rng.randf_range(9, 22)
		skyline.column(base, h * 2.0, 27.0, rng.randf_range(2.0, 9.0), Color("c79076"), 7)


func _tower(base: Vector3) -> void:
	skyline.column(base + Vector3.UP * 6.5, 9.0, 3.27, 2.21, CHALK, 24)
	for i in 6:
		var h := 8.8 + i * 0.23
		var r := 2.36 + (10.0 - h) * 0.12
		skyline.column(base + Vector3.UP * h, 0.24, r, r - 0.015, TEAL if i % 2 else LAKE, 24)
	skyline.column(base + Vector3.UP * 10.7, 0.56, 2.33, 2.86, IVORY, 24)
	skyline.column(base + Vector3.UP * 12.17, 2.58, 1.97, 1.97, INDIGO, 20)
	for i in 12:
		var b := Basis(Vector3.UP, i * TAU / 12.0)
		skyline.column(base + b * Vector3(0, 12.19, 2.32), 2.55, 0.22, 0.195, SALT, 8)
		skyline.box(base + b * Vector3(0, 13.27, 2.32), Vector3(0.68, 0.45, 0.53), IVORY, b)
	skyline.column(base + Vector3.UP * 13.56, 0.41, 2.69, 2.97, SALT, 28)
	skyline.column(base + Vector3.UP * 13.82, 0.13, 2.96, 2.96, GOLD, 28)
	var heights := [13.86, 14.63, 15.57, 16.55, 17.31, 18.16]
	var radii := [2.67, 2.87, 2.59, 1.89, 0.88, 0.08]
	for i in 24:
		var u := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 24.0)
		var v := Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + 1) / 24.0)
		var dye := LAKE if i % 2 else TEAL.lightened(0.06)
		for j in 5:
			var a: Vector3 = base + Vector3.UP * heights[j]
			var b: Vector3 = base + Vector3.UP * heights[j + 1]
			skyline.quad(a + u * radii[j], a + v * radii[j], b + v * radii[j + 1], b + u * radii[j + 1], dye)
	skyline.column(base + Vector3.UP * 18.7, 1.65, 0.105, 0.017, GOLD, 8)
	for i in 12:
		var axis := Basis(Vector3.UP, TAU * i / 12.0)
		var line := base + axis * Vector3(0, 14.04, 2.732)
		skyline.face(line, axis.x * 0.086, axis.y * 0.12, GOLD)
	for i in 2:
		var p := base + Vector3.UP * (18.12 + i * 0.59)
		var r := 0.37 - i * 0.126
		skyline.column(p, r, r, r * 0.48, GOLD, 8)
		skyline.column(p - Vector3.UP * r, r, r * 0.36, r, GOLD, 8)


func _festival_line(mid: Vector3, width: float, dye: Color) -> void:
	var count := ceili(width / 0.88)
	for i in count:
		var f := float(i) / count
		var g := float(i + 1) / count
		var a := mid + Vector3(width * (f - 0.5), -0.72 * sin(f * PI), 0)
		var b := mid + Vector3(width * (g - 0.5), -0.72 * sin(g * PI), 0)
		var c := a.lerp(b, 0.5) + Vector3(0.11, -rng.randf_range(0.36, 0.67), 0.13)
		var cloth: Color = [dye, GOLD, dye, SALT][i % 4]
		props.triangle(a, b, c, cloth)
		props.triangle(b, a, c, cloth)
		props.box(a.lerp(b, 0.5), Vector3(a.distance_to(b), 0.028, 0.028), WOOD,
			Basis(Vector3.BACK, atan2(b.y - a.y, b.x - a.x)))


func _palm(p: Vector3) -> void:
	var height := rng.randf_range(4.8, 6.2)
	skyline.column(p + Vector3.UP * height / 2, height, 0.276, 0.143, WOOD, 7)
	var crown := p + Vector3.UP * height
	for i in 14:
		var u := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var v := u.cross(Vector3.UP)
		var h := rng.randf_range(0.43, 1.31)
		var length := rng.randf_range(2.33, 3.66)
		var tint := Color("256c61").lerp(Color("8ba543"), rng.randf())
		var droop := rng.randf_range(0.36, 1.51)
		var tip := crown
		for j in 5:
			var t := (j + 1) * 0.2
			var bend := h * (1.0 - pow(1.0 - t * 2.0, 2.0)) - droop * t
			var next := crown + u * length * t + Vector3.UP * bend
			for side: float in [-1, 1]:
				var mid := tip.lerp(next, 0.66)
				var width := side * 0.39 * sin(PI * (t - 0.1))
				var leaf := v * width + u * 0.186 - Vector3.UP * 0.37
				var edge := mid + leaf
				var color := tint if side > 0.0 else tint.lightened(0.087)
				skyline.quad(tip, next, edge + u * 0.206, edge - u * 0.145, color)
				skyline.quad(tip, edge - u * 0.145, edge + u * 0.206, next, color)
			tip = next


func _lookout(p: Vector3, height: float, stone: Color, color: Color) -> void:
	var top := p + Vector3.UP * height
	skyline.column(p + Vector3.UP * height * 0.5, height, 1.768, 1.262, stone, 8)
	for y in [-3.742, -2.04, -1.86, 0.0]:
		var r: float = 1.43 - 0.061 * y
		skyline.column(top + Vector3.UP * y, 0.139, r, r + 0.026, color if y == -1.86 else IVORY, 8)
	for i in 8:
		var b := Basis(Vector3.UP, TAU * (i + 0.5) / 8.0)
		var edge := top + b * Vector3(0, -0.956, 1.247)
		skyline.face(edge, b.x * 0.336, b.y * 0.697, color)
		skyline.face(edge + b.z * 0.01, b.x * 0.255, b.y * 0.62, SHADE)
		skyline.face(edge + b.z * 0.023, b.x * 0.026, b.y * 0.62, stone)
		var tooth := top + b * Vector3(0, 0.306, 1.22)
		skyline.box(tooth, Vector3(0.46, 0.56, 0.224), stone, b)
	skyline.column(top + Vector3.UP * 0.378, 0.63, 1.04, 0.876, color, 12)
	skyline.column(top + Vector3.UP * 0.888, 0.45, 0.91, 0.48, color.lightened(0.08), 12)
	skyline.column(top + Vector3.UP * 1.272, 0.35, 0.52, 0.081, color, 12)
	skyline.column(top + Vector3.UP * 1.764, 1.24, 0.069, 0.02, GOLD, 6)


func _bunting(start: Vector3, end: Vector3) -> void:
	for post: Vector3 in [start, end]:
		var height := post.y - 3.95
		props.column(post - Vector3.UP * (height * 0.5), height + 0.36, 0.084, 0.065, WOOD, 6)
		props.column(post + Vector3.UP * 0.18, 0.24, 0.121, 0.038, GOLD, 6)
	var a := start
	var span := end - start
	for i in 22:
		var t := (i + 1) / 22.0
		var b := start + span * t - Vector3.UP * (1.39 * sin(t * PI))
		var tip := a.lerp(b, 0.62) + Vector3(0.156, -rng.randf_range(0.368, 0.62), 0.116)
		var dye: Color = [RUST, GOLD, CHALK, TEAL, TEAL, GOLD, CHALK][i % 7]
		props.triangle(a, b, tip, dye)
		props.triangle(b, a, tip, dye)
		var forward := (b - a).normalized()
		var right := Vector3.UP.cross(forward).normalized()
		var basis := Basis(right, forward.cross(right), forward)
		props.box(a.lerp(b, 0.5), Vector3(0.026, 0.027, a.distance_to(b)), SHADE, basis)
		a = b


func _pilaster(trim: MeshBatch, point: Vector3, b: Basis, wall: Color, accent: Color) -> void:
	trim.column(point + b.y * 1.83, 2.98, 0.155, 0.123, wall, 8, b)
	for h: float in [0.36, 3.21, 3.36]:
		trim.box(point + b.y * h, Vector3(0.365, 0.144, 0.353), wall.darkened(0.18), b)
		details.box(point + b.y * (h + 0.076), Vector3(0.376, 0.045, 0.36), accent, b)


func _frieze(trim: MeshBatch, p: Vector3, b: Basis, span: float, hue: Color) -> void:
	var line := p + b * Vector3(0, 4.491, 0.049)
	trim.face(line, b.x * (span * 0.5), b.y * 0.089, hue)
	details.face(line - b.y * 0.088 + b.z * 0.01, b.x * (span * 0.5), b.y * 0.011, GOLD)
	var count := floori(span / 0.32)
	for i in count:
		var axis := b * Basis(Vector3.BACK, PI * 0.25)
		var anchor := line + b.z * 0.004 + b.x * (span * ((i + 0.5) / count - 0.5))
		details.face(anchor, axis.x * 0.059, axis.y * 0.059, CHALK if i % 3 else GOLD)


func _lantern(trim: MeshBatch, p: Vector3, b: Basis) -> void:
	trim.box(p + b.z * 0.184, Vector3(0.058, 0.045, 0.556), SHADE, b)
	var hang := p + b.z * 0.388
	trim.column(hang - b.y * 0.097, 0.205, 0.015, 0.015, WOOD, 5)
	trim.column(hang - b.y * 0.216, 0.114, 0.136, 0.042, SHADE, 6)
	trim.column(hang - b.y * 0.359, 0.208, 0.094, 0.125, GOLD, 6)
	trim.column(hang - b.y * 0.493, 0.086, 0.043, 0.121, WOOD, 6)
	details.column(hang - b.y * 0.557, 0.074, 0.01, 0.036, GOLD, 6)
	for i in 6:
		var post := b.z.rotated(Vector3.UP, TAU * i / 6.0) * 0.11
		details.column(hang - b.y * 0.366 + post, 0.226, 0.011, 0.013, WOOD, 4)


func _planter(trim: MeshBatch, p: Vector3, b: Basis) -> void:
	var pot := p + b.y * 0.135
	trim.column(pot, 0.27, 0.112, 0.173, OCHRE, 9)
	trim.column(pot + b.y * 0.1, 0.065, 0.181, 0.182, CLAY, 9)
	var center := pot + b.y * 0.137
	for i in 9:
		var u := b.x.rotated(b.y, i * 2.38)
		var v := b.y.cross(u)
		var mid := center + u * 0.115 + b.y * 0.151
		var tip := center + u * 0.208 + b.y * (0.17 + 0.12 * sin(float(i)))
		var color := Color("34654d").lerp(Color("99ae46"), 0.5 + sin(1.13 * i) * 0.48)
		trim.quad(center, mid + v * 0.046, tip, mid - v * 0.043, color)
		trim.quad(center, mid - v * 0.043, tip, mid + v * 0.046, color.darkened(0.14))


func _hanging_rug(trim: MeshBatch, p: Vector3, b: Basis, accent: Color) -> void:
	var anchor := p + b * Vector3(0, 1.745, 0.107)
	var color := TEAL if accent == WOOD else RUST
	trim.box(anchor + b.y * 0.998, Vector3(0.823, 0.05, 0.10), WOOD, b)
	trim.face(anchor, b.x * 0.322, b.y * 0.993, color.darkened(0.14))
	for side in [-1, 1]:
		trim.face(anchor + b.x * side * 0.282 + b.z * 0.005, b.x * 0.013, b.y * 0.98, SALT)
		for h in [0.878, 0.798]:
			details.face(anchor + b.y * h * side + b.z * 0.008, b.x * 0.316, b.y * 0.02, GOLD)
	var tilt := b * Basis(Vector3.BACK, PI / 4.0)
	for step in 3:
		var center := anchor + b.y * (step - 1) * 0.46 + b.z * 0.007
		trim.face(center, tilt.x * 0.171, tilt.y * 0.171, GOLD)
		trim.face(center + b.z * 0.004, tilt.x * 0.131, tilt.y * 0.131, INDIGO)
		details.face(center + b.z * 0.008, b.x * 0.086, b.y * 0.086, SALT)
	for i in 8:
		var u := anchor - b.y * 0.993 + b.x * (i * 0.084 - 0.287)
		details.triangle(u - b.x * 0.037, u - b.y * 0.095, u + b.x * 0.037, SALT)
