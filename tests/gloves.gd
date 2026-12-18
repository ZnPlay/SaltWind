extends "res://tests/suite.gd"

const DT := 1.0 / Tuning.HZ


func run() -> bool:
	var actor := SaltActor.new()
	actor.configure(0, Tuning.CT, "", false)
	tree.root.add_child(actor)
	actor.spawn(Vector3.ZERO, 0.0)
	var view := FieldView.new()
	tree.root.add_child(view)
	view.build(Tuning.CT)
	var triangles := Vector2i.ZERO
	for tier in 3:
		view.apply_quality(tier)
		for i in 2:
			var hand := view.primary if i else view.support
			var glove := hand.mesh as ArrayMesh
			var label := "%s/%d" % [hand.name, tier]
			check(glove.get_surface_count() == 1 and glove.get_blend_shape_count() == 4
				and glove.blend_shape_mode == Mesh.BLEND_SHAPE_MODE_NORMALIZED, label + " shared pattern")
			var count := glove.surface_get_array_index_len(0) / 3
			check(count > triangles[i], label + " additional geometry")
			triangles[i] = count
			var base := glove.surface_get_arrays(0)
			var indices: PackedInt32Array = base[Mesh.ARRAY_INDEX]
			check(_closed(indices, base[Mesh.ARRAY_VERTEX].size()), label + " watertight with no seams")
			check(_oriented(base, indices), label + " rest normals")
			var poses := glove.surface_get_blend_shape_arrays(0)
			for k in poses.size():
				check(_oriented(poses[k], indices), label + " " + str(glove.get_blend_shape_name(k)))
			if hand.left:
				check(_web_clear(poses[3][Mesh.ARRAY_VERTEX], indices, base[Mesh.ARRAY_TEX_UV2]),
					label + " device thumb clears the palm")
			if i == 1:
				var nearest := INF
				for p: Vector3 in poses[3][Mesh.ARRAY_VERTEX]:
					nearest = minf(nearest, p.distance_to(FieldHand.TIP))
				check(nearest < 0.001, label + " actual pointer touches the index reference")
		_operation(view, actor, tier)
		_rack(view, actor, tier)
		_clear_hands(view, actor, tier)
	_reload(view, actor)
	_scope(view, actor)
	view.free()
	actor.free()
	return true


func _scope(view: FieldView, actor: SaltActor) -> void:
	var rifle := actor.weapon
	rifle.primary = Weapons.Kind.SNIPER
	rifle.reset(42)
	view.update_view(actor, 1.0, DT)
	view.kick = 1.0
	rifle.delays[rifle.kind] = Weapons.INTERVAL[rifle.kind] - 28
	view.update_view(actor, 1.0, 0.2)
	check(not view.lens.visible and not view.primary.visible and not view.support.visible and view.kick == 0.0,
		"Scope hides the mesh without freezing recoil")
	view.update_view(actor, 0.84, DT)
	check(view.lens.visible and view.primary.visible and view.support.visible and not view.flash.visible
		and is_equal_approx(view.action.position.z, 0.054) and view.primary.get_blend_shape_value(1) > 0.9,
		"Exit the scope at the current bolt and hand positions")


func _closed(indices: PackedInt32Array, count: int) -> bool:
	# No duplicated opposite sheets or pinholes at a web. A single closed
	# spherical surface has V - E + F = 2, with two faces per edge.
	var edges: Dictionary[Vector2i, int] = {}
	for k in range(0, indices.size(), 3):
		for j in 3:
			var a := indices[k+j]
			var b := indices[k+(j+1)%3]
			var edge := Vector2i(mini(a, b), maxi(a, b))
			edges[edge] = edges.get(edge, 0) + 1
	if count - edges.size() + indices.size() / 3 != 2:
		return false
	for uses in edges.values():
		if uses != 2:
			return false
	return true


func _oriented(arrays: Array, indices: PackedInt32Array) -> bool:
	var p: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for k in range(0, indices.size(), 3):
		var a := indices[k]
		var b := indices[k+1]
		var c := indices[k+2]
		var face := (p[c] - p[a]).cross(p[b] - p[a])
		if not face.is_finite() or face.dot(n[a] + n[b] + n[c]) <= 0.0:
			return false
	return true


# The glove pattern places the thumb beyond the first 45 mm on its
# positive Y axis. Omit the saddle where thumb and palm share edges.
func _web_clear(p: PackedVector3Array, index: PackedInt32Array, uv: PackedVector2Array) -> bool:
	# Work in millimetres for the segment queries.
	var thumb := PackedVector3Array()
	var palm := PackedVector3Array()
	for i in range(0, index.size(), 3):
		var ids := Vector3i(index[i], index[i+1], index[i+2])
		var thumb_vertices := 0
		for j in 3:
			if uv[ids[j]].y * 224.0 - 72.0 > 45.1:
				thumb_vertices += 1
		if thumb_vertices in [1, 2]:
			continue
		var points := thumb if thumb_vertices == 3 else palm
		for j in 3:
			points.append(p[ids[j]] * 1000)
	if thumb.is_empty() or palm.is_empty():
		return false
	return _separate(thumb, palm)


func _separate(faces: PackedVector3Array, edges: PackedVector3Array) -> bool:
	var mesh := TriangleMesh.new()
	if not mesh.create_from_faces(faces):
		return false
	for k in range(0, edges.size(), 3):
		for j in 3:
			var contact := mesh.intersect_segment(edges[k+j], edges[k+(j+1) % 3])
			if not contact.is_empty():
				return false
	return true


func _operation(view: FieldView, actor: SaltActor, tier: int) -> void:
	var valid := true
	for i in FieldView.BUTTONS.size():
		var progress := 0.08 + (i + 0.67) * 0.92 / FieldView.BUTTONS.size()
		view.update_view(actor, 0.0, DT, progress)
		var tip := view.primary.transform * FieldHand.TIP
		var key := view.terminal.transform * view._key_center(FieldView.BUTTONS[i])
		valid = valid and view.terminal.visible and not view.lens.visible and tip.distance_to(key) < 0.001
		valid = valid and view.primary.get_blend_shape_value(3) > 0.99
	check(valid, "Nine aligned key presses on tier %d" % tier)
	view.kick = 1.0
	view.update_view(actor, 0.0, DT)
	check(not view.terminal.visible and view.lens.visible and view.flash.visible,
		"Release does not delay a shot on tier %d" % tier)
	view.kick = 0.0


func _reload(view: FieldView, actor: SaltActor) -> void:
	var gear := actor.weapon
	for kind in 3:
		gear.kind = kind as Weapons.Kind
		var valid := true
		var grab := Vector3.ZERO
		var duration: int = Weapons.RELOAD[kind]
		for tick in duration:
			gear.reload_left = duration - tick
			view.update_view(actor, 0.0, DT)
			var hand := view.support
			var offset := view.lens.transform.affine_inverse() * hand.position - view.magazine.position
			# From release of the catch to seating, the hand must remain
			# attached to the moving magazine, even below the screen.
			var t := float(tick) / duration
			if t >= 0.22 and t <= 0.64:
				if grab == Vector3.ZERO:
					grab = offset
				valid = valid and grab.distance_to(offset) < 0.001 and hand.get_blend_shape_value(0) > 0.999
			for part: FieldHand in [view.primary, hand]:
				var total := 0.0
				for i in 4:
					var weight := part.get_blend_shape_value(i)
					total += weight
					valid = valid and weight >= -0.00001
				var wrist := part.wrist
				if part.left:
					wrist.y -= 0.029 * (1.0 - total)
				valid = valid and total <= 1.00001 and part.sleeve.transform.is_finite()
				valid = valid and part.sleeve.position.distance_to(part.transform * wrist) < 0.001
		check(valid and grab != Vector3.ZERO, "Attached wrists, magazine and valid weights for " + Weapons.CODES[kind])
		gear.reload_left = 0
		view.update_view(actor, 0.0, 0.0)
		var grip := view.support.transform
		gear.reload_left = roundi(duration * 0.56)
		view.update_view(actor, 0.0, 0.0)
		var removed := view.magazine.position.length() > 0.1
		gear.reload_left = 0
		view.update_view(actor, 0.0, 0.0)
		check(removed and view.magazine.position == Vector3.ZERO and view.support.transform.is_equal_approx(grip),
			"Interruption restores the same magazine and grip for " + Weapons.CODES[kind])


# The support hand changes shape and rotates in the same frame. Check the
# deformed surfaces at the closest passes, including the two-handed grip.
func _clear_hands(view: FieldView, actor: SaltActor, tier: int) -> void:
	var frames := [[76, 87, 95], [31, 96], [0, 7, 82]]
	for kind in frames.size():
		actor.weapon.kind = kind as Weapons.Kind
		var valid := true
		for tick: int in frames[kind]:
			actor.weapon.reload_left = Weapons.RELOAD[kind] - tick
			view.update_view(actor, 0.0, DT)
			var primary := _posed_faces(view.primary)
			var support := _posed_faces(view.support)
			if not _separate(primary, support) or not _separate(support, primary):
				print("Gloves intersect at reload tick ", tick)
				valid = false
				break
		check(valid, "%s/%d separate hands during grip and reload" % [Weapons.CODES[kind], tier])
	actor.weapon.kind = Weapons.Kind.RIFLE
	actor.weapon.reload_left = 0


func _posed_faces(hand: FieldHand) -> PackedVector3Array:
	var base := hand.mesh.surface_get_arrays(0)
	var points := _posed_points(hand, base[Mesh.ARRAY_VERTEX], hand.mesh.surface_get_blend_shape_arrays(0))
	var faces := PackedVector3Array()
	for index: int in base[Mesh.ARRAY_INDEX]:
		faces.append(points[index] * 1000.0)
	return faces


func _posed_points(hand: FieldHand, base: PackedVector3Array, keys: Array) -> PackedVector3Array:
	var weights := Vector4.ZERO
	for j in 4:
		weights[j] = hand.get_blend_shape_value(j)
	var rest := 1.0 - weights.dot(Vector4.ONE)
	var points := PackedVector3Array()
	points.resize(base.size())
	for i in base.size():
		var local := base[i] * rest
		for j in 4:
			if weights[j] > 0.0:
				local += keys[j][Mesh.ARRAY_VERTEX][i] * weights[j]
		points[i] = hand.transform * local
	return points


# A shape key can be perfectly valid at rest but clip the lens as the wrist
# passes the charging handle. Project the actual deformed support vertices
# on a 16:9 view and keep a margin beyond the 23 mm camera near plane.
func _rack(view: FieldView, actor: SaltActor, tier: int) -> void:
	var hand := view.support
	var base: PackedVector3Array = hand.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var keys := hand.mesh.surface_get_blend_shape_arrays(0)
	var half_height := tan(deg_to_rad(Tuning.FOV * 0.5))
	var half_width := half_height * 16.0 / 9.0
	var nearest := INF
	var width := 0.0
	var duration: int = Weapons.RELOAD[Weapons.Kind.RIFLE]
	for tick in range(floori(duration * 0.64), ceili(duration * 0.93)):
		actor.weapon.reload_left = duration - tick
		view.update_view(actor, 0.0, DT)
		var screen := Vector2(INF, -INF)
		for p in _posed_points(hand, base, keys):
			var depth := -p.z
			if absf(p.y) > depth * half_height or absf(p.x) > depth * half_width:
				continue
			nearest = minf(nearest, depth * FieldView.SCALE)
			var x := p.x / (2.0 * depth * half_width)
			screen.x = minf(screen.x, x)
			screen.y = maxf(screen.y, x)
		width = maxf(width, screen.y - screen.x)
	actor.weapon.reload_left = 0
	print("RACK tier=", tier, " nearest_mm=", nearest * 1000.0, " width=", width)
	check(nearest > 0.033 and nearest < 0.09 and width > 0.1 and width < 0.45,
		"Support hand clears the near plane while racking %d" % tier)
