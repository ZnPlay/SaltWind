extends RefCounted

const TILES := "res://assets/materials/"
const STREET := preload("res://game/maps/limestone.gdshader")
const RELIEF := preload("res://game/maps/relief.gdshader")
const SHOPS := preload("res://game/maps/shops.gdshader")


static func masonry(quality: bool) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = RELIEF if quality else STREET
	mat.set_shader_parameter("plaster", load(TILES + "render.jpg"))
	mat.set_shader_parameter("district", load(TILES + "district.res"))
	for key: String in ["lime", "setts", "dust"]:
		mat.set_shader_parameter(key, load(TILES + key + ".jpg"))
	if quality:
		for key: String in ["lime_normal", "sett_normal"]:
			mat.set_shader_parameter(key, load(TILES + key + ".jpg"))
	else:
		mat.set_shader_parameter("sun_map", load(TILES + "sun.res"))
	return mat


static func shops() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SHOPS
	mat.set_shader_parameter("signs", load(TILES + "signs.png"))
	mat.set_shader_parameter("shops", load(TILES + "shops.jpg"))
	mat.set_shader_parameter("plaster", load(TILES + "render.jpg"))
	mat.set_shader_parameter("sun_map", load(TILES + "sun.res"))
	return mat
