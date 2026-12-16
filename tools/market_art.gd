extends RefCounted

const HONEY := Color("eac08c")
const IVORY := Color("f0d6aa")
const CHALK := Color("f1e5c8")
const OCHRE := Color("ca7754")
const SALT := Color("ffefcd")
const TEAL := Color("167d86")
const LAKE := Color("2fb2be")
const INDIGO := Color("244b64")
const CLAY := Color("a44e38")
const WOOD := Color("6c422d")
const SHADE := Color("3b3438")
const GOLD := Color("ffb64b")
const RUST := Color("d94a2c")
var shell := MeshBatch.new()
var props := MeshBatch.new()
var facades: Dictionary[Vector2i, MeshBatch] = {}
var details := MeshBatch.new()
var skyline := MeshBatch.new()
var rng := RandomNumberGenerator.new()


func _init() -> void:
	rng.seed = 701


func stone_material() -> ShaderMaterial:
	var noise := FastNoiseLite.new()
	noise.seed = 188
	noise.frequency = 0.075
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.fractal_octaves = 4
	var image := noise.get_seamless_image(256, 256)
	image.generate_mipmaps()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://game/maps/limestone.gdshader")
	mat.set_shader_parameter("grain", ImageTexture.create_from_image(image))
	return mat


func ground(rect: Rect2i) -> void:
	var a := Vector3(rect.position.x, 0, rect.position.y)
	var dx := Vector3.RIGHT * rect.size.x
	var dz := Vector3.BACK * rect.size.y
	shell.quad(a, a + dz, a + dz + dx, a + dx, Color("dbb785"))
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
	var trim := facades[cell]
	var u := Vector3.UP.cross(normal)
	var basis := Basis(u, Vector3.UP, normal)
	var north := p.z < 30
	var south := p.z > 50
	var wall: Color = [HONEY, IVORY, CHALK][rng.randi_range(0, 2)]
	var accent := CLAY if south else (TEAL if north else WOOD)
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
		if step >= 3.0:
			if (i + facade_kind) % 3 == 0:
				_door(trim, mid, basis, accent, wall)
			else:
				_window(trim, mid, basis, accent, wall)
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
		if step > 3.4 and rng.randf() < 0.5:
			_rooftop(mid - normal * 1.9, basis, step, wall, accent)
	for i in floori(width / 1.5):
		var c := a + u * (0.64 + 1.5 * i) + Vector3.UP * 4.54
		details.box(c, Vector3(0.148, 0.131, 0.51), WOOD, basis)
	# A broad contact shade fades into the ground without requiring SSAO.
	var base := Vector3.UP * 0.009
	var reach := normal * 0.21
	shell.quad(b + base, a + base, a + base + reach, b + base + reach,
		Color("967153"), Color("dbb785"))


func _door(trim: MeshBatch, p: Vector3, b: Basis, accent: Color, wall: Color) -> void:
	var mid := p + Vector3.UP * 1.62
	var wood := WOOD if rng.randf() < 0.55 else accent
	trim.box(p + b * Vector3(0, 0.812, 0.046), Vector3(1.94, 1.624, 0.056), SHADE, b)
	for side in [-1, 1]:
		trim.box(p + b * Vector3(side * 0.476, 0.816, 0.078), Vector3(0.915, 1.626, 0.025), wood, b)
		trim.box(p + b * Vector3(side * 1.08, 0.815, 0.057), Vector3(0.235, 1.63, 0.11), wall, b)
		for h in [0.3, 1.4]:
			trim.box(p + b * Vector3(side * 0.48, h, 0.088), Vector3(0.84, 0.093, 0.045), SHADE, b)
		details.box(p + b * Vector3(side * 0.128, 0.92, 0.11), Vector3(0.086, 0.151, 0.041), GOLD, b)
	for i in 10:
		var u := Vector3(cos(PI * i / 10.0), 1.285 * sin(PI * i / 10.0), 0)
		var v := Vector3(cos(PI * (i + 1) / 10.0), 1.285 * sin(PI * (i + 1) / 10.0), 0)
		var rim := mid + b.z * 0.11
		trim.quad(rim + b * u * 0.945, rim + b * u * 1.20, rim + b * v * 1.20,
			rim + b * v * 0.945, wall if i % 2 == 0 else wall.darkened(0.18))
		var inner := mid + b.z * 0.076
		trim.triangle(inner, inner + b * u * 0.97, inner + b * v * 0.97, wood)
	trim.box(mid + b.z * 0.096, Vector3(1.93, 0.072, 0.036), SHADE, b)


func _window(trim: MeshBatch, p: Vector3, b: Basis, accent: Color, wall: Color) -> void:
	trim.box(p + b * Vector3(0, 1.73, 0.023), Vector3(1.55, 1.40, 0.056), wall.darkened(0.22), b)
	trim.box(p + b * Vector3(0, 1.73, 0.055), Vector3(1.37, 1.22, 0.05), SHADE, b)
	for i in [-1, 1]:
		trim.box(p + b * Vector3(0.36 * i, 1.73, 0.087), Vector3(0.627, 1.16, 0.028), accent, b)
		for step in 5:
			details.box(p + b * Vector3(0.36 * i, 1.3 + 0.213 * step, 0.114),
				Vector3(0.53, 0.032, 0.043), accent.darkened(0.45), b)
	trim.box(p + b * Vector3(0, 1.04, 0), Vector3(1.847, 0.105, 0.259), wall, b)


func _awning(p: Vector3, b: Basis, width: float, dye: Color) -> void:
	var start := p + b * Vector3(-width * 0.5, 3.47, 0.1)
	var step := b.x * width / 9
	var overhang := b * Vector3(0, -0.51, 1.275)
	props.box(p + b * Vector3(0, 2.99, 1.328), Vector3(width + 0.32, 0.065, 0.08), WOOD, b)
	for i in 9:
		var a := start + step * i
		var c := a + step
		var color := dye if i % 3 else dye.lerp(IVORY, 0.42)
		props.quad(a, c, c + overhang, a + overhang, color)
		props.quad(c, a, a + overhang, c + overhang, color.darkened(0.17))
		var hem := Vector3.DOWN * (0.16 if i % 2 else 0.215)
		props.quad(a + overhang + hem, c + overhang + hem, c + overhang, a + overhang, color)
		details.triangle(a + overhang + hem, a + overhang + hem + step * 0.5 + Vector3.DOWN * 0.055,
			c + overhang + hem, SALT)


func _rooftop(p: Vector3, b: Basis, span: float, wall: Color, trim: Color) -> void:
	var h := rng.randf_range(1.25, 3.65)
	p += b.x * sin(p.x * 42.0 + p.z) * 0.028 - b.z * cos(p.z * 33.0 + p.x) * 0.04
	skyline.box(p + Vector3.UP * (4.78 + h / 2), Vector3(span - 0.07, h, 3.3), wall.darkened(0.09), b)
	skyline.box(p + Vector3.UP * (4.74 + h), Vector3(span + 0.21, 0.23, 3.5), wall, b)
	for side in [-1, 1]:
		skyline.box(p + b * Vector3(side * 0.64, 4.12 + h, 1.66), Vector3(0.45, 0.67, 0.09), trim, b)


func well(p: Vector3, size: Vector2) -> void:
	# Square 6 x 6 base. The circular basin is inset into its top.
	props.box(p + Vector3.UP * 1.2, Vector3(size.x - 0.12, 2.38, size.y - 0.12), CHALK)
	props.box(p + Vector3.UP * 0.17, Vector3(size.x, 0.34, size.y), HONEY)
	props.box(p + Vector3.UP * 2.33, Vector3(size.x, 0.26, size.y), SALT)
	props.column(p + Vector3.UP * 2.47, 0.06, 2.83, 2.83, TEAL, 28)
	props.column(p + Vector3.UP * 2.495, 0.025, 2.51, 2.51, INDIGO, 28)
	for side in 4:
		var b := Basis(Vector3.UP, side * PI / 2.0)
		var u := b.x
		var v := b.z
		var start := p + v * 2.962
		props.box(start + Vector3.UP * 0.503, Vector3(5.96, 0.175, 0.059), TEAL, b)
		props.box(start + Vector3.UP * 2.06, Vector3(5.96, 0.22, 0.059), TEAL, b)
		for i in 5:
			var point := start + u * ((i - 2) * 1.1) + Vector3.UP * 1.265
			var tilt := b * Basis(Vector3.BACK, PI / 4.0)
			props.box(point, Vector3(0.721, 0.721, 0.025), HONEY.darkened(0.21), tilt)
			props.box(point + v * 0.018, Vector3(0.574, 0.574, 0.026), TEAL, tilt)
			props.box(point + v * 0.032, Vector3(0.336, 0.336, 0.022), SALT, b)
			for z in 4:
				var face := tilt.rotated(v, PI * z / 2.0)
				details.box(point + v * 0.042 + face.x * 0.207, Vector3(0.153, 0.102, 0.01), SALT, face)
		for i in 20:
			details.box(start + u * (i - 9.5) * 0.29 + Vector3.UP * 2.06 + v * 0.033,
				Vector3(0.101, 0.101, 0.01), SALT, b * Basis(Vector3.BACK, PI / 4))


func landmarks(data: MarketLayout) -> void:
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
	var height := rng.randf_range(3.1, 6.1)
	skyline.column(p + Vector3.UP * height / 2, height, 0.29, 0.18, WOOD, 8)
	var crown := p + Vector3.UP * height
	for i in 12:
		var u := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var v := u.cross(Vector3.UP)
		var peak := crown + u * 1.4 + Vector3.UP * rng.randf_range(0.3, 1.3)
		var edge := crown + u * rng.randf_range(2.0, 3.2) + Vector3.DOWN * rng.randf_range(0.3, 1.0)
		var tint := Color("397066").lerp(Color("8a9b48"), rng.randf())
		for side in [-1, 1]:
			var border: Vector3 = peak + v * 0.44 * side + Vector3.DOWN * 0.21
			skyline.quad(crown, peak, edge, border, tint)
			skyline.quad(crown, border, edge, peak, tint)
