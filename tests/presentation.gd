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
	check(sun.get_size() == Vector2(3072, 3072) and shade.get_size() == Vector2(896, 960),
		"Daylight and ground masks cover all of Whitewell")
	_streets(market)
	_plant_markers(market)
	_particles(market)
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
	var compat := RenderingServer.get_current_rendering_method() == "gl_compatibility"
	var high_mode := DirectionalLight3D.SHADOW_ORTHOGONAL if compat else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	check(day.sun.directional_shadow_mode == high_mode and not day.sun.directional_shadow_blend_splits
		and day.sun.directional_shadow_max_distance == (38.0 if compat else 52.0)
		and view.msaa_3d == Viewport.MSAA_2X and view.mesh_lod_threshold < 1.0,
		"High uses the renderer-specific shadow budget, detailed LOD and MSAA")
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
	_weight_transfer()
	_batch_skin(people[0].model, people[2].model)
	_operator_quality(people)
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
		check(valid and model.get_bone_count() == OperatorRig.Joint.size() and model.body.mesh.get_surface_count() == 1,
			"One shared skin, normalized weights and valid bones side %d" % side)
		check(blends.has_all([OperatorRig.Joint.SUPPORT, OperatorRig.Joint.FIRING, OperatorRig.Joint.KNEE_L, OperatorRig.Joint.KNEE_R,
			OperatorRig.Joint.PELVIS, OperatorRig.Joint.SPINE]), "Blended cloth across joints side %d" % side)
		model.set_full_shadows(false)
		check(model.shade.visible and model.body.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			and model.carried.cast_shadow == model.body.cast_shadow, "Contact-only shadow side %d" % side)
		model.set_full_shadows(true)
		check(model.body.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			and model.shield_marker.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
			"Full model shadow without marker shadows side %d" % side)
		_equipment_pose(model, side)
		_squad_bolt(actor)
		_stride(model, side, Vector3.FORWARD, Tuning.WALK_SPEED, false)
		_stride(model, side, Vector3.FORWARD, Tuning.SPEED, false)
		_stride(model, side, Vector3.BACK, Tuning.SPEED, false)
		_stride(model, side, Vector3.RIGHT, Tuning.SPEED, false)
		_stride(model, side, Vector3.FORWARD, Tuning.LOW_SPEED, true)
		_neck_limits(model)
		_pivot(model, side)
		model.pose(0, false, PI, 0, true, 0.0, 0, true)
		check(model.shield_marker.visible and not model.shade.visible, "Airborne protected pose side %d" % side)
		for i in Stride.STANCE_TICKS:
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
	await _cadence(people[0])
	await _on_ramps(people[0], market.layout)
	var wind := _field_sound(market, people[0])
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
	# Fixed FPS advances faster than the real mixer. Wait for the last
	# ambient playback to be released instead of sleeping a fixed duration.
	var deadline := Time.get_ticks_msec() + 2000
	while wind.get_ref() and Time.get_ticks_msec() < deadline:
		await tree.process_frame
	check(wind.get_ref() == null, "Mixer releases the wind playback on scene exit")
	return true


# Inspect the final Skeleton3D poses. Comparing the input transforms alone
# misses shearing lost during Godot's decomposition of scaled parent bones.
func _equipment_pose(model: RunnerModel, side: int) -> void:
	var distinct := {}
	for kind in Weapons.Kind.size():
		var label := "%s/%d" % [Weapons.CODES[kind], side]
		var miss := 0.0
		var aligned := true
		for low: bool in [false, true]:
			for pitch: float in [-0.26, 0.0, 0.26]:
				model.respawn(0.0)
				for tick in 24:
					model.pose(0.0, low, 0.0, 0, false, pitch, 0, false, Vector3.FORWARD, kind, 0.0, true)
				var arms := model.get_bone_global_pose(OperatorRig.Joint.ARMS)
				var head := model.get_bone_global_pose(OperatorRig.Joint.HEAD)
				aligned = aligned and arms.is_equal_approx(model.carried.transform)
				aligned = aligned and head.basis.get_scale().is_equal_approx(Vector3.ONE)
				if kind != Weapons.Kind.KNIFE:
					var sight := OperatorRig.REAR_SIGHT if kind == Weapons.Kind.PISTOL else OperatorRig.OPTIC
					var offset := arms.inverse() * (head * OperatorRig.EYE) - sight
					miss = maxf(miss, Vector2(offset.x, offset.y).length())
		# The minimum radius under a 50/50 blend of two rigid rotations
		# is cos(turn/2). Guard against pinching the elbow on a short grip.
		var relative := model.get_bone_pose_rotation(OperatorRig.Joint.SUPPORT)
		check(absf(relative.w) > 0.69, "Keep at least 69% of the sleeve radius " + label)
		check(aligned, "Unscaled skull and grip locked to the weapon " + label)
		if kind != Weapons.Kind.KNIFE:
			check(miss < 0.005, "Aimed eye within 5 mm of the sight axis " + label)
			var tip := model.carried.mesh.get_aabb().position.z
			check(absf(model.hand.position.z - tip) < 0.003, "Flash at the muzzle of the rendered mesh " + label)
			_carried_reload(model, kind, label)
		distinct[model.carried.mesh] = true
	check(distinct.size() == Weapons.Kind.size(), "A distinct carried mesh for each weapon side %d" % side)
	model.respawn(0.0)


func _carried_reload(model: RunnerModel, kind: int, label: String) -> void:
	var arrays := model.carried.mesh.surface_get_arrays(0)
	var mask: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var foot: Vector3 = OperatorRig.FLOORPLATE[kind]
	var marked := 0
	var nearest := INF
	var valid := mask.size() == vertices.size()
	for i in mask.size():
		if mask[i].x > 0.5:
			marked += 1
			var gap := vertices[i].distance_to(foot)
			nearest = minf(nearest, gap)
			valid = valid and gap < 0.16
	check(valid and nearest < 0.045 and marked < mask.size() / 2, "Magazine mask excludes the receiver " + label)

	var total: int = Weapons.RELOAD[kind]
	var grip := Vector3.INF
	var travel := 0.0
	var locked := true
	var thickness := 1.0
	for elapsed in total + 1:
		model.pose(0, false, 0, 0, false, 0, total - elapsed, false, Vector3.ZERO, kind)
		var forearm := model.get_bone_pose(OperatorRig.Joint.SUPPORT)
		thickness = minf(thickness, absf(forearm.basis.get_rotation_quaternion().w))
		var t := float(elapsed) / total
		if t <= 0.22 or t >= 0.64:
			locked = locked and model._magazine_shift == Vector3.ZERO
			continue
		var shift: Vector3 = model.carried.get_instance_shader_parameter(&"magazine_shift")
		travel = maxf(travel, -shift.y)
		var anchor := forearm * (OperatorRig.FOREND - OperatorRig.ELBOW) - foot - shift
		if grip == Vector3.INF:
			grip = anchor
		locked = locked and anchor.distance_to(grip) < 0.0001
	check(locked and travel > 0.1 and grip.length() < 0.044, "Hand stays on the moving floorplate " + label)
	check(thickness > 0.69, "Preserve sleeve radius through the reload " + label)
	model.pose(0, false, 0, 0, false, 0, total / 2, false, Vector3.ZERO, kind)
	model.pose(0, false, 0, 0, false, 0, 0, false, Vector3.ZERO, Weapons.Kind.KNIFE)
	model.pose(0, false, 0, 0, false, 0, 0, false, Vector3.ZERO, kind)
	check(model.carried.get_instance_shader_parameter(&"magazine_shift") == Vector3.ZERO,
		"Reseat the magazine after switching weapons " + label)
	model.pose(0, false, 0, 0, false, 0, total / 2, false, Vector3.ZERO, kind)
	model.respawn(0)
	check(model.carried.get_instance_shader_parameter(&"magazine_shift") == Vector3.ZERO,
		"Reseat the magazine on respawn " + label)
	model.pose(0, false, 0, 0, false, 0, 0, false, Vector3.ZERO, kind)


func _squad_bolt(actor: SaltActor) -> void:
	var model := actor.model
	var start := actor.position
	var gear := actor.weapon
	var grip := OperatorRig.GRIP - OperatorRig.RIGHT_ELBOW
	gear.primary = Weapons.Kind.SNIPER
	for tier in 3:
		var label := "%d/%d" % [actor.team, tier]
		model.apply_quality(tier)
		actor.spawn(start, 0)
		var command := ActorCommand.new()
		var valid := true
		var locked := true
		for tick in Weapons.BOLT_END + 1:
			command.fire = tick == 0
			command.trigger = command.fire
			actor.simulate(command, 1.0 / Tuning.HZ)
			var hand := model.get_bone_pose(OperatorRig.Joint.FIRING) * grip
			var support := model.get_bone_pose(OperatorRig.Joint.SUPPORT)
			valid = valid and support.origin.distance_to(OperatorRig.ELBOW) < 0.0001
			if tick >= Weapons.BOLT_LIFT and tick <= 47:
				var handle := model._bolt_pose * OperatorRig.BOLT_KNOB
				valid = valid and hand.distance_to(handle) < 0.0001
			if tick == 26:
				var shift: Vector3 = model.carried.get_instance_shader_parameter(&"bolt_shift")
				var turn: Vector2 = model.carried.get_instance_shader_parameter(&"bolt_turn")
				locked = is_equal_approx(shift.z, 0.054) and turn.y > 0.5
			if tick == Weapons.BOLT_END:
				locked = locked and model._bolt_pose == Transform3D.IDENTITY and hand.distance_to(OperatorRig.GRIP) < 0.0001
		check(valid and gear.ammo == 4, "Firing hand follows the handle while the support stays fixed " + label)
		check(locked, "Carried SR-5 extracts, locks and returns to the grip " + label)
		var arrays := model.carried.mesh.surface_get_arrays(0)
		var mask: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var marked := 0
		for i in mask.size():
			if mask[i].y > 0.5:
				marked += 1
				valid = valid and mask[i].x == 0 and points[i].distance_to(OperatorRig.BOLT_KNOB) < 0.09
		check(valid and marked > 0 and model.carried.mesh.get_surface_count() == 1,
			"Handle and magazine move independently on one surface " + label)
		# Interrupt an extraction before the skin is uploaded. Only the final
		# pose of a catch-up batch should reach the next weapon.
		model.batch_skin = true
		model.pose(0, false, 0, 52, false, 0, 0, false, Vector3.ZERO, gear.kind, 0, true, 0, 26)
		command.slot = Weapons.Slot.BLADE
		actor.simulate(command, 1.0 / Tuning.HZ)
		model.present(Transform3D(Basis.IDENTITY, actor.position + Vector3.BACK * 3.0))
		var released := model.get_bone_pose(OperatorRig.Joint.FIRING) * grip
		check(gear.kind == Weapons.Kind.KNIFE and model._bolt_pose == Transform3D.IDENTITY
			and released.distance_to(OperatorRig.GRIP) < 0.0001, "Stowing the SR-5 clears the handle and right wrist " + label)
		model.batch_skin = false
	gear.primary = Weapons.Kind.RIFLE
	model.apply_quality(0)
	actor.spawn(start, 0)


func _particles(market: MarketMap) -> void:
	var fx := MarketParticles.new(true, 0)
	market.add_child(fx)
	var spot := Vector3(65.5, 1.68, 8.0)
	for quality in 3:
		fx.apply_quality(quality)
		fx.detonate(spot)
		check(fx.visible and fx.global_position == spot and fx.is_processing()
			and fx.multimesh.instance_count == MarketParticles.BLAST_COUNT[quality],
			"Fixed burst budget and placement %d" % quality)
		fx.clear()
		check(not fx.visible and not fx.is_processing(), "Burst goes idle between rounds %d" % quality)
	fx.free()
	var prefs := Preferences.new()
	prefs.apply(tree.root, false)
	var session := MatchController.new()
	session.setup(prefs, Tuning.T, 1)
	session.camera = Camera3D.new()
	session.add_child(session.camera)
	for quality in [0, 1, 2, 1, 0]:
		session._configure_dust(quality)
		check(session._dust == null if quality == 0 else
			session._dust.multimesh.instance_count == MarketParticles.DUST_COUNT[quality],
			"Wind resets cleanly when switching quality %d" % quality)
	session._configure_dust(1)
	session._blast = MarketParticles.new(true, 1)
	session.add_child(session._blast)
	session._blast.set_process(true)
	session._finish()
	check(not session._dust.is_processing() and not session._blast.is_processing(),
		"Results stop both particle clocks")
	session.free()


func _plant_markers(market: MarketMap) -> void:
	for index in 2:
		var marker := market.get_node("Zones").get_child(index) as Node3D
		var beacon := ZoneBeacon.new()
		beacon.build(marker, index, market.layout)
		var ring := marker.get_child(0) as MeshInstance3D
		check(not beacon.visible and is_equal_approx(ring.get_aabb().size.x * ring.scale.x, Tuning.PLANT_RADIUS * 2.0)
			and marker.has_node("TerraceRing"), "Expanded site ring reaches the terrace %d" % index)
		var triangles := 0
		for quality in 3:
			beacon.apply_quality(quality)
			var mesh := beacon._shell.mesh as ArrayMesh
			var count := mesh.surface_get_array_index_len(0) / 3
			var box := mesh.get_aabb()
			check(count > triangles and mesh.get_surface_count() == 1 and box.size.x > 0.8
				and box.size.y > 0.35 and box.position.y > -0.001,
				"Sealed capsule preserves its silhouette in one draw %d/%d" % [index, quality])
			triangles = count
		var center := market.layout.zone_center(index)
		var point := center + Vector3(3.5, 0, -4.6 if index == 0 else 4.6)
		point.y = market.layout.elevation(point.x, point.z)
		beacon.refresh(index, 1, point)
		check(point.y > 0.0 and beacon.visible and beacon.global_position.is_equal_approx(point),
			"Plate follows the position and elevation of the installation %d" % index)
		beacon.refresh(-1, 2)
		check(not beacon.visible, "Plate is hidden during the next opening %d" % index)
		for id: String in market.layout.source.site_pools[index]:
			market.layout.active_sites[index] = id
			marker.position = market.layout.zone_center(index)
			beacon.reset_site()
			check(marker.get_node("TerraceRing").visible == (id == market.layout.source.zones[index]),
				"Paint follows the active terrain at " + id)
		market.layout.active_sites[index] = market.layout.source.zones[index]
		marker.position = center
		beacon.reset_site()


func _weight_transfer() -> void:
	var gait := OperatorGait.new()
	gait.reset(0.0)
	var stride := Tuning.SPEED / Tuning.HZ
	for i in 24:
		gait.update(stride, false, 0.0, Vector3.FORWARD * stride, Vector3.UP, false, -1, 0.0)
	check(gait.lean.y > 0.0, "Forward weight transfer on acceleration")
	for i in 4:
		gait.update(0, false, 0.0, Vector3.ZERO, Vector3.UP, false, -1, 0.0)
	check(gait.lean.y < 0.0, "Brake into the trailing leg")
	gait.update(0, false, 0.0, Vector3.DOWN * 0.09, Vector3.UP, true, -1, 0.0)
	gait.update(0, false, 0.0, Vector3.ZERO, Vector3.UP, false, -1, 0.0)
	check(gait.landing > 0.95 and gait.hips.y < OperatorRig.HIP, "Absorb a landing at the hips")
	for i in 18:
		gait.update(stride, false, (i + 1) * Tuning.TURN_PER_TICK, Vector3.RIGHT * stride, Vector3.UP, false, -1, 0.0)
	check(gait.turn > 0.9 and gait.landing == 0.0, "Torso follows the turn and landing recovers")
	gait.reset(PI)
	check(gait.lean == Vector2.ZERO and gait.turn == 0.0 and gait.landing == 0.0, "Clear momentum on respawn")


func _batch_skin(reference: RunnerModel, batched: RunnerModel) -> void:
	var behind := Transform3D(Basis.IDENTITY, batched.global_position + Vector3.FORWARD * 5)
	var facing := Transform3D(Basis.IDENTITY, batched.global_position + Vector3.BACK * 5)
	var outside := Transform3D(Basis.IDENTITY, batched.global_position + Vector3(22, 0, 4))
	batched.batch_skin = true
	for quality in 3:
		for model: RunnerModel in [reference, batched]:
			model.apply_quality(quality)
			model.respawn(0.0)
		var identical := true
		var timely := true
		for i in 240:
			for model: RunnerModel in [reference, batched]:
				model.pose(0.06, i % 80 > 50, i * 0.02, i % 7, false, 0.02, i % 30,
					i % 65 < 5, Vector3.FORWARD * 0.06, Weapons.Kind.PISTOL)
			timely = timely and reference.hand.transform == batched.hand.transform \
				and reference.carried.transform == batched.carried.transform
			if i % 3 == 2:
				batched.present(behind)
				timely = timely and batched._pending_skin == (quality == 0)
				batched.present(outside, Vector2(1.4, 0.78))
				timely = timely and batched._pending_skin == (quality == 0)
				batched.present(facing, Vector2(1.4, 0.78))
				for bone in batched.get_bone_count():
					identical = identical and batched.get_bone_pose(bone) == reference.get_bone_pose(bone)
		check(timely, "Keep the muzzle current on every tick, including behind the camera %d" % quality)
		check(identical, "All joint poses match on the first visible frame after catch-up %d" % quality)
	batched.batch_skin = false
	for model: RunnerModel in [reference, batched]:
		model.apply_quality(0)
		model.respawn(0.0)


func _streets(market: MarketMap) -> void:
	var nav: NavigationMesh = market.get_node("Navigation").navigation_mesh
	var world := market.get_node("Environment")
	var collisions := world.get_children()
	var counts: Array[int] = []
	var released: Array[WeakRef] = []
	for quality in [0, 1, 2, 0]:
		market.apply_quality(quality)
		var count := 0
		var valid: bool = market._extras.size() == quality and world.get_children() == collisions
		valid = valid and market.get_node("Navigation").navigation_mesh == nav
		for layer in market._extras:
			for part in layer.get_children():
				if not part is MeshInstance3D:
					valid = false
					continue
				var mesh := part.mesh as ArrayMesh
				count += mesh.surface_get_array_index_len(0) / 3
				released.append(weakref(mesh))
				valid = valid and mesh.get_aabb().position.y >= 3.0 and part.visibility_range_end > 0
				valid = valid and part.get_child_count() == 0
			valid = valid and layer.get_child_count() <= 20
		check(valid, "Decor is batched above play and preserves collision and navigation %d" % quality)
		counts.append(count)
	print("OPTIONAL_GEOMETRY ", counts)
	check(counts[0] == 0 and counts[1] > 0 and counts[2] > counts[1] and counts[3] == 0,
		"Tier-specific street geometry is detached again on low")
	check(released.all(func(ref: WeakRef) -> bool: return ref.get_ref() == null),
		"Optional vertex buffers released")


func _operator_quality(people: Array[SaltActor]) -> void:
	var previous := Vector2i.ZERO
	var first := people[0].model
	first.pose(0.072, false, 0.4, 0, false)
	var left_foot := first.get_bone_global_pose(OperatorRig.Joint.FOOT_L)
	var skeleton := first.body.skin
	for quality in 3:
		for actor in people:
			actor.model.apply_quality(quality)
		for side in 2:
			var skin := people[side].model.body.mesh as ArrayMesh
			var count := skin.surface_get_array_index_len(0) / 3
			check(count > previous[side] and skin.get_surface_count() == 1 and
				skin.surface_get_arrays(0)[Mesh.ARRAY_WEIGHTS].size() == 4 * skin.surface_get_array_len(0),
				"Increasing single-surface character geometry %d/%d" % [quality, side])
			previous[side] = count
		check(first.body.skin == skeleton and first.body.mesh == people[2].model.body.mesh
			and first.get_bone_global_pose(OperatorRig.Joint.FOOT_L).is_equal_approx(left_foot),
			"Quality switch preserves pose and sharing %d" % quality)
	var previous_detail: WeakRef = weakref(first.body.mesh)
	for actor in people:
		actor.model.apply_quality(Preferences.Quality.LOW)
	check(previous_detail.get_ref() == null, "Unused detailed character buffers released")


# Measure the final bones, including the boot rotating about its toe/heel.
func _sole(foot: Transform3D, normal: Vector3, ground: Vector3) -> float:
	var heel := normal.dot((foot * OperatorGait.HEEL) - ground)
	var toe := normal.dot((foot * OperatorGait.TOE) - ground)
	return minf(heel, toe)


func _stride(model: RunnerModel, side: int, heading: Vector3, speed: float, low: bool) -> void:
	var label := "%d %s %.1f m/s" % [side, str(heading), speed]
	model.respawn(0)
	var step := heading * speed / Tuning.HZ
	var previous: Array[Vector3] = [Vector3.INF, Vector3.INF]
	var worst := 0.0
	var steady := 0
	var height := 0.0
	var clearance := INF
	var kneepad := INF
	var head_error := 0.0
	var neck_gap := 0.0
	var flight := 0
	var longest := 0
	var sides := 0.0
	for tick in 180:
		model.pose(step.length(), low, 0, 0, false, 0, 0, false, step)
		var contact := false
		for i in 2:
			var foot := model.get_bone_global_pose(OperatorRig.Joint.FOOT_L + i)
			var sole := _sole(foot, Vector3.UP, Vector3.ZERO)
			contact = contact or sole < 0.002
			clearance = minf(clearance, sole)
			height = maxf(height, foot.origin.y)
			sides = maxf(sides, absf(foot.origin.x))
			var knee := model.get_bone_global_pose(OperatorRig.Joint.KNEE_L + i)
			kneepad = minf(kneepad, knee.origin.y)
			if tick >= 40 and absf(foot.origin.y - 0.098) < 0.0015 and absf(foot.basis.z.y) < 0.01:
				var world := foot.origin + step * tick
				if previous[i].is_finite():
					worst = maxf(worst, world.distance_to(previous[i]))
					steady += 1
				previous[i] = world
			else:
				previous[i] = Vector3.INF
		flight = 0 if contact else flight + 1
		longest = maxi(longest, flight)
		if tick >= 5:
			var head := model.get_bone_global_pose(OperatorRig.Joint.HEAD)
			head_error = maxf(head_error, head.origin.distance_to(HitZones.center(model.gait.drop)))
			neck_gap = maxf(neck_gap, _neck_gap(model))
	print("GAIT ", label, " flat=", steady, " slip=", worst, " flight=", longest,
		" low=", clearance, " knee=", kneepad, " head=", head_error)
	check(steady >= 20 and worst < 0.002, "Stable contact " + label)
	check(clearance > -0.002 and kneepad > 0.145, "Boots and knees clear floor " + label)
	check(neck_gap < 0.001, "Neck follows jacket within 1 mm " + label)
	check(head_error < 0.047, "Visible head follows hit zone " + label)
	if speed == Tuning.SPEED:
		check(height > 0.24 and longest in range(3, 9), "Bounded running flight " + label)
	else:
		check(height > 0.15 and longest == 0, "No hovering during walk " + label)
	if heading == Vector3.RIGHT:
		check(sides > 0.25, "Lateral step " + label)


func _neck_limits(model: RunnerModel) -> void:
	model.respawn(0)
	var drift := 0.0
	var miss := 0.0
	for tick in 240:
		var yaw := 0.9 * sin(tick * 0.11)
		var travel := Vector3.FORWARD.rotated(Vector3.UP, yaw + 0.79) * Tuning.SPRINT_SPEED / Tuning.HZ
		if tick % 75 > 30:
			travel = Vector3.ZERO
		if tick % 20 == 0:
			model.react()
		model.pose(travel.length(), tick % 100 < 50, yaw, tick % 8, false,
			1.4 * sin(tick * 0.042), 0, tick < 40, travel)
		var head := model.get_bone_global_pose(OperatorRig.Joint.HEAD)
		drift = maxf(drift, _neck_gap(model))
		miss = maxf(miss, head.origin.distance_to(HitZones.center(model.gait.drop)))
	check(drift < 0.001 and miss < 0.09, "Neck and hit zone survive sprint, stop, pitch and flinch")
	model.respawn(0)


func _neck_gap(model: RunnerModel) -> float:
	var spine := model.get_bone_global_pose(OperatorRig.Joint.SPINE)
	var head := model.get_bone_global_pose(OperatorRig.Joint.HEAD)
	var collar: Vector3 = OperatorRig.REST[OperatorRig.Joint.HEAD] + RunnerModel.NECK
	return (head * RunnerModel.NECK).distance_to(spine * collar)


func _pivot(model: RunnerModel, side: int) -> void:
	var valid := true
	var yaw := 0.0
	for tick in 121:
		if tick < 80:
			yaw += Tuning.TURN_PER_TICK
		var step := Vector3.FORWARD * Tuning.SPEED / Tuning.HZ if tick < 32 else Vector3.ZERO
		model.pose(step.length(), tick >= 49 and tick <= 96, yaw, 0, false, 0, 0, false, step)
		valid = valid and _neck_gap(model) < 0.001
		for i in 2:
			var knee := model.get_bone_global_pose(OperatorRig.Joint.KNEE_L + i)
			var boot := model.get_bone_global_pose(OperatorRig.Joint.FOOT_L + i)
			valid = valid and knee.origin.y > 0.141 and boot.is_finite()
			valid = valid and _sole(boot, Vector3.UP, Vector3.ZERO) > -0.002
			if tick == 120:
				valid = valid and absf(boot.origin.y - 0.098) < 0.001
	check(valid, "Turn, crouch and stop without knee clipping side %d" % side)


func _field_sound(market: MarketMap, actor: SaltActor) -> WeakRef:
	var recorded := MatchFeedback.HANDLING.slice(1, 6) + MatchFeedback.HANDLING.slice(7) + [
		MatchFeedback.STRIKE, MatchFeedback.LAND]
	recorded.append_array(MatchFeedback.DISTANT_REPORTS)
	for takes: Array in MatchFeedback.REPORTS + MatchFeedback.ROOM_REPORTS + MatchFeedback.STEPS + MatchFeedback.CONTACTS + [MatchFeedback.FLYBYS]:
		check(takes.size() == 3 and takes[0].data != takes[1].data and takes[1].data != takes[2].data
			and takes[2].data != takes[0].data, "Three takes " + takes[0].resource_path.get_file())
		recorded.append_array(takes)
	for sample: AudioStreamWAV in recorded:
		check(sample.get_length() > 0.08 and sample.mix_rate == 44100 and not sample.stereo
			and sample.format == AudioStreamWAV.FORMAT_16_BITS, "Recording " + sample.resource_path.get_file())
	check(MatchFeedback.HANDLING[Loadout.Cue.DRAW] != MatchFeedback.DRAW, "Equip is distinct from tie")
	check(AudioServer.get_bus_effect_count(0) == 1 and AudioServer.get_bus_effect(0, 0) is AudioEffectHardLimiter,
		"Peak limiter active on Master")
	var sounds := [MatchFeedback.HANDLING[Loadout.Cue.SLASH], MatchFeedback.AWAKEN, MatchFeedback.HOLD,
		MatchFeedback.COUNTDOWN, MatchFeedback.DETONATION, MatchFeedback.REST, MatchFeedback.DIAL]
	for sample: AudioStreamWAV in sounds:
		check(sample.get_length() > 0.08 and sample.mix_rate == 22050, "Cue " + sample.resource_path.get_file())
	var fx := MatchFeedback.new()
	market.add_child(fx)
	fx.layout = market.layout
	var mask := MatchFeedback.FOOTING
	check(mask.get_size() == market.layout.size and mask.get_true_bit_count() > 0,
		"Footing covers the same market as the ground shader")
	var materials := [false, false]
	for y in mask.get_size().y:
		for x in mask.get_size().x:
			var surface := int(mask.get_bit(x, y))
			if not materials[surface] and market.layout.walkable(x, y + MarketLayout.NORTH):
				actor.position = Vector3(x + 0.5, 0.01, y + 0.5 + MarketLayout.NORTH)
				materials[surface] = fx._step(actor, 20) in MatchFeedback.STEPS[surface]
		if materials[0] and materials[1]:
			break
	check(materials[0] and materials[1], "Footsteps match stone and sand")
	actor.landed = true
	check(fx._step(actor, 21) == MatchFeedback.LAND, "Landing replaces a simultaneous step")
	actor.landed = false
	actor.position = Vector3(49.5, 0.01, 40)
	# The central well is centered at x=54. Both shots are in hearing range.
	fx._at(MatchFeedback.REPORTS[0][0], Vector3(58.5, 1.6, 40), actor, 15.0, -8.0, 1.0)
	fx._at(MatchFeedback.REPORTS[0][0], Vector3(49.5, 1.6, 37), actor, 15.0, -8.0, 1.0)
	var shaded := fx._world[0]
	var direct := fx._world[1]
	check(shaded.volume_db < direct.volume_db and
		shaded.attenuation_filter_cutoff_hz < direct.attenuation_filter_cutoff_hz, "Well damps distant reports")
	var count := fx._world_index
	fx._at(MatchFeedback.STEPS[0][0], Vector3(88.5, 0.2, 40), actor, 15.0, -8.0, 1.0)
	check(count == fx._world_index, "Out-of-range sound does not claim a voice")
	var wind: WeakRef = weakref(fx._wind.get_stream_playback())
	fx.free()
	return wind


func _cadence(actor: SaltActor) -> void:
	var cmd := ActorCommand.new()
	var contact := true
	var counts := PackedInt32Array()
	# Start west of the new courtyard barricades. The longest run needs
	# 22 unobstructed metres for three seconds of accelerated motion.
	for kind in 4:
		actor.spawn(Vector3(20, 0.01, 39), -PI / 2)
		cmd.clear()
		cmd.yaw = actor.yaw
		cmd.walk = kind == 1
		cmd.crouch = kind == 2
		cmd.sprint = kind == 3
		cmd.move = Vector3.RIGHT
		var heard := 0
		for tick in (180 if cmd.sprint else 120):
			await tree.physics_frame
			actor.simulate(cmd, 1.0 / Tuning.HZ)
			if actor.stepped:
				heard += 1
				var leg := floori(actor.step_cycle)
				var boot := actor.model.get_bone_global_pose(OperatorRig.Joint.FOOT_L + leg)
				contact = contact and absf(_sole(boot, Vector3.UP, Vector3.ZERO)) < 0.002
		counts.append(heard)
	print("CADENCE ", counts)
	check(counts[0] == 8 and contact, "Eight audible steps match eight contacts over a two-second run")
	check(counts[3] == 13 and contact and actor.sprinting, "Thirteen contacts over a three-second sprint")
	check(counts[1] == 0 and counts[2] == 0, "No footstep cue in walk and crouch")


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
			var planted := INF
			for i in 2:
				var foot := rig.global_transform * rig.get_bone_global_pose(OperatorRig.Joint.FOOT_L + i)
				var clearance := _sole(foot, normal, surface)
				planted = minf(planted, clearance)
				aligned = aligned and foot.basis.y.dot(normal) > 0.99 and clearance >= -0.012
			worst = maxf(worst, absf(planted))
		print("RAMP side=", side, " contact error=", worst, " aligned=", aligned)
		check(worst < 0.012 and aligned, "Ankles and soles follow slope %d" % side)
		cmd.yaw = -PI * side * 0.5
		cmd.crouch = false
		cmd.move = Vector3.RIGHT * side
		worst = 0.0
		var contacts := 0
		var flight := 0
		var longest := 0
		for step in 16:
			await tree.physics_frame
			actor.simulate(cmd, 1.0 / Tuning.HZ)
			var normal := actor.get_floor_normal()
			var surface := Vector3(x, t.height * 0.5, t.center().z)
			var planted := INF
			for leg in 2:
				var foot := rig.global_transform * rig.get_bone_global_pose(OperatorRig.Joint.FOOT_L + leg)
				planted = minf(planted, _sole(foot, normal, surface))
			worst = maxf(worst, -planted)
			contacts += int(planted < 0.012)
			flight = 0 if planted < 0.012 else flight + 1
			longest = maxi(longest, flight)
		print("RAMP_RUN side=", side, " depth=", worst, " contact=", contacts, " flight=", longest)
		check(worst < 0.012 and contacts >= 6 and longest <= 8,
			"Uphill stride lands and never sinks into grade %d" % side)
