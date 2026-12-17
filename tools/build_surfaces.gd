extends SceneTree

# Offline only. The player loads the finished textures directly. Each trim card
# uses the same 4 x 4 sheet, including shutters, stone, metal and shop signs.
const Details = preload("res://tools/trim_details.gd")
const OUT := "res://assets/materials/"
const TILE := 512
const TRIM := [
	"wooden_gate",
	"blue_painted_planks",
	"green_rough_planks",
	"old_planks_02",
	"painted_metal_shutter",
	"metal_plate_02",
	"old_stone_wall_02",
	"large_sandstone_blocks_01",
	"plastered_wall_03",
	"cracked_concrete_wall",
	"damaged_plaster",
	"concrete_wall_005",
	"utility_box_01",
	"denim_fabric_05",
	"brown_leather",
	"sandy_gravel",
]
const SKY := "kloofendal_48d_partly_cloudy_puresky"
var folder: String
var failed := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1:
		printerr("Supply the local asset directory created by tools/art/download.py after --")
		quit(2)
		return
	folder = args[0]
	DirAccess.make_dir_recursive_absolute(OUT)
	if Details.palm() != OK:
		printerr("Could not rasterize the frond.")
		quit(1)
		return
	_sheet()
	_road()
	_plaster()
	_sky()
	quit(1 if failed else 0)


func _scan(asset: String, channel := "diff") -> Image:
	var path := folder.path_join(asset)
	if asset == "brown_leather":
		channel = "albedo"
	if asset == "utility_box_01":
		path += "/textures"
	var quality := (
		"2k" if asset in ["cracked_concrete_wall", "cobblestone_floor_05", "concrete_floor_worn_02"] else "1k"
	)
	var image := Image.load_from_file(path.path_join("%s_%s_%s.jpg" % [asset, channel, quality]))
	if image == null:
		push_error("Missing scan: " + asset + " " + channel)
		failed = true
		return Image.create_empty(4, 4, false, Image.FORMAT_RGB8)
	image.convert(Image.FORMAT_RGB8)
	return image


func _save(image: Image, label: String, quality := 0.94) -> void:
	if failed:
		return
	var status := image.save_jpg(OUT + label + ".jpg", quality)
	print("SURFACE ", label, " ", image.get_size(), " ", error_string(status))
	failed = status != OK


func _sheet() -> void:
	var sheet := Image.create_empty(TILE * 4, TILE * 4, false, Image.FORMAT_RGB8)
	for i in TRIM.size():
		var im := _scan(TRIM[i])
		if i == 12:
			im = im.get_region(Rect2i(254, 547, 260, 470))
		im.resize(TILE, TILE, Image.INTERPOLATE_LANCZOS)
		if i == 5:
			im = Details.condenser(im)
		elif i == 8 or i == 11:
			im = Details.window(im, i == 11)
		sheet.blit_rect(im, Rect2i(0, 0, TILE, TILE), Vector2i(i % 4, i / 4) * TILE)
	_save(sheet, "shops", 0.92)
	var fabric := _scan("denim_fabric_05")
	var oxide := _scan("metal_plate_02")
	var hide := _scan("brown_leather")
	# Pack three independent wear scales for the field gear in one lookup.
	var surface := Image.create_empty(512, 512, false, Image.FORMAT_RGB8)
	for src in [fabric, oxide, hide]:
		src.resize(512, 512, Image.INTERPOLATE_LANCZOS)
	for y in 512:
		for x in 512:
			var cloth := (fabric.get_pixel(x, y).g - 0.325) * 6.0 + 0.5
			var metal := (oxide.get_pixel(x, y).g - 0.279) * 2.0 + 0.50
			var seam := (hide.get_pixel(x, y).r - 0.335) * 2.7 + 0.5
			surface.set_pixel(x, y, Color(clampf(cloth, 0, 1), clampf(metal, 0, 1), clampf(seam, 0, 1)))
	_save(surface, "weave", 0.96)


func _road() -> void:
	var stone := _scan("cobblestone_floor_05")
	var plaster := _scan("cracked_concrete_wall")
	var grit := _scan("concrete_floor_worn_02")
	var sand := _scan("sandy_gravel")
	for image in [stone, plaster, grit]:
		image.resize(1024, 1024, Image.INTERPOLATE_LANCZOS)
	var cut := _scan("cobblestone_floor_05", "nor_gl")
	var wear := _scan("cracked_concrete_wall", "nor_gl")
	cut.resize(1024, 1024, Image.INTERPOLATE_LANCZOS)
	wear.resize(1024, 1024, Image.INTERPOLATE_LANCZOS)
	# These scanned materials have a compact normal map used for relief on
	# the medium preset. Road and wall use the same UV convention.
	_save(cut, "sett_normal", 0.96)
	_save(wear, "lime_normal", 0.96)
	for y in 1024:
		for x in 1024:
			var c := stone.get_pixel(x, y)
			var dust := sand.get_pixel(x, y)
			var g := grit.get_pixel(x, y)
			grit.set_pixel(x, y, g.lerp(dust, 0.43))
			stone.set_pixel(x, y, Color(c.r * 1.10, c.g * 1.09, c.b * 1.08))
	_save(stone, "setts")
	_save(grit, "dust")
	_save(plaster, "lime")


func _plaster() -> void:
	var scratch := _scan("worn_plaster_wall")
	var chalk := _scan("plastered_wall_03")
	for y in 1024:
		for x in 1024:
			var c := chalk.get_pixel(x, y)
			var d := scratch.get_pixel(x, y)
			chalk.set_pixel(x, y, c.lerp(d, 0.43))
	_save(chalk, "render")


func _sky() -> void:
	var pano := Image.load_from_file(folder.path_join(SKY).path_join(SKY + ".hdr"))
	if not pano:
		failed = true
		return
	pano.convert(Image.FORMAT_RGBF)
	var top := Image.create_empty(2048, 512, false, Image.FORMAT_RGB8)
	var brightest := Vector3.ZERO
	for y in 512:
		for x in 2048:
			var sample_color := pano.get_pixel(x, y)
			if sample_color.g > brightest.z:
				brightest = Vector3(x, y, sample_color.g)
			var c := Vector3(sample_color.r, sample_color.g, sample_color.b)
			c *= 1.85
			c = c / (c + Vector3.ONE)
			top.set_pixel(x, y, Color(c.x, c.y, c.z).linear_to_srgb())
	print("Sky sun pixel and luminance ", brightest, " horizon ", pano.get_pixel(1000, 456))
	_save(top, "high_sun", 0.95)
