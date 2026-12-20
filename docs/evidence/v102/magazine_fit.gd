extends SceneTree

# Run outside the pack so the same probe works on both released versions.
# This is a minimum distance from sampled glove vertices to the surface.
# It does not estimate pressure, contact area or penetration depth.
const PHASES := [0.22, 0.63]


func _initialize() -> void:
	_measure.call_deferred()


func _measure() -> void:
	var actor := SaltActor.new()
	actor.configure(0, Tuning.CT, "", false)
	root.add_child(actor)
	actor.spawn(Vector3.ZERO, 0.0)
	var view := FieldView.new()
	root.add_child(view)
	view.build(Tuning.CT)
	var version: String = ProjectSettings.get_setting("application/config/version")
	var valid := true
	for tier in 3:
		view.apply_quality(tier)
		for kind: int in [Weapons.Kind.RIFLE, Weapons.Kind.SNIPER, Weapons.Kind.PISTOL]:
			var gear := actor.weapon
			gear.reset(42)
			gear.kind = kind as Weapons.Kind
			gear.draw_left = 0
			var duration: int = Weapons.RELOAD[kind]
			for phase: float in PHASES:
				var tick := roundi(phase * duration)
				gear.reload_left = duration - tick
				view.update_view(actor, 0.0, 0.0)
				var gap := _distance_mm(view.support, view.magazine)
				valid = valid and gap.is_finite() and view.magazine.is_visible_in_tree()
				print("FIT %s,%d,%s,%d,%d,%.3f,%.3f" %
					[version, tier, Weapons.CODES[kind], tick, duration, gap.x, gap.y])
	view.free()
	actor.free()
	quit(0 if valid else 1)


func _distance_mm(hand: FieldHand, magazine: MeshInstance3D) -> Vector2:
	var base := hand.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = base[Mesh.ARRAY_VERTEX]
	var pattern: PackedVector2Array = base[Mesh.ARRAY_TEX_UV2]
	var morphs := hand.mesh.surface_get_blend_shape_arrays(0)
	var local := magazine.global_transform.affine_inverse() * hand.global_transform
	var faces := magazine.mesh.get_faces()
	for i in faces.size():
		faces[i] *= 1000.0
	var weights := Vector4.ZERO
	for k in 4:
		weights[k] = hand.get_blend_shape_value(k)
	var nearest := Vector2.INF
	for i in points.size():
		# Use the same glove pattern coordinates in both releases.
		var cut := pattern[i] * 224.0 - Vector2(96, 72)
		var tip := 1 if cut.y > 87.0 else 0
		if tip == 0 and (cut.x >= -52.0 or absf(cut.y - 33.75) >= 10.6):
			continue
		var p := points[i] * (1.0 - weights.dot(Vector4.ONE))
		for k in 4:
			p += morphs[k][Mesh.ARRAY_VERTEX][i] * weights[k]
		p = local * p * 1000.0
		for j in range(0, faces.size(), 3):
			nearest[tip] = minf(nearest[tip], _gap(p, faces[j], faces[j + 1], faces[j + 2]))
	return nearest


func _gap(p: Vector3, a: Vector3, b: Vector3, c: Vector3) -> float:
	# Within a triangle use the perpendicular projection. Outside it or
	# on a degenerate face the closest point must lie on an edge.
	var normal := (b - a).cross(c - a)
	if not normal.is_zero_approx():
		normal = normal.normalized()
		var z := (p - a).dot(normal)
		var uvw := Geometry3D.get_triangle_barycentric_coords(p - z * normal, a, b, c)
		if uvw.x >= 0 and uvw.y >= 0 and uvw.z >= 0:
			return absf(z)
	return minf(p.distance_to(Geometry3D.get_closest_point_to_segment(p, a, b)),
		minf(p.distance_to(Geometry3D.get_closest_point_to_segment(p, b, c)),
			p.distance_to(Geometry3D.get_closest_point_to_segment(p, c, a))))
