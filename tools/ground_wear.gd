extends RefCounted

# Bake distance to the buildings, drifting sand and larger-scale value changes
# into a single lookup. No distance queries or noise generators run in matches.
const SunBake = preload("res://tools/sun_bake.gd")
const STEP := 8
const PATH := "res://assets/materials/district.res"


static func build(layout: MarketLayout, sun: SunBake) -> Error:
	var w := layout.size.x * STEP
	var h := layout.size.y * STEP
	var field := PackedFloat32Array()
	field.resize(w * h)
	for row in h:
		for col in w:
			if layout.walkable(col / STEP, row / STEP + MarketLayout.NORTH):
				field[row * w + col] = 1000
	# Contact darkening at the foot of cover and loading platforms.
	for feature: MarketLayout.Feature in layout.terraces + layout.cover:
		for row in range(feature.rect.position.y * STEP, feature.rect.end.y * STEP):
			for col in range(feature.rect.position.x * STEP, feature.rect.end.x * STEP):
				field[(row - MarketLayout.NORTH * STEP) * w + col] = 0
	# Two-pass chamfer distance on the exact gameplay floor, including the well.
	for pass_index in 2:
		var d := 1 if pass_index == 0 else -1
		for y in range(1, h - 1):
			for x in range(1, w - 1):
				var i := y * w + x
				if d < 0:
					i = w * h - i - 1
				var nearest := minf(field[i - d], field[i - d * w]) + 1.0
				var diagonal := minf(field[i - d * w - d], field[i - d * w + d]) + 1.4142
				field[i] = minf(field[i], minf(nearest, diagonal))
	var noise := FastNoiseLite.new()
	noise.seed = 808
	noise.frequency = 0.021
	noise.fractal_octaves = 4
	var image := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var r := field[y * w + x] / STEP
			var drift := noise.get_noise_2d(x, y)
			var island := noise.get_noise_2d(y * 0.37, -x * 0.48)
			# Long trails blow across paving and settle in the shelter
			# of walls and parcels. Leave the central running lanes legible.
			var streak := noise.get_noise_2d(x * 0.21, y * 2.1 - x * 0.6)
			var edge := 1.0 - smoothstep(0.2, 2.4, r)
			var cover := 0.41 + drift * 0.48 + island * 0.27 + 0.40 * edge + streak * 0.22
			var ambient := 0.07 + 0.62 * smoothstep(0, 0.48, r) + 0.31 * smoothstep(0, 1.65, r)
			var lit := sun.ground_light(x, y + MarketLayout.NORTH * STEP, STEP)
			image.set_pixel(
				x, y, Color(clampf(cover, 0, 1), ambient, 0.5 + 0.42 * island - 0.20 * drift, lit)
			)
	var result := save_footing(image)
	if result != OK:
		return result
	image.generate_mipmaps()
	return ResourceSaver.save(ImageTexture.create_from_image(image), PATH, ResourceSaver.FLAG_COMPRESS)


# Use the same sand drift as the shader. One bit per metre avoids a GPU
# texture readback and per-step noise lookups on low-end machines.
static func save_footing(image: Image) -> Error:
	var footing := BitMap.new()
	footing.create(image.get_size() / STEP)
	for y in footing.get_size().y:
		for x in footing.get_size().x:
			var wear := image.get_pixel(x * STEP + STEP / 2, y * STEP + STEP / 2)
			footing.set_bit(x, y, wear.r >= 0.5)
	return ResourceSaver.save(footing, "res://game/maps/baked/footing.res")
