extends "res://tools/profile_market.gd"

# Follow-up to the Release measurements. This is an editor-only diagnosis.
# Reuse the fixed-view sampling method (7 settling frames, then 36 samples).
func _run() -> void:
	main = preload("res://game/main.tscn").instantiate()
	root.add_child(main)
	main.start_match(Tuning.CT, false, 42001)
	game = main.arena
	for i in 900:
		await physics_frame
		if game.phase != MatchController.Phase.LOADING:
			break
	if game.phase != MatchController.Phase.READY or game.bots.size() != 9:
		printerr("The match did not reach Ready with nine bots.")
		split.free()
		main._quit(2)
		return
	split.free()
	game.process_mode = Node.PROCESS_MODE_DISABLED
	# Look west over the CT team's starting formation.
	game.camera.position = Vector3(107.0, 1.6, 40.0)
	game.camera.rotation = Vector3(0, PI / 2.0, 0)
	game.camera.reset_physics_interpolation()
	var renderer := RenderingServer.get_current_rendering_method()
	var variants := ["low", "medium", "no_msaa", "atlas_1k", "contact_only", "near_detail"]
	if renderer == "gl_compatibility":
		variants.append("no_blend")
	variants.append("baseline")
	rows.append("renderer,pass,variant,width,height,draws,primitives,mean_ms,p95_ms")
	var original_tick := game.tick
	for repetition in ["forward", "reverse"]:
		for variant: String in variants:
			_set_variant(variant)
			await _measure(renderer, repetition, variant)
			if game.tick != original_tick or root.size != Vector2i(1280, 720):
				printerr("The scene advanced or the resolution changed.")
				main._quit(5)
				return
		variants.reverse()
	var folder := "res://build/reports/"
	DirAccess.make_dir_recursive_absolute(folder)
	var file := FileAccess.open(folder + "quality-" + renderer + ".csv", FileAccess.WRITE)
	if not file:
		printerr("Cannot open the report.")
		main._quit(4)
		return
	file.store_string("\n".join(rows) + "\n")
	file.flush()
	var error := file.get_error()
	file.close()
	main._quit(0 if error == OK else 4)


func _set_variant(variant: String) -> void:
	# Start from the shipping medium preset for each single-variable change.
	game.apply_quality(0 if variant == "low" else 1)
	match variant:
		"no_msaa":
			root.msaa_3d = Viewport.MSAA_DISABLED
		"atlas_1k":
			RenderingServer.directional_shadow_atlas_set_size(1024, false)
		"contact_only":
			for actor in game.actors:
				if actor.model:
					actor.model.set_full_shadows(false)
		"near_detail":
			for trim: MeshInstance3D in game.market.get_node("Fittings").get_children():
				trim.visibility_range_end = 26.0
		"no_blend":
			game.light.sun.directional_shadow_blend_splits = false
	# Remove visibility hysteresis when comparing successive views.
	for trim: MeshInstance3D in game.market.get_node("Fittings").get_children():
		trim.visibility_range_end_margin = 0.0
