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


static func cover(mesh: Batch, c: MarketLayout.Feature) -> void:
	var top := c.center()
	var size := Vector3(c.rect.size.x, c.height, c.rect.size.y)
	var mid := top - Vector3.UP * c.height * 0.5
	var north := mid.z < 40
	var dye := BLUE if north else CLAY
	var tall := c.height > Tuning.STAND
	var stone := c.base > 0.0 or not north
	# Solid backs, inset face panels and a cap flush with collision.
	mesh.box(mid, size - Vector3(0.026, 0.008, 0.026), IRON if not stone else RUST)
	mesh.panel(top, Vector3.RIGHT * size.x * 0.5, Vector3.FORWARD * size.z * 0.5,
		Batch.QUARRY if stone else Batch.TIMBER, Color("ead6bd"))
	for i in 4:
		var b := Basis(Vector3.UP, i * PI * 0.5)
		var half := 0.5 * (size.x if i % 2 == 0 else size.z)
		var depth := 0.5 * (size.z if i % 2 == 0 else size.x)
		var face := mid + b.z * (depth - 0.011)
		if stone:
			_masonry(mesh, face, b, half, c.height, dye, tall)
		else:
			_transit(mesh, face, b, half, c.height, tall)
		if tall and i % 2 == 1:
			var sign_at := face + b * Vector3(0, 0.23, 0.031)
			mesh.box(sign_at, Vector3(0.70, 0.623, 0.025), IRON, b)
			mesh.signboard(sign_at + b.z * 0.016, b.x * 0.328, b.y * 0.289, 10 if north else 11)
		mesh.face(face + b * Vector3(0, -c.height * 0.5 + 0.039, 0.014),
			b.x * half, b.y * 0.039, IRON)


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
