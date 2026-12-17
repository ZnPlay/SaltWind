extends "res://tests/suite.gd"


func run() -> bool:
	var market: MarketMap = preload("res://game/maps/whitewell.tscn").instantiate()
	tree.root.add_child(market)
	await frames(3)
	check(market.valid, "Market data matches scene")
	var light: LightmapGI = market.get_node("Lightmap")
	check(light.light_data == null, "No lightmap upload on a low preset start")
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
	for id in ["lime", "render", "lime_normal", "setts", "sett_normal", "dust"]:
		var texture := load("res://assets/materials/" + id + ".jpg") as Texture2D
		check(texture != null and texture.get_size() == Vector2(1024, 1024), "1K material " + id)
	var sun := load("res://assets/materials/sun.res") as Texture2D
	var shade := load("res://assets/materials/district.res") as Texture2D
	check(sun.get_size() == Vector2(4096, 3072) and shade.get_size() == Vector2(896, 640),
		"Daylight and ground masks cover all of Whitewell")
	var geometry: int = market.get_node("Environment").get_child_count()
	market.apply_quality(Preferences.Quality.LOW)
	var trim: MeshInstance3D = market.get_node("Fittings").get_child(0)
	var low_range := trim.visibility_range_end
	var masonry: MeshInstance3D = market.get_node("Masonry")
	var low_material := masonry.get_active_material(0) as ShaderMaterial
	check(not light.visible and low_material.get_shader_parameter("sun_map") == sun
		and low_material.get_shader_parameter("district") == shade, "Static shadows on low")
	market.apply_quality(Preferences.Quality.MEDIUM)
	check(light.light_data != null and light.light_data.lightmap_textures.size() > 0, "Lightmap textures imported")
	var relief := masonry.get_active_material(0) as ShaderMaterial
	check(light.visible and relief != low_material and relief.get_shader_parameter("sett_normal") != null,
		"Medium uses LightmapGI and relief")
	var material_ref: WeakRef = weakref(relief)
	relief = null
	market.apply_quality(Preferences.Quality.LOW)
	check(material_ref.get_ref() == null, "Low releases the optional normal map material")
	check(masonry.get_active_material(0) == low_material and light.light_data == null,
		"Low restores original material and releases GI")
	market.apply_quality(Preferences.Quality.MEDIUM)
	check(trim.visibility_range_end > low_range and geometry == market.get_node("Environment").get_child_count(),
		"More detail, same collision")
	var mid_range := trim.visibility_range_end
	market.apply_quality(Preferences.Quality.HIGH)
	check(trim.visibility_range_end > mid_range and light.visible
		and geometry == market.get_node("Environment").get_child_count(), "High detail preserves physics")
	var day := WorldLight.new()
	tree.root.add_child(day)
	day.build(Preferences.Quality.LOW)
	var view := day.get_viewport()
	check(not day.sun.shadow_enabled and view.msaa_3d == Viewport.MSAA_DISABLED
		and view.mesh_lod_threshold == 2.0, "Low avoids dynamic shadows and multisampling")
	day.apply_quality(Preferences.Quality.MEDIUM)
	check(day.sun.shadow_enabled and day.sun.directional_shadow_mode == DirectionalLight3D.SHADOW_ORTHOGONAL
		and view.msaa_3d == Viewport.MSAA_DISABLED, "One shadow pass on medium")
	day.apply_quality(Preferences.Quality.HIGH)
	check(day.sun.directional_shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		and view.msaa_3d == Viewport.MSAA_2X and view.mesh_lod_threshold < 1.0, "High uses two splits, finer LOD and MSAA")
	day.apply_quality(Preferences.Quality.LOW)
	check(not day.sun.shadow_enabled and view.msaa_3d == Viewport.MSAA_DISABLED, "Switching back down resets MSAA and shadows")
	day.queue_free()
	var people: Array[SaltActor] = []
	for side in [Tuning.CT, Tuning.T, Tuning.CT]:
		var actor := SaltActor.new()
		actor.configure(people.size(), side, "Test", true)
		market.add_child(actor)
		actor.spawn(market.layout.starts[side][people.size()], 0)
		people.append(actor)
	check(people[0].model.body.mesh == people[2].model.body.mesh
		and people[1].model.body.mesh != people[0].model.body.mesh, "Two distinct shared outfits")
	for side in 2:
		var actor := people[side]
		var model := actor.model
		var arrays := model.body.mesh.surface_get_arrays(0)
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var valid: bool = weights.size() == arrays[Mesh.ARRAY_VERTEX].size() * 4 and weights.size() == bones.size()
		var blends := {}
		for i in range(0, bones.size(), 4):
			var total := 0.0
			for j in 4:
				total += weights[i + j]
				valid = valid and bones[i + j] >= 0 and bones[i + j] < model.get_bone_count()
			valid = valid and absf(total - 1.0) < 0.001
			if weights[i] > 0.01 and weights[i + 1] > 0.01:
				blends[bones[i + 1]] = true
		check(valid and model.get_bone_count() == 13 and model.body.mesh.get_surface_count() == 1,
			"One shared skin, normalized weights and valid bones side %d" % side)
		check(blends.has_all([OperatorRig.Joint.SUPPORT, OperatorRig.Joint.KNEE_L, OperatorRig.Joint.KNEE_R,
			OperatorRig.Joint.PELVIS, OperatorRig.Joint.SPINE]), "Blended cloth across joints side %d" % side)
		model.set_full_shadows(false)
		check(model.shade.visible and model.body.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			and model.carried.cast_shadow == model.body.cast_shadow, "Contact-only shadow side %d" % side)
		model.set_full_shadows(true)
		check(model.body.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			and model.shield_marker.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
			"Full model shadow without marker shadows side %d" % side)
		var low := INF
		var high := -INF
		var left := INF
		var right := -INF
		for i in 90:
			model.pose(Tuning.SPEED / 60, false, 0, 0, false)
			for leg in 2:
				var height := model.get_bone_global_pose(OperatorRig.Joint.FOOT_L + leg).origin.y
				low = minf(low, height)
				high = maxf(high, height)
			var nearest := minf(model.get_bone_global_pose(OperatorRig.Joint.FOOT_L).origin.y,
				model.get_bone_global_pose(OperatorRig.Joint.FOOT_R).origin.y)
			left = minf(left, nearest)
			right = maxf(right, nearest)
		print("STANCE y=", low, "..", high, " planted=", left, "..", right)
		check(low >= 0.095 and high > 0.24 and left >= 0.097 and right < 0.099, "Grounded stride side %d" % side)
		var side_span := 0.0
		var planted := true
		for i in 30:
			model.pose(Tuning.SPEED / 60, false, 0, 0, false, 0.0, 0, false, Vector3.RIGHT)
			var x := model.get_bone_global_pose(OperatorRig.Joint.FOOT_L).origin.x
			side_span = maxf(side_span,absf(x))
			for leg in 2:
				planted = planted and model.get_bone_global_pose(OperatorRig.Joint.FOOT_L + leg).origin.y >= 0.095
		check(planted and side_span > 0.25, "Sidestep follows movement without sinking side %d" % side)
		model.pose(0, false, PI, 0, true, 0.0, 0, true)
		check(model.shield_marker.visible and not model.shade.visible, "Airborne protected pose side %d" % side)
		for i in 8:
			model.pose(0, true, 0, 0, false)
		var crown: Vector3 = model.get_bone_global_pose(OperatorRig.Joint.HEAD) * (Vector3.UP * 0.162)
		check(crown.y <= 1.2 and crown.y > 0.96, "Crouched silhouette side %d" % side)
		actor.eliminate()
		check(actor.hp == 0 and actor.collision_layer == 0 and actor.shape.disabled
			and model.is_physics_processing(), "Exit animation never blocks side %d" % side)
		await frames(40)
		check(not model.visible and not model.is_physics_processing(), "Exit finished side %d" % side)
		actor.spawn(market.layout.starts[side][0], PI)
		check(model.visible and not model.shield_marker.visible and model.scale == Vector3.ONE
			and actor.hp == 100 and not actor.shape.disabled, "Respawn resets pose side %d" % side)
	await _on_ramps(people[0], market.layout)
	var sounds := MatchFeedback.REPORTS + MatchFeedback.HANDLING.slice(1) + [
		MatchFeedback.IMPACT, MatchFeedback.STRIKE, MatchFeedback.AWAKEN, MatchFeedback.HOLD,
		MatchFeedback.COUNTDOWN, MatchFeedback.EXPIRE, MatchFeedback.REST, MatchFeedback.DIAL]
	for sample: AudioStreamWAV in sounds:
		check(sample.get_length() > 0.08 and sample.mix_rate == 22050, "Cue " + sample.resource_path.get_file())
	var impacts := SurfaceImpacts.new()
	market.add_child(impacts)
	for i in 200:
		impacts.strike(Vector3(i * 0.01, 0, 0), Vector3.UP, true)
	check(impacts.get_child_count() == SurfaceImpacts.MARKS + SurfaceImpacts.BURSTS, "Bounded impact pools")
	impacts._process(0.23)
	impacts._process(0.23)
	check(not impacts.is_processing(), "No idle impact updates")
	impacts.clear()
	check(impacts.get_children().all(func(item: Node3D) -> bool: return not item.visible), "Clear impacts at round start")
	market.queue_free()
	await tree.process_frame
	return true


func _on_ramps(actor: SaltActor, layout: MarketLayout) -> void:
	var cmd := ActorCommand.new()
	var rig := actor.model
	for side: int in [1, -1]:
		cmd.clear()
		var t := layout.terraces[0]
		var x := t.rect.position.x + 2 if side == 1 else t.rect.end.x - 2
		actor.spawn(Vector3(x, t.height * 0.5 + 0.04, t.center().z), 0.0)
		var worst := 0.0
		var aligned := true
		for tick in 120:
			cmd.yaw = PI * 0.5 * (tick / 15)
			cmd.crouch = tick % 30 >= 15
			await tree.physics_frame
			actor.simulate(cmd, 1.0 / Tuning.HZ)
			if tick < 6:
				continue
			var normal := actor.get_floor_normal()
			var surface := Vector3(x, t.height * 0.5, t.center().z)
			for i in 2:
				var foot := rig.global_transform * rig.get_bone_global_pose(OperatorRig.Joint.FOOT_L + i)
				var clearance := normal.dot(foot.origin - surface)
				worst = maxf(worst, absf(clearance - 0.098))
				aligned = aligned and foot.basis.y.dot(normal) > 0.99
		print("RAMP side=", side, " ankle error=", worst, " aligned=", aligned)
		check(worst < 0.012 and aligned, "Ankles and soles follow slope %d" % side)
		cmd.yaw = -PI * side * 0.5
		cmd.crouch = false
		cmd.move = Vector3.RIGHT * side
		worst = 0.0
		for step in 16:
			await tree.physics_frame
			actor.simulate(cmd, 1.0 / Tuning.HZ)
			var normal := actor.get_floor_normal()
			var surface := Vector3(x, t.height * 0.5, t.center().z)
			var planted := INF
			for leg in 2:
				var foot := rig.global_transform * rig.get_bone_global_pose(OperatorRig.Joint.FOOT_L + leg)
				planted = minf(planted, normal.dot(foot.origin - surface))
			worst = maxf(worst, absf(planted - 0.098))
		print("RAMP_RUN side=", side, " ankle error=", worst)
		check(worst < 0.012, "Uphill running keeps one supporting foot on grade %d" % side)
