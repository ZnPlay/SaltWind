extends RefCounted

# Two optional, render-only sets for Whitewell. Work in the local axes of
# the existing upper windows. Never consume the layout generator's RNG.
const Batch = preload("res://tools/art_batch.gd")
const Surfaces = preload("res://game/maps/surfaces.gd")
const OAK := Color("604d39")
const CEDAR := Color("976942")
const IRON := Color("514d46")
const LIME := Color("d0bd9e")
const DYES := [Color("8c4734"), Color("3e696d"), Color("b68649"), Color("485567")]
var _bays: Dictionary[Vector2i, Batch] = {}
var _craft: Dictionary[Vector2i, Batch] = {}
var _sequence := 0


func window(p: Vector3, b: Basis, width: float, trim: Color) -> void:
	# Preserve the approach sightlines and the full jump envelope at both
	# elevated loading docks. The lowest new brace elsewhere is above 3 m.
	if width < 1.15 or p.y < 3.95:
		return
	if (p.z < 14 and absf(p.x - 68) < 11) or (p.z > 64 and absf(p.x - 63) < 12):
		return
	_sequence += 1
	# Partition the full north-south span into four rows. Negative Z
	# streets would otherwise create an extra row of tiny batches.
	var key := Vector2i(floori(p.x / 24.0), floori((p.z - MarketLayout.NORTH) / 30.0))
	var choice := (_sequence*7 + roundi(p.x) + roundi(p.z)*3) % 12
	if choice > 8:
		return
	if not _craft.has(key):
		_craft[key] = Batch.new()
	var craft := _craft[key]
	if choice < 4:
		if not _bays.has(key):
			_bays[key] = Batch.new()
		var dye: Color = DYES[(_sequence / 3) % DYES.size()]
		_gallery(_bays[key], craft, p, b, width, trim, dye, choice)
	elif choice < 7:
		_shutters(craft, p, b, width, trim)
	else:
		_sunshade(craft, p, b, width, trim)


func _gallery(main: Batch, craft: Batch, p: Vector3, b: Basis, span: float,
		trim: Color, dye: Color, style: int) -> void:
	var foot := p - b.y * 0.74
	var wood := OAK.lerp(trim, 0.24)
	var w := span + 0.74
	var rail := foot + b.z * 0.814
	main.box(foot + b.z * 0.405, Vector3(w + 0.14, 0.103, 0.92), LIME, b)
	main.box(foot + b.z * 0.835, Vector3(w + 0.08, 0.118, 0.082), wood, b)
	for s: float in [-1, 1]:
		var edge := rail + b.x * (s * w * 0.5)
		main.box(edge + b.y * 0.406, Vector3(0.092, 0.894, 0.092), wood, b)
		main.box(edge + b * Vector3(0, 0.79, -0.391), Vector3(0.071, 0.073, 0.82), wood, b)
		main.box(edge + b * Vector3(0, 0.37, -0.391), Vector3(0.054, 0.052, 0.82), wood, b)
		var mount := edge - b.x * (s * 0.11)
		main.box(mount + b * Vector3(0, -0.108, -0.44), Vector3(0.102, 0.11, 0.917), wood, b)
		main.box(mount + b * Vector3(0, -0.142, -0.52), Vector3(0.081, 0.083, 0.60),
			wood, b * Basis(Vector3.RIGHT, -0.19))
		for j in 4:
			craft.box(edge + b * Vector3(0, 0.412, -0.146 - j * 0.164),
				Vector3(0.029, 0.71, 0.029), IRON, b)
		craft.box(edge + b.y * 0.87, Vector3(0.131, 0.044, 0.131), CEDAR, b)
	main.box(rail + b.y * 0.79, Vector3(w, 0.088, 0.091), CEDAR, b)
	main.box(rail + b.y * 0.124, Vector3(w, 0.063, 0.061), wood, b)
	var slots := roundi(w / 0.175)
	for i in range(1, slots):
		var at := rail + b * Vector3(w * (float(i) / slots - 0.5), 0.463, 0)
		main.box(at, Vector3(0.035, 0.647, 0.035), wood, b)
		if i % 2:
			craft.box(at, Vector3(0.064, 0.065, 0.064), CEDAR, b * Basis(Vector3.BACK, PI*0.25))
	if style in [0, 2]:
		_rug(craft, rail + b * Vector3(w * 0.12, 0.832, 0.059), b, dye)
	if style != 2:
		_planter(craft, foot + b * Vector3(-w * 0.336, 0.054, 0.40), b)


func _rug(m: Batch, top: Vector3, b: Basis, dye: Color) -> void:
	# Folded over the rail, with a curved hem and pleats on both edges.
	var previous := Vector3.ZERO
	var hem := Vector3.ZERO
	for j in 9:
		var x := (j-4) * 0.107
		var a := top + b * Vector3(x, 0.007 * sin(j * 1.27), 0.014)
		var bottom := a + b * Vector3(0.03, -0.704 - cos(x * 5.0) * 0.061, 0.044 + sin(j * 1.99) * 0.035)
		if j > 0:
			var fabric := LIME if j in [1, 8] else dye.lightened(0.027 * (j % 2))
			m.quad(hem, bottom, a, previous, fabric.darkened(0.2), fabric)
			m.quad(previous, a, a - b.z * 0.18, previous - b.z * 0.18, fabric)
			for h: float in [0.071, 0.119, 0.61]:
				m.rail(hem.lerp(previous, h) + b.z * 0.003, bottom.lerp(a, h) + b.z * 0.003,
					b.z, 0.016, dye.darkened(0.41) if j in [1,8] else LIME)
			m.rail(bottom, bottom - b.y * 0.048, b.z, 0.029, LIME)
		previous = a
		hem = bottom


func _planter(m: Batch, at: Vector3, b: Basis) -> void:
	m.column(at + b.y * 0.122, 0.244, 0.107, 0.155, Color("a65d40"), 9)
	m.column(at + b.y * 0.236, 0.048, 0.167, 0.167, Color("c47b51"), 9)
	var soil := at + b.y * 0.262
	m.column(soil, 0.012, 0.142, 0.142, OAK.darkened(0.51), 9)
	for j in 13:
		var axis := b.x.rotated(Vector3.UP, j * 2.39996)
		var across := b.y.cross(axis) * 0.040
		var middle := soil + axis * 0.108 + b.y * (0.17 + j * 0.011)
		var tip := middle + axis * 0.14 + b.y * (0.046 * (j % 5) - 0.051)
		var grass := Color("52633d").lerp(Color("909556"), j / 16.0)
		m.quad(soil, middle - across, tip, middle + across, grass)
		m.quad(soil, middle + across, tip, middle - across, grass.darkened(0.25))


func _shutters(m: Batch, p: Vector3, b: Basis, width: float, dye: Color) -> void:
	for side: float in [-1, 1]:
		var hinge := p + b * Vector3(side * (width * 0.5 + 0.064), 0, 0.096)
		var shutter := b * Basis(Vector3.UP, -side * 0.46)
		var center := hinge + shutter.x * (side * 0.223)
		m.box(center, Vector3(0.445, 1.26, 0.046), dye.darkened(0.28), shutter)
		m.panel(center + shutter.z * 0.024, shutter.x * 0.204, shutter.y * 0.593,
			Batch.TIMBER, dye.lightened(0.31))
		for j in 8:
			var slat := center + shutter * Vector3(0, (j - 3.5) * 0.135, 0.042)
			m.box(slat, Vector3(0.37, 0.067, 0.024), dye, shutter * Basis(Vector3.RIGHT, -0.52))
		for k in [-1, 1]:
			m.box(center + shutter * Vector3(0, 0.546 * k, 0.048), Vector3(0.437, 0.078, 0.036), dye, shutter)
			m.box(hinge + b.y * 0.546 * k, Vector3(0.092, 0.089, 0.127), IRON, b)


func _sunshade(m: Batch, p: Vector3, b: Basis, width: float, trim: Color) -> void:
	var top := p + b.y * 0.693
	for s: float in [-1, 1]:
		var base := top + b.x * (s * width * 0.48)
		m.box(base + b.z * 0.35, Vector3(0.08, 0.08, 0.744), OAK, b)
		m.box(base + b * Vector3(0, -0.141, 0.20), Vector3(0.052, 0.062, 0.493),
			OAK, b * Basis(Vector3.RIGHT, -0.58))
	for i in 9:
		var slat := top + b * Vector3(0, 0.067, 0.042 + i * 0.074)
		m.box(slat, Vector3(width+0.47, 0.049, 0.061), trim.lerp(CEDAR, 0.45), b)


func save() -> Error:
	var material := Surfaces.shops()
	for layer in 2:
		var group := Node3D.new()
		var batches := _bays if layer == 0 else _craft
		group.name = "Balconies" if layer == 0 else "Carpentry"
		var faces := 0
		for key: Vector2i in batches:
			var batch := batches[key]
			var part := MeshInstance3D.new()
			part.name = "Block_%d_%d" % [key.x, key.y]
			part.mesh = batch.mesh(material, true)
			faces += batch.indices.size() / 3
			part.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			part.visibility_range_end = 53.0 if layer == 0 else 35.0
			part.visibility_range_end_margin = 3.0
			group.add_child(part)
			part.owner = group
		var packed := PackedScene.new()
		var status := packed.pack(group)
		if status == OK:
			status = ResourceSaver.save(packed, MarketMap.LAYERS[layer], ResourceSaver.FLAG_COMPRESS)
		print("GALLERY ", group.name, " triangles=", faces, " batches=", batches.size(), " ", error_string(status))
		group.free()
		if status != OK:
			return status
	return OK
