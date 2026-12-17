extends RefCounted

# Original 2D detailing is composited onto the same scan atlas before export.
# Far windows and condenser grilles then cost just one textured face.
const S := 512
const DARK := Color("232729")
const LIGHT := Color("a7a89c")


static func condenser(rust: Image) -> Image:
	var metal := Image.create_empty(S, S, false, Image.FORMAT_RGB8)
	metal.fill(Color("c2bfb1"))
	for y in S:
		for x in S:
			var d := Vector2(x - 170, (y - 255) * 0.604)
			var r := d.length()
			var c := Color("c7c9c0")
			if r < 145.0:
				c = DARK.darkened(0.23)
				if sin(5.0 * (d.angle() - r * 0.007)) > 0.05:
					c = Color("4b4d47")
				if r < 26.0:
					c = LIGHT
				elif fmod(r, 12.1) < 2.65 or absf(sin(d.angle() * 6.0)) * r < 5.5:
					c = Color("848886")
				if r > 136:
					c = LIGHT if r > 140 else DARK
			elif x in [333, 334, 336, 338] or (x > 481 and x < 487):
				c = Color("595752")
			elif x > 371 and x < 453 and y > 187 and y < 402 and y % 37 < 17:
				c = Color("565754") if y % 37 < 12 else LIGHT
			elif x > 362 and x < 465 and y > 44 and y < 109:
				c = Color("385359") if y < 84 else Color("8a4630")
				if (x + 3 * y) % 53 < 12 and y > 60 and y < 78:
					c = Color("c9cbb7")
			var patina := rust.get_pixel(x, y).g
			var weather := clampf(0.698 + 1.01 * patina, 0.52, 1.13)
			if y < 16 or y > 497 or x < 12 or x > 500:
				weather *= 0.59
			metal.set_pixel(x, y, c * weather)
	return metal


static func window(wear: Image, shutter: bool) -> Image:
	var glass := Image.create_empty(S, S, false, Image.FORMAT_RGB8)
	for y in S:
		for x in S:
			var tile := Vector2i(x % 256, y % 320)
			var fy := float(y) / S
			var stain := clampf(0.47 + wear.get_pixel(x, y).g, 0.56, 1.31)
			var pane := Color("54646a").lerp(Color("283237"), fy)
			if shutter:
				pane = Color("596562").lerp(Color("2b3938"), fmod(y, 24.0) / 24.0)
				if y % 24 < 4:
					pane = DARK
			elif x < 90 + 31 * sin(fy * 3.0) or x > 414 + 38 * sin(fy * 3.0):
				pane = Color("756e5e") * (0.68 + 0.22 * sin(x * 0.16 + fy * 3.61))
			elif float(y) / S > 0.6 - 0.24 * x / S and x > 290:
				pane = Color("353a38")
			if tile.x <= 9 or tile.y < 11 or x > 500 or y > 503:
				pane = DARK
			elif tile.x <= 19 or tile.y <= 21 or tile.x >= 241 or y >= 477:
				pane = Color("776f5c")
			elif tile.x <= 22 or tile.y <= 24:
				pane = LIGHT
			glass.set_pixel(x, y, pane * stain)
	return glass


# Model the drooping ribs with a small number of curved cards. The original
# pinnae are rasterized once with antialiasing and mipmapped on import.
static func palm() -> Error:
	var rng := RandomNumberGenerator.new()
	rng.seed = 83761
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="384">'
	svg += '<path d="M0,187 Q470,177 1024,192 Q584,190 0,199Z" fill="#ac9c5b"/>'
	for s: int in [-1, 1]:
		for i in 52:
			var t := float(i) / 52.0
			var x := 30.0 + t * 925.0 + rng.randf_range(-4, 5)
			var y := 194.0 - 5.8 * sin(t * PI)
			var span := (0.23 + sin((t + 0.128) * PI * 0.862) * 0.82) * rng.randf_range(120.0, 180.0)
			var reach := minf((61.0 + t * 135) * rng.randf_range(0.82, 1.35), 1021 - x)
			if i % 9 == 1:
				span *= 0.68
			if i > 42:
				span *= lerpf(1.0, 0.07, (i - 42) / 10.0)
			var width := rng.randf_range(10.0, 20.0)
			var d := s * span
			var tint := Color("75803e").lerp(Color("c2b467"), rng.randf_range(0, 0.81))
			if s < 0:
				tint = tint.darkened(0.12)
			var path := (
				"M%.1f %.1f q%.1f %.1f %.1f %.1f Q%.1f %.1f %.1f %.1f Z"
				% [
					x - width * 0.7,
					y,
					reach * 0.44 - width,
					d * 0.66,
					reach,
					d,
					x + reach * 0.38 + width * 0.55,
					y + d * 0.71,
					x + width * 0.5,
					y
				]
			)
			svg += '<path d="%s" fill="#%s"/>' % [path, tint.to_html(false)]
	svg += "</svg>"
	var image := Image.new()
	var status := image.load_svg_from_string(svg, 2.0)
	if status != OK:
		return status
	image.fix_alpha_edges()
	image.resize(512, 192, Image.INTERPOLATE_LANCZOS)
	return image.save_png("res://assets/materials/palm.png")
