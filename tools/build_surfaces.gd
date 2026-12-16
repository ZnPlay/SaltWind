extends SceneTree

# Offline source of the two 1K tile sets. R modulates the individual stone's
# pigment, G holds roughness and BA the tangent-space normal's X and Y.
const SIDE := 1024
const AREA := SIDE * SIDE
const OUT := "res://assets/materials/"


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var broad := _noise(512, 0.004, 5)
	var medium := _noise(521, 0.048, 4)
	var grain := _noise(522, 0.36, 2)
	for tile in ["lime", "travertine"]:
		var paving: bool = tile == "travertine"
		var profile := PackedFloat32Array()
		var channels := PackedByteArray()
		profile.resize(AREA)
		channels.resize(AREA * 4)
		for i in AREA:
			var cloud := broad[i] / 255.0
			var pores := medium[i] / 255.0
			var grit := grain[i] / 255.0
			var pits := smoothstep(0.62, 0.81, pores * 0.5 + grit * 0.5)
			var crust := smoothstep(0.50, 0.68, cloud * 0.52 + pores * 0.38 + grit * 0.10)
			var dye := 0.66 + (cloud - 0.5) * 0.42 + (pores - 0.5) * 0.22
			var relief := cloud * 2.6 + pores * 0.77 + grit * 0.11 - pits * 0.28
			var rough := 0.72 + pores * 0.12 + grain[i] * 0.00035
			if paving:
				var z := float(i / SIDE) / 128.0 + (pores - 0.5) * 0.018
				var row := floori(z)
				var x := float(i % SIDE) / 256.0 + (row & 1) * 0.5 + (pores - 0.5) * 0.01
				var dist := minf((0.5 - absf(fract(z) - 0.5)) * 128.0,
					(0.5 - absf(fract(x) - 0.5)) * 256.0)
				var edge := 1.0 - smoothstep(0.24, 2.65 + crust * 1.6, dist)
				var salt := 1.0 - smoothstep(1.7, 5.0, dist)
				var tone := sin(float(posmod(row, 8) * 197 + posmod(floori(x), 4) * 73))
				dye += tone * 0.067 - edge * 0.60 + (salt - edge) * 0.14
				relief += tone * 0.35 - edge * 1.3 - 0.4 * pits
				rough += edge * 0.09 - 0.07
			else:
				var erosion := 1.0 - smoothstep(0.26, 0.33, pores * 0.43 + cloud * 0.46 + grit * 0.11)
				dye += crust * 0.118 - erosion * 0.22
				relief += crust * 0.12 - erosion * 0.35
			profile[i] = relief
			channels[4*i] = clampi(roundi((dye + grit * 0.14 - pits * 0.19) * 255.0), 0, 255)
			channels[4*i+1] = clampi(roundi(rough * 255.0), 0, 255)
		for i in AREA:
			var x := i % SIDE
			var dx := profile[i - x + posmod(x - 1, SIDE)] - profile[i - x + (x + 1) % SIDE]
			var dy := profile[posmod(i - SIDE, AREA)] - profile[(i + SIDE) % AREA]
			var n := Vector3(dx, -dy, 2.2).normalized()
			channels[4*i+2] = roundi(127.5 + 127.5 * n.x)
			channels[4*i+3] = roundi(127.5 + 127.5 * n.y)
		var image := Image.create_from_data(SIDE, SIDE, false, Image.FORMAT_RGBA8, channels)
		image.generate_mipmaps()
		var status := ResourceSaver.save(ImageTexture.create_from_image(image),
			OUT + tile + ".res", ResourceSaver.FLAG_COMPRESS)
		print("Texture ", tile, " ", image.get_size(), " ", error_string(status))
		if status != OK:
			quit(1)
			return
	quit(0)


func fract(value: float) -> float:
	return value - floorf(value)


func _noise(offset: int, frequency: float, octaves: int) -> PackedByteArray:
	var source := FastNoiseLite.new()
	source.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	source.seed = offset
	source.frequency = frequency
	source.fractal_octaves = octaves
	var image := source.get_seamless_image(SIDE, SIDE, false, false, 0.12)
	image.convert(Image.FORMAT_L8)
	return image.get_data()
