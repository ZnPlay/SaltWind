extends SceneTree

# Editor-time only. Runtime loads shared meshes with precomputed surface LODs.
const Equipment = preload("res://tools/field_equipment.gd")
const Occlusion = preload("res://tools/kit_ao.gd")
const Body = preload("res://tools/skin_uniform.gd")
const Kit = preload("res://tools/kit_geometry.gd")
const OUT := "res://assets/kit/"
var material := ShaderMaterial.new()
var failed := false


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	material.shader = preload("res://game/visual/field.gdshader")
	material.set_shader_parameter("sun_map", load("res://assets/materials/sun.res"))
	material.set_shader_parameter("weave", preload("res://assets/materials/weave.jpg"))
	material.set_shader_parameter("stamps", preload("res://assets/materials/field_print.png"))
	var gear := Equipment.new()
	_store("unit", gear.long_arm(false), false)
	_store("sniper", gear.long_arm(true), false)
	_store("pistol", gear.pistol(), false)
	_store("blade", gear.blade(), false)
	for kind in 3:
		var prefix: String = ["unit", "sniper", "pistol"][kind]
		_store(prefix + "_mag", gear.magazine(kind), false)
		_store(prefix + "_action", gear.moving_parts(kind), false)
	for kind in [Weapons.Kind.RIFLE, Weapons.Kind.PISTOL, Weapons.Kind.KNIFE]:
		_store("carried_" + str(kind), gear.carried(kind))
	for team in 2:
		var key: String = Tuning.TEAM_CODES[team].to_lower()
		_store(key + "_support", gear.support(team), false)
		_store(key + "_primary", gear.primary(team), false)
		_store(key + "_grip", gear.primary(team, true), false)
		var mesh := Body.new().bake(team, material)
		var status := ResourceSaver.save(mesh, OUT + key + "_operator.res", ResourceSaver.FLAG_COMPRESS)
		if status != OK:
			push_error(error_string(status))
			failed = true
	quit(1 if failed else 0)


func _store(label: String, source: Kit, lods := true) -> void:
	Occlusion.new().shade(source)
	var mesh := source.bake(material, lods)
	var path := OUT + label + ".res"
	var status := ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
	print(
		"KIT ",
		label,
		" ",
		source.indices.size() / 3,
		" triangles, ",
		source.vertices.size(),
		" vertices ",
		error_string(status)
	)
	if status != OK:
		failed = true
