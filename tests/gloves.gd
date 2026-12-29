extends "res://tests/suite.gd"

const GloveBaker = preload("res://tools/field_glove.gd")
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
			check(glove.get_surface_count() == 1 and glove.get_blend_shape_count() == (5 if hand.left else 4)
				and glove.blend_shape_mode == Mesh.BLEND_SHAPE_MODE_NORMALIZED, label + " shared pattern")
			check(_matches_bake(hand, tier, glove), label + " baked poses and wrist ring")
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
				var uv: PackedVector2Array = base[Mesh.ARRAY_TEX_UV2]
				check(_thumb_span(base[Mesh.ARRAY_VERTEX], uv), label + " support thumb length")
				check(_thumb_span(poses[1][Mesh.ARRAY_VERTEX], uv), label + " bracing thumb length")
				check(_brace_fingers(poses[1][Mesh.ARRAY_VERTEX], tier), label + " pistol finger lengths")
				check(_web_clear(base[Mesh.ARRAY_VERTEX], indices, uv),
					label + " support thumb clears the palm")
				check(_web_clear(poses[1][Mesh.ARRAY_VERTEX], indices, uv),
					label + " bracing thumb clears the index")
				check(_web_clear(poses[3][Mesh.ARRAY_VERTEX], indices, uv),
					label + " device thumb clears the palm")
			var knife_pose := FieldHand.GUARD if hand.left else 1
			check(_web_clear(poses[knife_pose][Mesh.ARRAY_VERTEX], indices, base[Mesh.ARRAY_TEX_UV2]),
				label + " knife thumb clears the fingers")
		_grip_contacts(view, actor, tier)
		_sprint(view, actor, tier)
		_operation(view, actor, tier)
		_bolt_and_knife(view, actor, tier)
		_rack(view, actor, tier)
		_clear_hands(view, actor, tier)
		_reload(view, actor, tier)
	_selection(view, actor)
	_scope(view, actor)
	view.free()
	actor.free()
	return true


func _selection(view: FieldView, actor: SaltActor) -> void:
	actor.weapon.primary = Weapons.Kind.RIFLE
	actor.spawn(Vector3.ZERO, 0.0)
	for i in 18:
		view.update_view(actor, 0.0, DT, 0.0, false, true)
	var initial := view.lens.position
	actor.weapon.primary = Weapons.Kind.SNIPER
	actor.weapon.reset(42)
	view.update_view(actor, 0.0, 0.08, 0.0, false, true)
	check(view._kind == Weapons.Kind.RIFLE and view.lens.position.y < initial.y - 0.1,
		"Original weapon lowers before replacement")
	view.update_view(actor, 0.0, 0.09, 0.0, false, true)
	check(view._kind == Weapons.Kind.SNIPER and view.lens.position.y < -0.50,
		"Change meshes below the frame")
	for i in 15:
		view.update_view(actor, 0.0, DT, 0.0, false, true)
	check(view.lens.position.is_equal_approx(FieldView.HIP[1]) and not actor.weapon.busy(),
		"New weapon and hands reach the ready position without charging a draw delay")
	actor.weapon.primary = Weapons.Kind.RIFLE
	actor.weapon.reset(42)
	view.update_view(actor, 0.0, DT, 0.0, false, true)
	view.update_view(actor, 0.0, DT)
	check(view._kind == Weapons.Kind.RIFLE and view._selection == 0.0,
		"Last tick selection cannot obscure live fire")


func _scope(view: FieldView, actor: SaltActor) -> void:
	var rifle := actor.weapon
	rifle.primary = Weapons.Kind.RIFLE
	rifle.reset(42)
	view.update_view(actor, 1.0, 0.0)
	var housing := TriangleMesh.new()
	var sight := view.lens.transform.affine_inverse()
	check(housing.create_from_faces(view.lens.mesh.get_faces())
		and housing.intersect_segment(sight * Vector3.ZERO, sight * Vector3.FORWARD).is_empty(),
		"Raised rifle clears the center of the reflex sight")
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
		and is_equal_approx(view.action.position.z, 0.054) and view.primary.get_blend_shape_value(2) > 0.9,
		"Exit the scope at the current bolt and hand positions")


# Verify the shipped mesh against the editor generator. The first ten
# vertices form the end cap. The second ring sits in the opening of the cuff.
func _matches_bake(hand: FieldHand, tier: int, glove: ArrayMesh) -> bool:
	var expected := GloveBaker.new().bake(not hand.left, tier, glove.surface_get_material(0))
	var source := expected.surface_get_arrays(0)
	var loaded := glove.surface_get_arrays(0)
	if loaded[Mesh.ARRAY_INDEX] != source[Mesh.ARRAY_INDEX]:
		return false
	var poses := glove.surface_get_blend_shape_arrays(0)
	var patterns := expected.surface_get_blend_shape_arrays(0)
	if poses.size() != patterns.size():
		return false
	for i in range(-1, poses.size()):
		var weight := Vector4.ZERO
		var guard := 0.0
		var actual: PackedVector3Array = loaded[Mesh.ARRAY_VERTEX]
		var reference: PackedVector3Array = source[Mesh.ARRAY_VERTEX]
		if i >= 0:
			if glove.get_blend_shape_name(i) != expected.get_blend_shape_name(i):
				return false
			if i == FieldHand.GUARD:
				guard = 1.0
			else:
				weight[i] = 1.0
			actual = poses[i][Mesh.ARRAY_VERTEX]
			reference = patterns[i][Mesh.ARRAY_VERTEX]
		if actual.size() != reference.size() or actual.size() < 20:
			return false
		var center := Vector3.ZERO
		for j in actual.size():
			if not actual[j].is_finite() or actual[j].distance_to(reference[j]) > 0.00005:
				return false
			if j >= 10 and j < 20:
				center += actual[j]
		if (center * 0.1).distance_to(hand._cuff(weight, guard)) >= 0.0006:
			return false
	return true


# UV2 preserves the unfolded glove pattern. Sample the thumb root and
# tip across subdivisions so a stretched thumb cannot pass on contact alone.
func _thumb_span(points: PackedVector3Array, uv: PackedVector2Array) -> bool:
	var root := Vector3.ZERO
	var tip := Vector3.ZERO
	var roots := 0
	var tips := 0
	for i in points.size():
		var length := uv[i].y * 224.0 - 72.0
		if absf(length - 49.0) < 1.5:
			root += points[i]
			roots += 1
		elif length >= 110.0:
			tip += points[i]
			tips += 1
	if roots == 0 or tips == 0:
		return false
	var span := (root / roots).distance_to(tip / tips)
	return span >= 0.053 and span <= 0.075


# The original cage survives subdivision at the start of the vertex array.
# Trace each curled finger from the last palm ring to its tip in millimetres.
func _brace_fingers(points: PackedVector3Array, tier: int) -> bool:
	var rings := 10 if tier == 2 else 7
	var offset := 80
	for i in 4:
		var prior := (points[70+i] + points[71+i] + points[79-i] + points[78-i]) * 0.25
		var length := 0.0
		for j in rings:
			var center := Vector3.ZERO
			for k in 4:
				center += points[offset + k] * 0.25
			length += prior.distance_to(center) * 1000.0
			prior = center
			offset += 4
		if absf(length - [74.0, 84.0, 80.0, 65.0][i]) > 5.0:
			return false
	return true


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


# Use the actual deformed pads and the shipped prop triangles. A fixed
# transform alone can leave a hand suspended over a shorter magazine.
# Each bit of the mask selects a finger, from index to little, then thumb.
func _touches(hand: FieldHand, prop: MeshInstance3D, required: int) -> bool:
	var glove := hand.mesh.surface_get_arrays(0)
	var uv: PackedVector2Array = glove[Mesh.ARRAY_TEX_UV2]
	var pts := _posed_points(hand, glove[Mesh.ARRAY_VERTEX], hand.mesh.surface_get_blend_shape_arrays(0))
	var local := prop.global_transform.affine_inverse() * (hand.get_parent() as Node3D).global_transform
	var surface := TriangleMesh.new()
	var triangles := prop.mesh.get_faces()
	for i in triangles.size():
		triangles[i] *= 1000.0
	if not surface.create_from_faces(triangles):
		return false
	var found := 0
	for i in pts.size():
		var pattern := uv[i] * 224.0 - Vector2(96, 72)
		var bit := 16
		if pattern.y < 87.0:
			if pattern.x > -52.0 or absf(pattern.y) >= 45.0:
				continue
			bit = 1 << floori((45.0 - pattern.y) / 22.5)
		if (required & bit) == 0 or (found & bit) != 0:
			continue
		var p := (local * pts[i]) * 1000.0
		# Probe at most 2 mm to either side to allow for the low tier's
		# coarser subdivision and the thickness of the glove material.
		for delta: Vector3 in [Vector3.RIGHT * 2, Vector3.UP * 2, Vector3.BACK * 2]:
			if not surface.intersect_segment(p - delta, p + delta).is_empty():
				found |= bit
				break
		if found == required:
			return true
	print("CONTACT ", hand.name, " ", prop.name, " found=", found, " required=", required)
	return false


# Surface contact alone also succeeds if a finger goes straight through
# the slide. Exclude the inner box, leaving 4 mm for bevels and padding.
func _outside_slide(hand: FieldHand, slide: MeshInstance3D) -> bool:
	var mesh := hand.mesh
	var points := _posed_points(hand, mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX],
		mesh.surface_get_blend_shape_arrays(0))
	var local := slide.global_transform.affine_inverse() * (hand.get_parent() as Node3D).global_transform
	var core := AABB(Vector3(-0.0155, -0.041, -0.131), Vector3(0.031, 0.028, 0.194))
	for point in points:
		if core.has_point(local * point):
			return false
	return true


func _grip_contacts(view: FieldView, actor: SaltActor, tier: int) -> void:
	for kind in Weapons.Kind.size():
		actor.weapon.kind = kind as Weapons.Kind
		view.update_view(actor, 0.0, 0.0)
		var label := "%s/%d" % [Weapons.CODES[kind], tier]
		# The index leaves the trigger during handling. The three lower
		# fingers must stay against the grip even in the point pose.
		check(_touches(view.primary, view.lens, 14), label + " firing hand on grip")
		if kind == Weapons.Kind.RIFLE or kind == Weapons.Kind.SNIPER:
			check(_touches(view.support, view.lens, 31), label + " five pads on fore-end")
			check(_rail_fit(view), label + " relaxed thumb bears along the near side")
			check(_receiver_clear(view), label + " firing thumb stays below the receiver")
			check(view.glass.is_visible_in_tree() == (tier > 0 and kind == Weapons.Kind.RIFLE),
				label + " coating only on medium and high rifle sights")
		elif kind == Weapons.Kind.PISTOL:
			check(_touches(view.support, view.lens, 17), label + " support thumb on frame and index below guard")
			check(_brace_fit(view), label + " seated support palm and thumb below slide")
		if kind != Weapons.Kind.KNIFE:
			actor.weapon.reload_left = roundi(Weapons.RELOAD[kind] * 0.72)
			view.update_view(actor, 0.0, 0.0)
			check(_touches(view.support, view.magazine, 17), label + " index and thumb on moving magazine")
			check(_touches(view.primary, view.lens, 14), label + " grip retained while changing magazine")
			actor.weapon.reload_left = roundi(Weapons.RELOAD[kind] * 0.19)
			view.update_view(actor, 0.0, 0.0)
			match kind:
				Weapons.Kind.RIFLE:
					check(_touches(view.support, view.action, 3), label + " two fingers pull the charging tab")
				Weapons.Kind.SNIPER:
					check(_touches(view.primary, view.action, 19), label + " three pads around the bolt knob")
				Weapons.Kind.PISTOL:
					check(_touches(view.support, view.action, 19), label + " overhand pinch on slide")
					check(_outside_slide(view.support, view.action), label + " fingertips outside the slide core")
			actor.weapon.reload_left = 0
	actor.weapon.kind = Weapons.Kind.RIFLE
	view.update_view(actor, 0.0, 0.0, 0.16)
	check(_touches(view.support, view.terminal, 17), "Terminal pinch on tier %d" % tier)
	view.update_view(actor, 0.0, 0.0)


# A hooked thumb can touch at its tip while leaving daylight between the
# palms in ADS. Check the length of the pad along the near side of the grip.
func _brace_fit(view: FieldView) -> bool:
	var hand := view.support
	var base := hand.mesh.surface_get_arrays(0)
	var uv: PackedVector2Array = base[Mesh.ARRAY_TEX_UV2]
	var points := _posed_points(hand, base[Mesh.ARRAY_VERTEX], hand.mesh.surface_get_blend_shape_arrays(0))
	var local := view.lens.transform.affine_inverse()
	var front := INF
	var back := -INF
	for i in points.size():
		if uv[i].y * 224.0 - 72.0 < 49.0:
			continue
		var p := local * points[i] * 1000.0
		if p.z < 17.0 or p.z > 50.0:
			continue
		if p.x > -15.0:
			return false
		if p.x >= -22.5:
			front = minf(front, p.z)
			back = maxf(back, p.z)
	var gap := hand.sleeve.position.distance_to(view.primary.sleeve.position)
	return back - front >= 26.0 and gap <= 0.08 and _outside_slide(hand, view.action)


# A single tip touching the underside leaves a gap through the web. Require
# a longitudinal patch on the near side, with limited glove compression.
func _rail_fit(view: FieldView) -> bool:
	var glove := view.support.mesh.surface_get_arrays(0)
	var tex: PackedVector2Array = glove[Mesh.ARRAY_TEX_UV2]
	var vertices: PackedVector3Array = glove[Mesh.ARRAY_VERTEX]
	var local := view.lens.transform.affine_inverse() * view.support.transform
	# Keep the heel near the handguard with room for the palm to turn.
	var wrist := local * view.support.wrist
	if wrist.y < -0.112 or wrist.y > -0.095 or wrist.x < -0.066 or wrist.x > -0.050:
		return false
	var reach := wrist.z - local.origin.z
	if reach < 0.070 or reach > 0.090:
		return false
	var front := INF
	var back := -INF
	var inner := -INF
	var outer := INF
	for i in vertices.size():
		var p := (local * vertices[i]) * 1000.0 + Vector3.UP * 68.0
		if Vector2(p.x, p.y).length() < 29.5:
			return false
		var length := tex[i].y * 224.0 - 72.0
		if length >= 65.0 and length <= 74.0:
			inner = maxf(inner, p.x)
			outer = minf(outer, p.x)
		if length < 50.0:
			continue
		if p.x >= -34.0 and p.x < -27.0 and p.y >= 0.0 and p.y < 20.0:
			front = minf(front, p.z)
			back = maxf(back, p.z)
	# A pinched web can still pass the pad-contact check.
	return back - front >= 32.0 and inner - outer >= 26.0


func _receiver_clear(view: FieldView) -> bool:
	var hand := view.primary
	var local := view.lens.transform.affine_inverse() * hand.transform
	var core := AABB(Vector3(-0.022, -0.079, 0.020), Vector3(0.044, 0.034, 0.066))
	for p: Vector3 in hand.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if core.has_point(local * p):
			return false
	return true


func _sprint(view: FieldView, actor: SaltActor, tier: int) -> void:
	for kind in Weapons.Kind.size():
		var label := "%s/%d " % [Weapons.CODES[kind], tier]
		actor.weapon.reset(43)
		actor.weapon.kind = kind as Weapons.Kind
		view.update_view(actor, 0.0, 0.0)
		var rest := view.lens.transform
		var grip := rest.affine_inverse() * view.support.transform
		actor.velocity = Vector3.FORWARD * Tuning.SPRINT_SPEED
		actor.sprinting = true
		var valid := true
		var right := Transform3D.IDENTITY
		var separate := true
		for i in 30:
			actor.step_cycle = fposmod(i * Tuning.SPRINT_SPEED * DT / Stride.SPRINT, 2.0)
			view.update_view(actor, 0.0, DT)
			valid = valid and _attached(view.support) and _attached(view.primary)
			if kind != Weapons.Kind.KNIFE:
				valid = valid and (view.lens.transform * grip).is_equal_approx(view.support.transform)
			if kind == Weapons.Kind.PISTOL and i in [1, 2, 10]:
				separate = separate and _hands_apart(view)
			if i == 22:
				right = view.lens.transform
		check(valid, label + "both wrists follow the stride")
		check(right.origin.distance_to(view.lens.position) > 0.01 and
			right.basis.z.angle_to(rest.basis.z) > 0.12, label + "opposite strides and distinct carry")
		actor.sprinting = false
		actor.velocity = Vector3.ZERO
		for i in 11:
			view.update_view(actor, 0.0, DT)
			if kind == Weapons.Kind.PISTOL and i == 4:
				separate = separate and _hands_apart(view)
		if kind == Weapons.Kind.PISTOL:
			check(separate, label + " support fingers clear the moving trigger finger")
		check(rest.is_equal_approx(view.lens.transform), label + "smooth return to the original grip")
	actor.step_cycle = Stride.START
	actor.weapon.reset(42)


func _operation(view: FieldView, actor: SaltActor, tier: int) -> void:
	var hand := view.primary
	var base: PackedVector3Array = hand.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var keys := hand.mesh.surface_get_blend_shape_arrays(0)
	var index: PackedVector3Array = keys[3][Mesh.ARRAY_VERTEX]
	var pad := 0
	for i in index.size():
		if index[i].distance_squared_to(FieldHand.TIP) < index[pad].distance_squared_to(FieldHand.TIP):
			pad = i
	check(index[pad].distance_to(FieldHand.TIP) < 0.001, "Actual index pad on tier %d" % tier)
	var valid := true
	var steady := true
	for i in FieldView.BUTTONS.size():
		var lift := 0.08 + (i + 0.20) * 0.92 / FieldView.BUTTONS.size()
		view.update_view(actor, 0.0, DT, lift)
		valid = valid and view.primary.get_blend_shape_value(3) < 0.91
		var progress := 0.08 + (i + 0.67) * 0.92 / FieldView.BUTTONS.size()
		view.update_view(actor, 0.0, DT, progress)
		var tip := hand.transform * index[pad]
		var key := view.terminal.transform * view._key_center(FieldView.BUTTONS[i])
		valid = valid and view.terminal.visible and not view.lens.visible and tip.distance_to(key) < 0.001
		valid = valid and hand.get_blend_shape_value(3) > 0.99 and _attached(hand)
		# At the end of the press, the index lifts before moving to the
		# next key. Track the same vertex on the blended fingertip.
		var wrist := hand.sleeve.position
		var release := 0.08 + (i + 0.999) * 0.92 / FieldView.BUTTONS.size()
		view.update_view(actor, 0.0, DT, release)
		var lifted := _posed_points(hand, base, keys)[pad]
		var height := (lifted - key).dot(view.terminal.basis.z)
		steady = steady and wrist.distance_to(hand.sleeve.position) < 0.006
		steady = steady and height > 0.010 and height < 0.016
	check(valid, "Nine aligned key presses on tier %d" % tier)
	check(steady, "Index lifts independently of the wrist on tier %d" % tier)
	view.kick = 1.0
	view.update_view(actor, 0.0, DT)
	check(not view.terminal.visible and view.lens.visible and view.flash.visible,
		"Release does not delay a shot on tier %d" % tier)
	view.kick = 0.0


# A fold can occur between two valid meshes. Test interpolated faces
# against the stored normals mixed with the same pose weights.
func _blend_oriented(hand: FieldHand) -> bool:
	var base := hand.mesh.surface_get_arrays(0)
	var keys := hand.mesh.surface_get_blend_shape_arrays(0)
	for channel: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL]:
		base[channel] = _blend(hand, base[channel], keys, channel)
	return _oriented(base, base[Mesh.ARRAY_INDEX])


func _attached(hand: FieldHand) -> bool:
	var sleeve := hand.sleeve.transform
	if not sleeve.is_finite() or not sleeve.basis.is_conformal() or not is_equal_approx(sleeve.basis.determinant(), 1.0):
		return false
	if sleeve.origin.distance_to(hand.transform * hand.wrist) > 0.001:
		return false
	var expected := sleeve.origin + sleeve.basis.z * FieldHand.FOREARM
	return hand.elbow.distance_to(expected) < 0.0001


func _bolt_and_knife(view: FieldView, actor: SaltActor, tier: int) -> void:
	var gear := actor.weapon
	gear.kind = Weapons.Kind.SNIPER
	view.update_view(actor, 0.0, DT)
	var initial := view.primary.transform
	gear.delays[gear.kind] = Weapons.INTERVAL[gear.kind] - 26
	view.update_view(actor, 1.0, DT)
	check(not view.primary.visible and not view.support.sleeve.visible and view.primary.transform == initial,
		"Full scope skips hidden hand poses on tier %d" % tier)
	view.update_view(actor, 0.84, DT)
	check(view.primary.visible and view.support.sleeve.visible and view.primary.get_blend_shape_value(2) > 0.999,
		"Lowered scope resumes the current bolt pose on tier %d" % tier)
	var valid := true
	for tick: int in [8, 9, 10, 52, 53, 54]:
		gear.delays[gear.kind] = Weapons.INTERVAL[gear.kind] - tick
		view.update_view(actor, 0.0, DT)
		valid = valid and _blend_oriented(view.primary)
	check(valid, "Thumb opens around the bolt without folding on tier %d" % tier)
	valid = true
	for frame: int in [14, 26, 34, 47]:
		gear.delays[gear.kind] = Weapons.INTERVAL[gear.kind] - frame
		view.update_view(actor, 0.0, DT)
		var knob := view.lens.transform * (view.action.transform * Vector3(0.066, -0.085, 0.064))
		var grip := view.primary.transform * FieldHand.BOLT_CENTER
		valid = valid and grip.distance_to(knob) < 0.0001 and _attached(view.primary)
		valid = valid and view.primary.get_blend_shape_value(2) > 0.999
	check(valid, "Bolt stays inside the grip on tier %d" % tier)
	var ejected := 0
	valid = true
	for tick in Weapons.BOLT_END + 1:
		gear.delays[gear.kind] = Weapons.INTERVAL[gear.kind] - tick
		view.update_view(actor, 0.0, DT)
		var slide := view.action.position.z
		var lift := view.action.rotation.z
		if slide > 0.0:
			valid = valid and lift > 0.56 and slide <= 0.0541
		if view.casing.visible:
			ejected += 1
			var at := view.lens.transform * view.casing.position
			valid = valid and at.length() * FieldView.SCALE < Tuning.RADIUS - 0.015
	check(valid and ejected == 18 and view.action.transform == Transform3D.IDENTITY,
		"Bolt unlocks before extraction, ejects one case and locks on tier %d" % tier)
	gear.delays[gear.kind] = 0
	_knife(view, actor, tier)


# Fingertips fold back toward the palm in glove space. A tilted open
# hand can look closed in one camera angle while the fingers still point out.
func _curled_guard(hand: FieldHand) -> bool:
	var base := hand.mesh.surface_get_arrays(0)
	var keys := hand.mesh.surface_get_blend_shape_arrays(0)
	var uv: PackedVector2Array = base[Mesh.ARRAY_TEX_UV2]
	var points := _blend(hand, base[Mesh.ARRAY_VERTEX], keys, Mesh.ARRAY_VERTEX)
	var tips := 0
	for i in points.size():
		var pattern := uv[i] * 224.0 - Vector2(96, 72)
		if pattern.x < -68.0 and absf(pattern.y) < 45.0:
			if points[i].z < 0.004:
				return false
			tips |= 1 << floori((45.0 - pattern.y) / 22.5)
	return tips == 15 and _web_clear(points, base[Mesh.ARRAY_INDEX], uv)


func _knife(view: FieldView, actor: SaltActor, tier: int) -> void:
	var gear := actor.weapon
	gear.draw(Weapons.Slot.BLADE)
	var ready := true
	for frame in range(Weapons.DRAW[gear.kind], -1, -1):
		gear.draw_left = frame
		view.update_view(actor, 0.0, DT)
		ready = ready and _attached(view.primary) and _attached(view.support)
	check(ready and _touches(view.primary, view.lens, 15), "Four pads around the knife on tier %d" % tier)
	var off := view.support
	var grip := view.lens.transform.affine_inverse() * view.primary.transform
	# Allow the padded fingertips to press on the wrap but keep them out
	# of the 19 mm core and below the metal guard.
	var handle: PackedVector3Array = view.primary.mesh.surface_get_blend_shape_arrays(0)[1][Mesh.ARRAY_VERTEX]
	var outside := true
	for point in grip * handle:
		if point.y > -0.079 or (point.y > -0.185 and Vector2(point.x - 0.008, point.z - 0.029).length() < 0.019):
			outside = false
			break
	check(outside, "Fingers clear the shank and guard on tier %d" % tier)
	var blade := TriangleMesh.new()
	var valid := blade.create_from_faces(view.lens.mesh.get_faces())
	var rest := off.transform
	check(_curled_guard(off) and off.basis.y.y > 0.9 and off.basis.x.x > 0.7,
		"Free hand rests on edge with four curled fingers on tier %d" % tier)
	for frame in range(Weapons.INTERVAL[gear.kind] + 1):
		gear.delays[gear.kind] = Weapons.INTERVAL[gear.kind] - frame
		gear.slash_left = maxi(Weapons.SLASH_CONTACT - frame, 0)
		if frame == Weapons.SLASH_CONTACT:
			view.kick = 1.0
		view.update_view(actor, 0.0, DT)
		for hand: FieldHand in [view.primary, off]:
			valid = valid and _attached(hand) and hand.elbow.y < hand.sleeve.position.y
		valid = valid and (view.lens.transform * grip).is_equal_approx(view.primary.transform)
		if frame == Weapons.SLASH_CONTACT:
			var local := view.lens.transform.affine_inverse()
			check(not blade.intersect_segment(local * Vector3.ZERO, local * Vector3.FORWARD).is_empty(),
				"Knife crosses the sight line on contact on tier %d" % tier)
			check(_curled_guard(off), "Fingers close before contact on tier %d" % tier)
			check(off.position.y < rest.origin.y - 0.04 and _hands_apart(view) and not view.flash.visible,
				"Free hand withdraws on tier %d" % tier)
		if frame in [3, 6, 8, 12, 19]:
			valid = valid and _blend_oriented(off)
	check(valid and rest.is_equal_approx(off.transform),
		"Stable grip, extended wrists and lower elbows throughout the slash on tier %d" % tier)
	var cmd := ActorCommand.new()
	cmd.fire = true
	gear.advance(cmd, 0.0, false, true)
	view.update_view(actor, 0.0, DT)
	cmd.fire = false
	gear.draw(Weapons.Slot.SIDEARM)
	view.update_view(actor, 0.0, DT)
	gear.draw(Weapons.Slot.BLADE)
	for frame in Weapons.DRAW[gear.kind]:
		view.update_view(actor, 0.0, DT)
		gear.advance(cmd, 0.0, false, true)
	view.update_view(actor, 0.0, DT)
	check(gear.cooldown > 0 and rest.is_equal_approx(off.transform),
		"Redrawing the knife cancels the interrupted slash on tier %d" % tier)
	actor.sprinting = true
	for frame in 12:
		view.update_view(actor, 0.0, DT)
	check(view._run == 1.0 and view.kick == 0.0, "Sprint resumes after knife contact on tier %d" % tier)
	check(_curled_guard(off), "Fingers stay tucked while sprinting on tier %d" % tier)
	actor.sprinting = false
	view.update_view(actor, 0.0, DT, 0.0, true)
	check(view._retrieve > 0.0, "Retrieval resumes after knife contact on tier %d" % tier)
	view.update_view(actor, 0.0, DT, 0.55)
	check(off.get_blend_shape_value(FieldHand.GUARD) == 0.0 and off.get_blend_shape_value(3) == 1.0,
		"Terminal clears the knife guard on tier %d" % tier)
	view.update_view(actor, 0.0, 0.0)
	gear.reset(42)
	view.update_view(actor, 0.0, DT)
	check(off.get_blend_shape_value(FieldHand.GUARD) == 0.0 and _touches(off, view.lens, 31),
		"Rifle restores the fore-end grip on tier %d" % tier)


# Check every tick of the transfer, not just the extreme poses. Reserve
# solid interiors so the glove may touch a bevel but never cross a prop.
func _outside_action(view: FieldView, kind: int, base: PackedVector3Array, shapes: Array) -> bool:
	if kind == Weapons.Kind.PISTOL:
		return _outside_slide(view.support, view.action)
	var local := view.lens.transform.affine_inverse()
	var axis := Basis(Vector3.RIGHT, -0.115)
	var mag := view.magazine.position + Vector3(0, -0.098, -0.057)
	var length := 0.147 if kind == Weapons.Kind.RIFLE else 0.088
	var front := -0.310 if kind == Weapons.Kind.RIFLE else -0.346
	var core := AABB(Vector3(-0.0135, 0.004 - length, -0.0285), Vector3(0.027, length - 0.008, 0.057))
	for point in _posed_points(view.support, base, shapes):
		var p := local * point
		if core.has_point(axis * (p - mag)):
			return false
		if p.z < -0.120 and p.z > front and Vector2(p.x, p.y + 0.068).length() < 0.0295:
			return false
	return true


func _reload(view: FieldView, actor: SaltActor, tier: int) -> void:
	var gear := actor.weapon
	for kind in 3:
		gear.kind = kind as Weapons.Kind
		var valid := true
		var grab := Vector3.ZERO
		var duration: int = Weapons.RELOAD[kind]
		var base: PackedVector3Array = view.support.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var shapes := view.support.mesh.surface_get_blend_shape_arrays(0)
		var clipped := -1
		for tick in duration:
			gear.reload_left = duration - tick
			view.update_view(actor, 0.0, DT)
			var hand := view.support
			if clipped == -1 and not _outside_action(view, kind, base, shapes):
				clipped = tick
			var offset := view.lens.transform.affine_inverse() * hand.position - view.magazine.position
			# From release of the catch to seating, the hand must remain
			# attached to the moving magazine, even below the screen.
			var t := float(tick) / duration
			if tick == roundi(duration * 0.81):
				valid = valid and _blend_oriented(hand)
			if t >= 0.22 and t <= 0.64:
				if grab == Vector3.ZERO:
					grab = offset
				var grip := FieldHand.FLOORPLATE if kind == Weapons.Kind.PISTOL else FieldHand.MAGAZINE
				valid = valid and grab.distance_to(offset) < 0.001
				for channel in 4:
					valid = valid and is_equal_approx(hand.get_blend_shape_value(channel), grip[channel])
			for part: FieldHand in [view.primary, hand]:
				var total := 0.0
				for i in 4:
					var weight := part.get_blend_shape_value(i)
					total += weight
					valid = valid and weight >= -0.00001
				valid = valid and total <= 1.00001 and _attached(part)
		if clipped != -1:
			print("Support hand enters a solid at reload tick ", clipped)
		check(clipped == -1, "%s/%d support hand clears moving parts" % [Weapons.CODES[kind], tier])
		check(valid and grab != Vector3.ZERO,
			"%s/%d attached wrists and magazine, valid weights" % [Weapons.CODES[kind], tier])
		gear.reload_left = 0
		view.update_view(actor, 0.0, 0.0)
		var grip := view.support.transform
		gear.reload_left = roundi(duration * 0.56)
		view.update_view(actor, 0.0, 0.0)
		var removed := view.magazine.position.length() > 0.1
		gear.reload_left = 0
		view.update_view(actor, 0.0, 0.0)
		check(removed and view.magazine.position == Vector3.ZERO and view.support.transform.is_equal_approx(grip),
			"%s/%d interruption restores the magazine and grip" % [Weapons.CODES[kind], tier])
	gear.kind = Weapons.Kind.RIFLE
	gear.reload_left = 0


# The support hand changes shape and rotates in the same frame. Check the
# deformed surfaces at the closest passes, including the two-handed grip.
func _clear_hands(view: FieldView, actor: SaltActor, tier: int) -> void:
	# Check both transitions around the tab and the return to the P-12 grip.
	var frames := [[76, 84, 87, 95, 98], [31, 96], [0, 4, 7, 58, 71, 82, 84, 85]]
	for kind in frames.size():
		actor.weapon.kind = kind as Weapons.Kind
		var valid := true
		for tick: int in frames[kind]:
			actor.weapon.reload_left = Weapons.RELOAD[kind] - tick
			view.update_view(actor, 0.0, DT)
			if not _hands_apart(view):
				print("Gloves intersect at reload tick ", tick)
				valid = false
				break
		check(valid, "%s/%d separate hands during grip and reload" % [Weapons.CODES[kind], tier])
	actor.weapon.kind = Weapons.Kind.RIFLE
	actor.weapon.reload_left = 0


func _hands_apart(view: FieldView) -> bool:
	var primary := _posed_faces(view.primary)
	var support := _posed_faces(view.support)
	return _separate(primary, support) and _separate(support, primary)


func _posed_faces(hand: FieldHand) -> PackedVector3Array:
	var base := hand.mesh.surface_get_arrays(0)
	var points := _posed_points(hand, base[Mesh.ARRAY_VERTEX], hand.mesh.surface_get_blend_shape_arrays(0))
	var faces := PackedVector3Array()
	for index: int in base[Mesh.ARRAY_INDEX]:
		faces.append(points[index] * 1000.0)
	return faces


func _posed_points(hand: FieldHand, base: PackedVector3Array, keys: Array) -> PackedVector3Array:
	return hand.transform * _blend(hand, base, keys, Mesh.ARRAY_VERTEX)


func _blend(hand: FieldHand, base: PackedVector3Array, keys: Array, channel: int) -> PackedVector3Array:
	var points := base.duplicate()
	for j in keys.size():
		var weight := hand.get_blend_shape_value(j)
		if weight > 0.0:
			var pose: PackedVector3Array = keys[j][channel]
			for i in points.size():
				points[i] += (pose[i] - base[i]) * weight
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
