extends RefCounted

# Offline orthographic visibility cache for a fixed afternoon sun. No graphics
# device is required. The height of the first surface facing the sun fits in R8
# at 8 cm per step. Preserve this projection in daylight.gdshaderinc.
const WIDTH := 3072
const HEIGHT := 3072
const SCALE := 24.0
const ORIGIN := Vector2(8, 24)
const PATH := "res://assets/materials/sun.res"
var slope: Vector2
var heights := PackedByteArray()


func build(batches: Array) -> Error:
	var direction := Basis.from_euler(WorldLight.SUN_DIRECTION * (PI / 180.0)).z
	slope = Vector2(direction.x, direction.z) / direction.y
	heights.resize(WIDTH * HEIGHT)
	heights.fill(0)
	for source: MeshBatch in batches:
		var projected := PackedVector3Array()
		projected.resize(source.vertices.size())
		for i in projected.size():
			var p := source.vertices[i]
			var xy := (Vector2(p.x, p.z) + ORIGIN - slope * p.y) * SCALE - Vector2.ONE * 0.5
			projected[i] = Vector3(xy.x, xy.y, clampf(p.y * 12.5, 0.0, 255.0))
		var indices := source.indices
		for i in range(0, indices.size(), 3):
			var a := projected[indices[i]]
			var b := projected[indices[i + 1]]
			var c := projected[indices[i + 2]]
			if maxf(a.z, maxf(b.z, c.z)) < 1.0:
				continue
			# Sort by scan line. Winding is irrelevant for two-sided sun blockers.
			if a.y > b.y:
				var swap := a
				a = b
				b = swap
			if b.y > c.y:
				var swap := b
				b = c
				c = swap
			if a.y > b.y:
				var swap := a
				a = b
				b = swap
			if c.y - a.y < 0.0001:
				continue
			_half(a, c, a, b)
			_half(a, c, b, c)
	var pixels := Image.create_from_data(WIDTH, HEIGHT, false, Image.FORMAT_R8, heights)
	print("Sun map ", pixels.get_size(), " slope=", slope, " direction=", direction)
	return ResourceSaver.save(ImageTexture.create_from_image(pixels), PATH, ResourceSaver.FLAG_COMPRESS)


func _half(a: Vector3, c: Vector3, low: Vector3, high: Vector3) -> void:
	var first := maxi(ceili(low.y), 0)
	var end := mini(ceili(high.y), HEIGHT)
	if first >= end:
		return
	var outside := (c - a) / (c.y - a.y)
	var inside := (high - low) / (high.y - low.y)
	for y in range(first, end):
		var p := a + outside * (y - a.y)
		var q := low + inside * (y - low.y)
		if p.x > q.x:
			var swap := p
			p = q
			q = swap
		var start := maxi(ceili(p.x), 0)
		var stop := mini(ceili(q.x), WIDTH)
		if start >= stop:
			continue
		var dz := (q.z - p.z) / (q.x - p.x)
		var depth := p.z + dz * (start - p.x)
		var offset := y * WIDTH
		for x in range(start, stop):
			var idx := offset + x
			heights[idx] = maxi(heights[idx], roundi(depth))
			depth += dz


# Average subpixels once at build time for a soft edge without a multisample
# shader. Keep height for walls and moving objects in the original R8 image.
func ground_light(x: int, y: int, step: int) -> float:
	var ratio := int(SCALE) / step
	var start := (int(ORIGIN.y * SCALE) + y * ratio) * WIDTH + int(ORIGIN.x * SCALE) + x * ratio
	var total := 0.0
	for v in ratio:
		for u in ratio:
			if heights[start + u] < 2:
				total += 1.0
		start += WIDTH
	return total / (ratio * ratio)
