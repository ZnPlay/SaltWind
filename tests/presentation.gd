extends "res://tests/suite.gd"


func run() -> bool:
	var market: MarketMap = preload("res://game/maps/whitewell.tscn").instantiate()
	tree.root.add_child(market)
	await frames(3)
	check(market.valid, "Market data matches scene")
	var light: LightmapGI = market.get_node("Lightmap")
	check(light.light_data != null and light.light_data.lightmap_textures.size() > 0, "Lightmap textures imported")
	for label in ["Masonry", "Well", "Awnings"]:
		var section: MeshInstance3D = market.get_node(label)
		var mesh := section.mesh as ArrayMesh
		var arrays := mesh.surface_get_arrays(0)
		var count: int = arrays[Mesh.ARRAY_VERTEX].size()
		check(section.gi_mode == GeometryInstance3D.GI_MODE_STATIC and mesh.get_lightmap_size_hint().x > 0
			and arrays[Mesh.ARRAY_TEX_UV2].size() == count, "UV2 " + label)
		if label != "Awnings":
			check(arrays[Mesh.ARRAY_TEX_UV].size() == count and arrays[Mesh.ARRAY_TANGENT].size() == count * 4,
				"UV, tangent " + label)
	for id in ["lime", "travertine"]:
		var texture := load("res://assets/materials/" + id + ".res") as Texture2D
		check(texture != null and texture.get_size() == Vector2(1024, 1024), "1K packed material " + id)
	var geometry: int = market.get_node("Environment").get_child_count()
	market.show_medium_detail(false)
	var trim: MeshInstance3D = market.get_node("Fittings").get_child(0)
	var low_range := trim.visibility_range_end
	market.show_medium_detail(true)
	check(trim.visibility_range_end > low_range and geometry == market.get_node("Environment").get_child_count(),
		"More detail, same collision")
	var people: Array[SaltActor] = []
	for side in [Tuning.CT, Tuning.T, Tuning.CT]:
		var actor := SaltActor.new()
		actor.configure(people.size(), side, "Test", true)
		market.add_child(actor)
		actor.spawn(market.layout.starts[side][people.size()], 0)
		people.append(actor)
	check(people[0].model.head.mesh == people[2].model.head.mesh
		and people[1].model.head.mesh != people[0].model.head.mesh, "Two distinct shared outfits")
	for side in 2:
		var actor := people[side]
		var model := actor.model
		model.set_full_shadows(false)
		check(model.shade.visible and model.head.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			and model.feet[0].cast_shadow == model.head.cast_shadow, "Contact-only shadow side %d" % side)
		model.set_full_shadows(true)
		check(model.head.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			and model.motes.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
			"Full model shadow without particle shadows side %d" % side)
		var low := INF
		var high := -INF
		var left := INF
		var right := -INF
		for i in 90:
			model.pose(Tuning.SPEED / 60, false, 0, 0, false)
			for foot in model.feet:
				var height := foot.global_position.y - actor.global_position.y
				low = minf(low, height)
				high = maxf(high, height)
			var nearest := minf(model.feet[0].global_position.y, model.feet[1].global_position.y) - actor.position.y
			left = minf(left, nearest)
			right = maxf(right, nearest)
		check(low >= 0.095 and high > 0.24 and left >= 0.095 and right < 0.13, "Grounded stride side %d" % side)
		for i in 8:
			model.pose(0, true, 0, 0, false)
		var crown := model.head.global_position.y + model.head.get_aabb().end.y * model.torso.scale.y
		check(crown - actor.position.y <= 1.2 and model.head.position.y > 0.65, "Crouched silhouette side %d" % side)
		actor.eliminate()
		check(actor.hp == 0 and actor.collision_layer == 0 and actor.shape.disabled
			and model.is_physics_processing(), "Exit animation never blocks side %d" % side)
		await frames(40)
		check(not model.visible and not model.is_physics_processing(), "Exit finished side %d" % side)
		actor.spawn(market.layout.starts[side][0], PI)
		check(model.visible and not model.motes.visible and model.scale == Vector3.ONE
			and actor.hp == 100 and not actor.shape.disabled, "Respawn resets pose side %d" % side)
	for sample: AudioStreamWAV in [MatchFeedback.AWAKEN, MatchFeedback.HOLD, MatchFeedback.COUNTDOWN,
			MatchFeedback.EXPIRE, MatchFeedback.REST, MatchFeedback.DIAL]:
		check(sample.get_length() > 0.08 and sample.mix_rate == 22050, "Cue " + sample.resource_path.get_file())
	market.queue_free()
	await tree.process_frame
	return true
