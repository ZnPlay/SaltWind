extends RefCounted

# Both sites use the existing, sun-baked market batch. Their tactile detail
# adds no new runtime materials, meshes, physics objects or transparent passes.
const Batch = preload("res://tools/art_batch.gd")
const IRON := Color("484e4c")
const SALT := Color("d4c5a8")
const RUST := Color("9b684b")
const BLUE := Color("416f7a")
const CLAY := Color("b45e3c")


static func terrace(mesh: Batch, t: MarketLayout.Feature) -> void:
	var mid := t.center()
	var north := mid.z < 40
	var dye := BLUE if north else CLAY
	var front := Vector3.BACK if north else Vector3.FORWARD
	var depth := float(t.rect.size.y)
	var half := 0.5 * t.deck().size.x
	var lip := mid + front * depth * 0.5
	var facing := Vector3.UP.cross(front)
	# A rough limestone loading dock, a worn painted edge and stone treads.
	mesh.face(lip - Vector3.UP * t.height * 0.5, facing * half, Vector3.UP * t.height * 0.5, SALT)
	for i in ceili(half):
		var x := (2.0 * i + 1) * half / ceili(half) - half
		mesh.panel(lip + facing * x - Vector3.UP * t.height * 0.5 + front * 0.004,
			facing * half / ceili(half), Vector3.UP * t.height * 0.5, Batch.BLOCK)
	for i in int(half):
		var cell := mid + Vector3.RIGHT * (2.0 * i + 1 - half)
		for j in 2:
			mesh.panel(cell + front * depth * (j - 0.5) * 0.5,
				Vector3.RIGHT, Vector3.FORWARD * depth * 0.25, Batch.QUARRY, Color("e5d7c5"))
	mesh.face(lip + front * 0.009 - Vector3.UP * 0.108, facing * half, Vector3.UP * 0.103, dye)
	mesh.face(lip - front * 0.061 + Vector3.UP * 0.003, Vector3.RIGHT * half, Vector3.FORWARD * 0.061, dye)
	for side: int in [-1, 1]:
		var edge := mid + Vector3.RIGHT * half * side
		var ramp := Vector3(t.run * side, -t.height, 0)
		var high := edge + front * depth * 0.5
		var low := high + ramp
		var base := high - Vector3.UP * t.height
		if front.z * side > 0.0:
			mesh.triangle(base, low, high, SALT)
		else:
			mesh.triangle(base, high, low, SALT)
		mesh.rail(high + front * 0.009, low + front * 0.009, front, 0.096, dye)
		for j in 2:
			var at := edge + ramp * (0.25 + j * 0.5)
			for k in 2:
				mesh.panel(at + front * depth * (k - 0.5) * 0.5, ramp * side * 0.25,
					Vector3.FORWARD * depth * 0.25, Batch.QUARRY, Color("e5d7c5"))
		for j in 12:
			var bar := edge + ramp * ((j + 0.5) / 12.0) + Vector3.UP * 0.004
			mesh.face(bar, ramp * (side * 0.004), Vector3.FORWARD * depth * 0.495, IRON)
			for k in [-1, 1]:
				mesh.face(bar + front * k * (0.5 * depth - 0.14) + Vector3.UP * 0.002,
					ramp * (side * 0.030), Vector3.FORWARD * 0.105, SALT if j % 2 else dye)


static func cover(mesh: Batch, c: MarketLayout.Feature, district: String) -> void:
	var top := c.center()
	var size := Vector3(c.rect.size.x, c.height, c.rect.size.y)
	var mid := top - Vector3.UP * c.height * 0.5
	var north := mid.z < 40
	var dye := BLUE if north else CLAY
	var tall := c.height > Tuning.STAND
	var stone := c.base > 0.0 or not north
	var cloth := district in [MarketLayout.LABELS.L, MarketLayout.LABELS.D]
	var salt := district == MarketLayout.LABELS.M
	# Solid backs, inset face panels and a cap flush with collision.
	mesh.box(mid, size - Vector3(0.026, 0.008, 0.026), IRON if not stone else RUST)
	mesh.panel(top, Vector3.RIGHT * size.x * 0.5, Vector3.FORWARD * size.z * 0.5,
		Batch.QUARRY if stone and not cloth else Batch.TIMBER, Color("ead6bd"))
	for i in 4:
		var b := Basis(Vector3.UP, i * PI * 0.5)
		var half := 0.5 * (size.x if i % 2 == 0 else size.z)
		var depth := 0.5 * (size.z if i % 2 == 0 else size.x)
		var face := mid + b.z * (depth - 0.011)
		if cloth:
			_fabric(mesh, face, b, half, c.height, north)
		elif salt:
			_salt_load(mesh, face, b, half, c.height)
		elif stone:
			_masonry(mesh, face, b, half, c.height, dye, tall)
		else:
			_transit(mesh, face, b, half, c.height, tall)
		if tall and not cloth and i % 2 == 1:
			var sign_at := face + b * Vector3(0, 0.23, 0.031)
			mesh.box(sign_at, Vector3(0.70, 0.623, 0.025), IRON, b)
			mesh.signboard(sign_at + b.z * 0.016, b.x * 0.328, b.y * 0.289, 10 if north else 11)
		mesh.face(face + b * Vector3(0, -c.height * 0.5 + 0.039, 0.014),
			b.x * half, b.y * 0.039, IRON)


# Different silhouettes in the same collision box would be misleading.
# Instead use contrasting cargo, straps and shop marks on the solid faces.
static func _fabric(mesh: Batch, p: Vector3, b: Basis, half: float, h: float, north: bool) -> void:
	var dyes := [Color("2e6274"), Color("638d94"), Color("d8ba7e")] if north else [
		Color("964333"), Color("c27836"), Color("e4b778")]
	mesh.panel(p, b.x * half, b.y * h * 0.5, Batch.TIMBER)
	var bolts := maxi(2, roundi(half * 3.0))
	var width := (half - 0.08) / bolts
	for j in bolts:
		var x := (2 * j + 1 - bolts) * width
		var length := h * (0.84 - (j * 3 % 5) * 0.043)
		var edge := p + b * Vector3(x, h * 0.5 - length, 0.006)
		var dye: Color = dyes[j % 3]
		mesh.panel(edge + b.y * length * 0.5, b.x * (width - 0.012), b.y * length * 0.5,
			Batch.GRIT, dye.lightened(0.12))
		for offset: float in [0.073, 0.135]:
			mesh.face(edge + b * Vector3(0, offset, 0.003), b.x * (width - 0.012), b.y * 0.014, SALT)
	for side in [-1, 1]:
		mesh.box(p + b * Vector3((half - 0.045) * side, 0, 0.004),
			Vector3(0.09, h, 0.02), IRON, b)
		mesh.panel(p + b * Vector3(0, side * (h * 0.5 - 0.055), 0.013),
			b.x * (half - 0.088), b.y * 0.055, Batch.TIMBER)
	if h > Tuning.STAND:
		mesh.signboard(p + b * Vector3(0, 0.34, 0.018), b.x * 0.72, b.y * 0.225, 9)


static func _salt_load(mesh: Batch, p: Vector3, b: Basis, half: float, h: float) -> void:
	var span := half * 2.0 / 3.0
	var rise := (h - 0.16) / 3.0
	for row in 3:
		for col in 3:
			var center := p + b * Vector3((col - 1) * span, 0.08 + (row - 1) * rise, 0.003)
			var crop := Rect2(col / 3.0, row / 3.0, 0.33, 0.33)
			mesh.panel(center, b.x * (span * 0.5 - 0.008), b.y * (rise * 0.5 - 0.01),
				Batch.CHALK, Color.WHITE, crop)
	mesh.panel(p + b * Vector3(0, -h * 0.5 + 0.08, 0.005), b.x * half, b.y * 0.08, Batch.TIMBER)
	for side in [-1, 1]:
		mesh.face(p + b * Vector3(side * half * 0.77, 0, 0.009), b.x * 0.036, b.y * h * 0.5, IRON)
	mesh.signboard(p + b * Vector3(0, 0.08, 0.011), b.x * 0.53, b.y * 0.166, 7)


static func _transit(mesh: Batch, p: Vector3, b: Basis, half: float, h: float, tall: bool) -> void:
	var levels := 2 if tall else 1
	for tier in levels:
		var unit := h / levels
		var mid := p + b.y * (unit * (tier + 0.5) - h * 0.5)
		mesh.panel(mid, b.x * half, b.y * unit * 0.5, Batch.BLUE if tier == 0 else Batch.TIMBER)
		for side in [-1, 1]:
			mesh.box(mid + b * Vector3((half - 0.056) * side, 0, 0.003),
				Vector3(0.112, unit, 0.016), BLUE, b)
			mesh.box(mid + b * Vector3(0, (unit - 0.099) * side * 0.5, 0.003),
				Vector3(half * 2 - 0.224, 0.099, 0.016), RUST, b)
			var end := b * Vector3((half - 0.135) * side, (unit * 0.5 - 0.135), 0)
			mesh.rail(mid + end + b.z * 0.005, mid - end + b.z * 0.005,
				b.z, 0.096, Color("9b8563") if tier == 0 else BLUE)
			for y in [-1, 1]:
				var pin := mid + b * Vector3((half - 0.056) * side, (unit * 0.5 - 0.070) * y, 0.014)
				mesh.face(pin, b.x * 0.020, b.y * 0.020, IRON)
	for side in [-1, 1]:
		mesh.face(p + b * Vector3(half * 0.63 * side, 0, 0.015), b.x * 0.029, b.y * h * 0.5, IRON)


static func _masonry(mesh: Batch, p: Vector3, b: Basis, half: float, h: float, dye: Color, tall: bool) -> void:
	mesh.panel(p, b.x * half, b.y * h * 0.5, Batch.BRICK if dye == CLAY else Batch.BLOCK,
		Color("ebb795") if dye == CLAY else Color.WHITE)
	mesh.box(p + b * Vector3(0, h * 0.5 - 0.081, 0), Vector3(half * 2, 0.16, 0.026), SALT, b)
	mesh.face(p + b * Vector3(0, h * 0.5 - 0.245, 0.004), b.x * half, b.y * 0.085, dye)
	for side in [-1, 1]:
		mesh.box(p + b * Vector3((half - 0.090) * side, -0.084, 0.003),
			Vector3(0.18, h - 0.168, 0.018), RUST, b)
	if tall:
		# Recessed firing vents and metal straps on the old kiln.
		var count := 2 if half < 1.25 else 3
		for i in count:
			var at := p + b * Vector3((i - (count - 1) * 0.5) * 0.72, -0.56, 0.006)
			mesh.face(at, b.x * 0.267, b.y * 0.224, IRON)
			mesh.panel(at + b.z * 0.003, b.x * 0.236, b.y * 0.201, Batch.SLATS)
		for y: float in [-0.23, 0.61]:
			mesh.face(p + b * Vector3(0, y, 0.015), b.x * half, b.y * 0.044, IRON)


# A shoulder-high service opening faces the courtyard. Its lintel and
# the far pier sit entirely above cover, so they add no nav obstacles.
static func arcade(mesh: Batch, layout: MarketLayout, id: String, solid: Callable) -> void:
	var pair: Array = layout.source.arcades[id]
	var counter := layout.cover[int(pair[0])]
	var pier := layout.cover[int(pair[1])]
	var north := id == "N"
	var dye := BLUE if north else CLAY
	var half_x: float = layout.rooms[id][2] * 0.5
	var half_z: float = layout.rooms[id][3] * 0.5
	var roof := layout.center(id) + Vector3.UP * 4.34
	# Two tiled planes with a real opening between them admit daylight.
	var run := half_x - 0.76
	for side: int in [-1, 1]:
		var mid := roof + Vector3.RIGHT * (half_x - run * 0.5) * side
		var extent := Vector3(run, 0.17, half_z * 2.0)
		solid.call(mid, extent)
		mesh.box(mid, extent, SALT.darkened(0.26))
		for i in 8:
			var rafter := mid + Vector3.BACK * half_z * ((i + 0.5) * 0.25 - 1.0)
			mesh.panel(rafter - Vector3.UP * 0.086, Vector3.RIGHT * run * 0.5,
				Vector3.BACK * half_z * 0.125, Batch.SLATS if north else Batch.TIMBER)
			mesh.box(rafter - Vector3.UP * 0.136, Vector3(run, 0.105, 0.085), IRON)
		for end: int in [-1, 1]:
			var trim := mid + Vector3.BACK * (half_z - 0.06) * end
			mesh.box(trim - Vector3.UP * 0.065, Vector3(run, 0.284, 0.13), dye)
		mesh.box(roof + Vector3(0.83 * side, -0.06, 0), Vector3(0.17, 0.31, half_z * 2.0), IRON)
	# Keep the same window silhouettes and shot blockers in all presets.
	var gap_top := 1.98 if north else 2.17
	var height := roof.y - gap_top
	var center := counter.center()
	center.y = gap_top + height * 0.5
	var size := Vector3(counter.rect.size.x, height, counter.rect.size.y)
	solid.call(center, size)
	mesh.box(center, size, SALT)
	for side: int in [-1, 1]:
		var normal := Vector3.RIGHT * side
		var across := Vector3.FORWARD * side
		var wall := center + normal * (size.x * 0.5 + 0.003)
		mesh.panel(wall, across * size.z * 0.5, Vector3.UP * height * 0.5, Batch.SHUTTER, dye.lightened(0.42))
		mesh.signboard(wall + normal * 0.012, across * 0.49, Vector3.UP * 0.43, 10 if north else 11)
		for end: int in [-1, 1]:
			mesh.box(wall + Vector3.BACK * end * (size.z * 0.5 - 0.068), Vector3(0.035, height, 0.136), IRON)
	mesh.box(center - Vector3.UP * (height * 0.5 - 0.07), Vector3(size.x + 0.04, 0.14, size.z + 0.04), dye)
	var post := pier.center()
	var rise := roof.y - post.y
	var pole := Vector3(0.42, rise, 0.42)
	post.y += rise * 0.5
	solid.call(post, pole)
	mesh.box(post, pole, IRON)
	for end: int in [-1, 1]:
		mesh.box(post + Vector3.UP * end * (rise * 0.5 - 0.17), Vector3(0.54, 0.25, 0.54), dye)
