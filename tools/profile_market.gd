extends SceneTree

# Isolated renderer diagnostics, not the performance acceptance benchmark.
# Hold every transform still and vary one item at a time on the same view.
const TESTS := ["normal", "no_occlusion", "split_trim", "no_trim", "no_palms", "no_gear", "half", "repeat"]
const MATERIALS := ["normal", "no_lightmap", "plain_masonry", "no_shadows", "no_palms", "no_gear", "half", "repeat"]
var main: Node
var game: MatchController
var split := Node3D.new()
var rows: Array[String] = []
var materials := false


func _initialize() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Run with a visible renderer.")
		quit(2)
		return
	var args := OS.get_cmdline_user_args()
	materials = args == PackedStringArray(["--materials"])
	if not args.is_empty() and not materials:
		printerr("Use no arguments or --materials.")
		quit(2)
		return
	_run.call_deferred()


func _run() -> void:
	main = preload("res://game/main.tscn").instantiate()
	root.add_child(main)
	main.prefs.data.auto_scale = false
	main.prefs.data.quality = Preferences.Quality.MEDIUM if materials else Preferences.Quality.LOW
	root.scaling_3d_scale = 1.0
	main.start_match(Tuning.CT, false, 42001)
	game = main.arena
	for i in 900:
		await physics_frame
		if game.phase != MatchController.Phase.LOADING:
			break
	if game.phase != MatchController.Phase.READY:
		main._quit(2)
		return
	game.ready_left = 1
	await physics_frame
	game.set_physics_process(false)
	game.set_process(false)
	game.market.add_child(split)
	var details: Node3D = game.market.get_node("Fittings")
	if not materials:
		# A stationary camera must pick the same tiles in each variant, even
		# after toggling their visibility. Do not inherit the previous view's LOD.
		for node: MeshInstance3D in details.get_children():
			node.visibility_range_end_margin = 0
			_split(node)
	var masonry: MeshInstance3D = game.market.get_node("Masonry")
	var original := masonry.material_override
	var renderer := RenderingServer.get_current_rendering_method()
	rows.append("renderer,view,variant,width,height,draws,primitives,mean_ms,p95_ms")
	var views := ["west"] if materials else ["west", "east", "arch"]
	for view in views:
		match view:
			"west":
				game.camera.position = Vector3(37, 1.6, 38)
				game.camera.rotation = Vector3(0.055, -1.519, 0)
			"east":
				game.camera.position = Vector3(102, 1.6, 40)
				game.camera.rotation = Vector3(0, PI / 2.0, 0)
			"arch":
				game.camera.position = Vector3(80.5, 1.6, 28)
				game.camera.rotation = Vector3(0.07, 2.22, 0)
		var expected := 0
		for variant in (MATERIALS if materials else TESTS):
			root.use_occlusion_culling = variant != "no_occlusion"
			split.visible = variant == "split_trim"
			details.visible = variant not in ["split_trim", "no_trim"]
			game.equipment.visible = variant != "no_gear"
			game.market.get_node("Palms").visible = variant != "no_palms"
			root.scaling_3d_scale = 0.5 if variant == "half" else 1.0
			if materials:
				game.light.sun.shadow_enabled = variant != "no_shadows"
				game.market.get_node("Lightmap").visible = variant != "no_lightmap"
				masonry.material_override = null if variant == "plain_masonry" else original
			var primitives := await _measure(renderer, view, variant)
			if variant == "normal":
				expected = primitives
			elif variant == "split_trim" and primitives != expected:
				printerr("Inconsistent triangle counts for ", view, ": ", primitives, " vs ", expected)
				main._quit(5)
				return
	DirAccess.make_dir_recursive_absolute("res://build/reports")
	var group := "material-" if materials else "scene-"
	var path := "res://build/reports/" + group + renderer + ".csv"
	var file := FileAccess.open(path, FileAccess.WRITE)
	if not file:
		main._quit(4)
		return
	file.store_string("\n".join(rows) + "\n")
	file.close()
	main._quit(0)


func _split(source: MeshInstance3D) -> void:
	# Same triangles, material and bounding box. Four times the draw submissions.
	var arrays := source.mesh.surface_get_arrays(0)
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var batch := 3 * ceili(indices.size() / 12.0)
	for start in range(0, indices.size(), batch):
		arrays[Mesh.ARRAY_INDEX] = indices.slice(start, mini(start + batch, indices.size()))
		var part := ArrayMesh.new()
		part.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		part.surface_set_material(0, source.mesh.surface_get_material(0))
		var instance := MeshInstance3D.new()
		instance.mesh = part
		instance.visibility_range_end = source.visibility_range_end
		instance.visibility_range_end_margin = source.visibility_range_end_margin
		instance.cast_shadow = source.cast_shadow
		instance.gi_mode = source.gi_mode
		instance.custom_aabb = source.mesh.get_aabb()
		split.add_child(instance)


func _measure(renderer: String, view: String, variant: String) -> int:
	for i in 7:
		await RenderingServer.frame_post_draw
	var samples := PackedInt64Array()
	var start := Time.get_ticks_usec()
	for i in (13 if materials else 36):
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		samples.append(now - start)
		start = now
	var stats := BenchmarkRun.statistics(samples)
	var primitives := int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	var row := "%s,%s,%s,%d,%d,%d,%d,%.3f,%.3f" % [
		renderer, view, variant, root.size.x, root.size.y,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		primitives,
		stats.sample_seconds * 1000 / samples.size(), stats.p95_ms]
	rows.append(row)
	print(row)
	return primitives
