extends SceneTree

# Editor-time only. Runtime loads shared meshes with precomputed surface LODs.
const Equipment = preload("res://tools/field_equipment.gd")
const Occlusion = preload("res://tools/kit_ao.gd")
const Worker = preload("res://tools/market_worker.gd")
const Body = preload("res://tools/skin_uniform.gd")
const Trim = preload("res://tools/glove_trim.gd")
const Glove = preload("res://tools/field_glove.gd")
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
	if "--worker" in OS.get_cmdline_user_args() or OS.get_cmdline_user_args().is_empty():
		_store("worker_seated", Worker.pose(false))
		_store("worker_carried", Worker.pose(true))
		if "--worker" in OS.get_cmdline_user_args():
			quit(1 if failed else 0)
			return
	var gear := Equipment.new()
	if "--operators" in OS.get_cmdline_user_args():
		_operators()
		quit(1 if failed else 0)
		return
	_hands(gear)
	if "--hands" in OS.get_cmdline_user_args():
		quit(1 if failed else 0)
		return
	_store("unit", gear.long_arm(false), false)
	_store("sniper", gear.long_arm(true), false)
	_store("casing", gear.casing(), false)
	_store("pistol", gear.pistol(), false)
	_store("blade", gear.blade(), false)
	for kind in 3:
		var prefix: String = ["unit", "sniper", "pistol"][kind]
		_store(prefix + "_mag", gear.magazine(kind), false)
		_store(prefix + "_action", gear.moving_parts(kind), false)
	for kind in Weapons.Kind.size():
		_store("carried_" + str(kind), gear.carried(kind))
	_operators()
	quit(1 if failed else 0)


func _operators() -> void:
	for team in 2:
		var key: String = Tuning.TEAM_CODES[team].to_lower()
		for tier in 3:
			var mesh := Body.new().bake(team, material, tier)
			var path := OUT + key + "_operator_" + str(tier) + ".res"
			var status := ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
			if status != OK:
				push_error(error_string(status))
				failed = true


func _hands(gear: Equipment) -> void:
	_store("terminal", gear.terminal(), false)
	var trim_path := OUT + "trim.res"
	if ResourceSaver.save(Trim.new().emboss(), trim_path, ResourceSaver.FLAG_COMPRESS) != OK:
		failed = true
		return
	var leather := material.duplicate() as ShaderMaterial
	leather.shader = preload("res://game/visual/glove.gdshader")
	leather.set_shader_parameter("tailoring", load(trim_path))
	for tier in 3:
		for hand in 2:
			var label := ("left_" if hand == 0 else "right_") + str(tier)
			var mesh := Glove.new().bake(hand == 1, tier, leather)
			var status := ResourceSaver.save(mesh, OUT + label + ".res", ResourceSaver.FLAG_COMPRESS)
			if status != OK:
				push_error(error_string(status))
				failed = true
			print("GLOVE ", label, " ", mesh.surface_get_array_len(0), " vertices, ",
				mesh.surface_get_array_index_len(0) / 3, " triangles")
		for team in 2:
			var key: String = Tuning.TEAM_CODES[team].to_lower()
			_store(key + "_sleeve_" + str(tier), gear.sleeve(team, tier), false)


func _store(label: String, source: Kit, lods := true) -> void:
	Occlusion.new().shade(source)
	var surface := material
	if source.magazine_start >= 0:
		surface = material.duplicate() as ShaderMaterial
		surface.shader = preload("res://game/visual/carried.gdshader")
	var mesh := source.bake(surface, lods)
	var path := OUT + label + ".res"
	var status := ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
	print(
		"KIT ",
		label,
		" ",
		source.indices.size() / 3,
		" triangles, ",
		mesh.surface_get_array_len(0),
		" vertices ",
		error_string(status)
	)
	if status != OK:
		failed = true
