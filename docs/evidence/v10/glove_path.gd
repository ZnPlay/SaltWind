extends SceneTree

# Exercise actual blend weights and both hand transforms in fixed-input poses.
# Cache each distinct local mesh to check its triangle winding once. Projection
# uses the game FOV, a 23 mm near plane and both normal and ultrawide views.
const DT := 1.0 / Tuning.HZ
var camera_view := FieldView.new()
var actor := SaltActor.new()
var points := [{}, {}]
var frames := 0
var tested_faces := 0
var anomalies := 0
var test := ""
var tier := 0
var minimum := INF
var wide := INF
var index := ""
var last := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	actor.configure(0, Tuning.CT, "", false)
	root.add_child(actor)
	actor.spawn(Vector3.ZERO, 0.0)
	root.add_child(camera_view)
	camera_view.build(Tuning.CT)
	var gear := actor.weapon
	for q in 3:
		tier = q
		points = [{}, {}]
		camera_view.apply_quality(tier)
		for kind in 4:
			var code: String = Weapons.CODES[kind]
			gear.reset(42)
			gear.kind = kind as Weapons.Kind
			camera_view.update_view(actor, 0, DT)
			test = "draw"
			for t in range(Weapons.DRAW[kind], -1, -1):
				gear.draw_left = t
				_frame(t)
			test = "run"
			actor.velocity = Vector3.FORWARD * Tuning.SPEED
			for t in 60:
				actor.step_cycle = fposmod(t / 15.0, 2.0)
				_frame(t)
			actor.velocity = Vector3.ZERO
			test = "aim"
			if kind != Weapons.Kind.KNIFE:
				for t in 31:
					_frame(t, t / 30.0)
				test = "fire_aim"
				camera_view.kick = 1.0
				for t in range(Weapons.INTERVAL[kind], -1, -1):
					gear.delays[kind] = t
					_frame(t, minf(1.0, t / 10.0))
			test = "fire"
			camera_view.kick = 1.0
			for t in range(Weapons.INTERVAL[kind], -1, -1):
				gear.delays[kind] = t
				_frame(t)
			test = "reload"
			gear.magazines[kind] = 0
			for t in range(Weapons.RELOAD[kind], -1, -1):
				gear.reload_left = t
				_frame(t)
			camera_view.kick = 0
			test = "device"
			for t in range(1, 181):
				_frame(t, 0.0, t / 180.0)
			test = "stow"
			for t in 16:
				_frame(t)
			print("tier=", tier, " weapon=", code, " samples=", frames - last,
				" nearest_mm=", minimum * 1000.0, " at ", index, " wide_mm=", wide * 1000.0)
			last = frames
			minimum = INF
			wide = INF
		print("tier=", tier, " different blends L=", points[0].size(), " R=", points[1].size())
	print("SAMPLES ", frames, " TRIANGLES ", tested_faces, " ANOMALIES ", anomalies)
	camera_view.free()
	actor.free()
	quit(0 if not anomalies else 1)


func _frame(tick: int, aim := 0.0, progress := 0.0) -> void:
	camera_view.update_view(actor, aim, DT, progress)
	if not camera_view.primary.visible:
		return
	frames += 1
	var fov := lerpf(Tuning.FOV, Weapons.FOV[actor.weapon.kind], aim)
	var y := tan(deg_to_rad(fov * 0.5))
	var x := y * 16.0 / 9.0
	var wide_x := y * 3440.0 / 1440.0
	for hand in [camera_view.support, camera_view.primary]:
		var cache: Dictionary = points[0 if hand.left else 1]
		var w := Vector4.ZERO
		for i in 4:
			w[i] = hand.get_blend_shape_value(i)
		if not cache.has(w):
			cache[w] = _sample(hand, w)
		var vertices: PackedVector3Array = hand.transform * cache[w]
		for p in vertices:
			if absf(p.x) > -p.z * wide_x or absf(p.y) > -p.z * y:
				continue
			var distance := -p.z * FieldView.SCALE
			wide = minf(wide, distance)
			if absf(p.x) <= -p.z * x and distance < minimum:
				minimum = distance
				index = "%s/%d/%s" % [test, tick, hand.name]
			if distance <= 0.023:
				anomalies += 1


func _sample(hand: FieldHand, w: Vector4) -> PackedVector3Array:
	var base := hand.mesh.surface_get_arrays(0)
	var morphs := hand.mesh.surface_get_blend_shape_arrays(0)
	var p: PackedVector3Array = base[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = base[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = base[Mesh.ARRAY_INDEX]
	var rest := 1.0 - w.dot(Vector4.ONE)
	for i in p.size():
		p[i] *= rest
		n[i] *= rest
		for j in 4:
			if w[j] != 0.0:
				p[i] += w[j] * morphs[j][Mesh.ARRAY_VERTEX][i]
				n[i] += w[j] * morphs[j][Mesh.ARRAY_NORMAL][i]
	var bad := 0
	tested_faces += indices.size() / 3
	for i in range(0, indices.size(), 3):
		var a := indices[i]
		var b := indices[i+1]
		var c := indices[i+2]
		var cross := (p[c] - p[a]).cross(p[b] - p[a])
		if not cross.is_finite() or cross.dot(n[a] + n[b] + n[c]) <= 0.0:
			bad += 1
	if bad:
		print("ALERT ", hand.name, " ", w, " triangles=", bad)
		anomalies += bad
	return p
