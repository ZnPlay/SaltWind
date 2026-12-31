extends SceneTree

const NavigationBake = preload("res://tools/map_navigation.gd")
const MarketArt = preload("res://tools/market_art.gd")
const InteriorArt = preload("res://tools/interior_art.gd")
const SiteArt = preload("res://tools/site_art.gd")
const Surfaces = preload("res://game/maps/surfaces.gd")
const SunBake = preload("res://tools/sun_bake.gd")
const GroundWear = preload("res://tools/ground_wear.gd")
const SCENE := "res://game/maps/whitewell.tscn"
const BAKED := "res://game/maps/baked/"
var data := MarketLayout.new()
var world := MarketMap.new()
var body := StaticBody3D.new()
var art := MarketArt.new(data)
var debug := MeshBatch.new()
var blockers := MeshBatch.new()
var mesh_error := OK
var faces := 0


func _initialize() -> void:
	if not data.read():
		printerr(data.error)
		body.free()
		world.free()
		quit(1)
		return
	world.name = "Whitewell"
	world.source_hash = FileAccess.get_sha256(MarketLayout.PATH)
	_child(world, body, "Environment")
	for rect in data.rectangles():
		var middle := Vector2(rect.position) + Vector2(rect.size) * 0.5
		_box(Vector3(middle.x, -0.15, middle.y), Vector3(rect.size.x, 0.3, rect.size.y))
		art.ground(rect)
	for solid in data.solids:
		var mid := Vector2(solid.position) + Vector2(solid.size) * 0.5
		_box(Vector3(mid.x, 1.25, mid.y), Vector3(solid.size.x, 2.5, solid.size.y))
		art.well(Vector3(mid.x, 0, mid.y), Vector2(solid.size))
	for t in data.terraces:
		_terrace(t)
		SiteArt.terrace(art.site_piece(), t)
	for c in data.cover:
		var extent := Vector3(c.rect.size.x, c.height, c.rect.size.y)
		_box(c.center() - Vector3.UP * c.height * 0.5, extent)
		SiteArt.cover(art.site_piece(), c)
	for id: String in data.source.arcades:
		SiteArt.arcade(art.site_piece(), data, id, _box)
	_walls(false)
	_walls(true)
	for house in data.buildings:
		if house.upstairs:
			_stairs(house)
		var shop := art.street_batch(house.at(house.width * 0.5, house.depth * 0.5))
		InteriorArt.new(data).build(house, art.shell, shop, art.detail, _box, art.balconies)
	art.group_sites()
	DirAccess.make_dir_recursive_absolute(BAKED)
	var decor := art.balconies.save()
	if decor != OK or "--balconies" in OS.get_cmdline_user_args():
		_finish(decor)
		return
	var occluder := OccluderInstance3D.new()
	var occlusion_mesh := ArrayOccluder3D.new()
	occlusion_mesh.set_arrays(blockers.vertices, blockers.indices)
	occluder.occluder = occlusion_mesh
	_child(world, occluder, "BuildingOcclusion")
	art.landmarks(data)
	var blockers_for_sun := [art.shell, art.basin, art.shades, art.props, art.skyline, art.leaf_shadow]
	blockers_for_sun.append_array(art.facades.values())
	var daylight := SunBake.new()
	var bake_status := daylight.build(blockers_for_sun)
	if bake_status == OK:
		bake_status = GroundWear.build(data, daylight)
	if bake_status != OK:
		_finish(bake_status)
		return
	var region := NavigationRegion3D.new()
	region.navigation_mesh = NavigationBake.bake(data)
	_child(world, region, "Navigation")
	var spawns := Node3D.new()
	_child(world, spawns, "Starts")
	for side in 2:
		for i in data.starts[side].size():
			var marker := Marker3D.new()
			marker.position = data.starts[side][i]
			marker.rotation.y = PI * 0.5 if side == Tuning.CT else -PI * 0.5
			_child(spawns, marker, "%s_%d" % [Tuning.TEAM_CODES[side], i])
	_zones()
	_debug_navigation(region.navigation_mesh)
	var detail := Node3D.new()
	_child(world, detail, "Detail")
	_store(world, "Masonry", art.shell, Surfaces.masonry(false), 0.17)
	var ornament := Surfaces.shops()
	_store(world, "Well", art.basin, ornament, 0.09)
	_store(world, "Awnings", art.shades, ornament, 0.28)
	_store(world, "Market", art.props, ornament)
	var facades := Node3D.new()
	_child(world, facades, "Facades")
	for cell: Vector2i in art.facades:
		_store(facades, "Facade_%d_%d" % [cell.x, cell.y], art.facades[cell], ornament)
	_store(world, "Skyline", art.skyline, ornament)
	var leaves := ShaderMaterial.new()
	leaves.shader = preload("res://game/maps/palm.gdshader")
	leaves.set_shader_parameter("pinnae", preload("res://assets/materials/palm.png"))
	_store(world, "Palms", art.fronds, leaves)
	_store(detail, "Ornaments", art.scattered, ornament)
	var fittings := Node3D.new()
	_child(world, fittings, "Fittings")
	for cell: Vector2i in art.fittings:
		_store(fittings, "Trim_%d_%d" % [cell.x, cell.y], art.fittings[cell], ornament)
	var markers := Node3D.new()
	_child(world, markers, "Inspection")
	markers.visible = false
	_store(markers, "NavigationAndSpawns", debug)
	if mesh_error != OK:
		_finish(mesh_error)
		return
	_lightmap()
	var packed := PackedScene.new()
	var status := packed.pack(world)
	if status == OK:
		status = ResourceSaver.save(packed, SCENE)
	print("Whitewell v6 | cells=", data.ground.count(1), " safe=", data.safe.count(1),
		" floor_rects=", data.rectangles().size(), " collision_shapes=", body.get_child_count(),
		" nav_polygons=", region.navigation_mesh.get_polygon_count(), " triangles(with debug)=", faces,
		" source=", world.source_hash)
	_finish(status)


func _finish(status: Error) -> void:
	world.free()
	if status != OK:
		printerr("Map build failed: ", error_string(status))
	quit(0 if status == OK else 1)


func _child(parent: Node, node: Node, label: String) -> void:
	node.name = label
	parent.add_child(node)
	node.owner = world


func _terrace(t: MarketLayout.Feature) -> void:
	# One convex hull from foot to foot avoids an internal seam or step at
	# either crest. The visible surfaces and nav vertices use the same profile.
	var points := PackedVector3Array()
	for z: int in [t.rect.position.y, t.rect.end.y]:
		for x: int in [t.rect.position.x, t.deck().position.x, t.deck().end.x, t.rect.end.x]:
			points.append(Vector3(x, data.elevation(x, z), z))
	var hull := ConvexPolygonShape3D.new()
	hull.margin = 0.001
	hull.points = points
	var collision := CollisionShape3D.new()
	collision.shape = hull
	_child(body, collision, "Terrace%03d" % body.get_child_count())


func _stairs(house: MarketBuilding) -> void:
	var points := PackedVector3Array()
	for z in [MarketBuilding.WALL, MarketBuilding.STAIR_EDGE]:
		points.append(house.at(MarketBuilding.STAIR_TOP, z))
		points.append(house.at(MarketBuilding.STAIR_TOP, z, MarketBuilding.RISE))
		points.append(house.at(MarketBuilding.STAIR_FOOT, z))
	var hull := ConvexPolygonShape3D.new()
	hull.margin = 0.001
	hull.points = points
	var collision := CollisionShape3D.new()
	collision.shape = hull
	_child(body, collision, "Stairs%03d" % body.get_child_count())


func _box(center: Vector3, extent: Vector3) -> void:
	# Walls, the well and full-height cover occlude. Inset two centimetres
	# on every side to avoid clipping actors at the edges of doorways.
	if extent.y >= 2.0:
		blockers.box(center, extent - Vector3.ONE * 0.04, Color.WHITE)
	var shape := BoxShape3D.new()
	shape.size = extent
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = center
	_child(body, collision, "Block%03d" % body.get_child_count())


func _store(parent: Node, label: String, batch: MeshBatch, material: Material = null, texel := 0.0) -> void:
	if batch.vertices.is_empty():
		return
	var mesh := batch.mesh(material, material is ShaderMaterial)
	if texel > 0.0:
		var unwrap := mesh.lightmap_unwrap(Transform3D.IDENTITY, texel)
		if unwrap != OK:
			printerr("UV2 ", label, " ", error_string(unwrap))
			mesh_error = unwrap
			return
		print("UV2 ", label, " ", mesh.get_lightmap_size_hint())
	faces += batch.indices.size() / 3
	var path := BAKED + label.to_snake_case() + ".res"
	var status := ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
	if status != OK:
		mesh_error = status
		return
	mesh.take_over_path(path)
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.gi_mode = (GeometryInstance3D.GI_MODE_STATIC if texel > 0.0
		else GeometryInstance3D.GI_MODE_DISABLED)
	_child(parent, instance, label)


func _edge(fixed: int, offset: int, vertical: bool) -> int:
	var a := Vector2i(fixed, offset) if vertical else Vector2i(offset, fixed)
	var b := a - (Vector2i.RIGHT if vertical else Vector2i.DOWN)
	var inside := data.walkable(a.x, a.y)
	if inside == data.walkable(b.x, b.y):
		return 0
	for house in data.buildings:
		if house.bounds.has_point(a) or house.bounds.has_point(b):
			return 0
	for solid in data.solids:
		if solid.has_point(a) or solid.has_point(b):
			return 0
	return 1 if inside else -1


func _walls(vertical: bool) -> void:
	var bounds := Rect2i(MarketLayout.ORIGIN, data.size)
	var lines := bounds.end.x if vertical else bounds.end.y
	var length := bounds.end.y if vertical else bounds.end.x
	for line in range(bounds.position.x if vertical else bounds.position.y, lines + 1):
		var i := bounds.position.y if vertical else bounds.position.x
		while i < length:
			var signum := _edge(line, i, vertical)
			if not signum:
				i += 1
				continue
			var first := i
			var normal := (Vector3.RIGHT if vertical else Vector3.BACK) * signum
			var step := Vector3.BACK if vertical else Vector3.RIGHT
			var start := (Vector3(line, 0, i) if vertical else Vector3(i, 0, line)) - normal * 0.5
			var lot := art.lot_at(start + step * 0.5)
			while i < length and _edge(line, i, vertical) == signum and art.lot_at(start + step * (i - first + 0.5)) == lot:
				i += 1
			var width := float(i - first)
			var mid := (first + i) * 0.5
			var center := Vector3(line, 0, mid) if vertical else Vector3(mid, 0, line)
			var depth := Vector3(0.5, 5, width) if vertical else Vector3(width, 5, 0.5)
			_box(center + Vector3.UP * 2.5 - normal * 0.25, depth)
			art.facade(center, normal, width, lot)
			debug.box(center + Vector3.UP * 0.09, Vector3(0.1, 0.18, width) if vertical
				else Vector3(width, 0.18, 0.1), Color("ff7f49"))


func _zones() -> void:
	var zones := Node3D.new()
	zones.visible = false
	_child(world, zones, "Zones")
	for id: String in data.source.zones:
		var center := data.center(id)
		var marker := Marker3D.new()
		marker.position = center
		_child(zones, marker, id)
		var line := MeshBatch.new()
		var radius: float = data.source.zone_radius
		var inner := radius - 0.25
		for i in 64:
			var a := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 64.0)
			var b := Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + 1) / 64.0)
			var lift := Vector3.UP * 0.025
			line.quad(lift + a * inner, lift + a * radius,
				lift + b * radius, lift + b * inner, Color("4feddc"))
		_store(marker, "Zone" + id, line)


func _debug_navigation(nav: NavigationMesh) -> void:
	var vertices := nav.vertices
	for i in nav.get_polygon_count():
		var poly := nav.get_polygon(i)
		var lift := Vector3.UP * 0.05
		var color := Color("44c5c9") if i % 2 else Color("41adaf")
		debug.quad(vertices[poly[0]] + lift, vertices[poly[3]] + lift,
			vertices[poly[2]] + lift, vertices[poly[1]] + lift, color)
	for point in data.candidates:
		var color := Color("ffc457")
		if data.starts[0].has(point):
			color = Color("2481e6")
		elif data.starts[1].has(point):
			color = Color("ec5940")
		debug.column(point + Vector3.UP * 0.46, 0.9, Tuning.RADIUS, Tuning.RADIUS, color, 8)


func _lightmap() -> void:
	# The editor uses the same sun vector as the runtime. Direct lighting stays
	# dynamic so actors and awnings share the same shadow boundaries.
	var lamp := DirectionalLight3D.new()
	lamp.editor_only = true
	lamp.rotation_degrees = WorldLight.SUN_DIRECTION
	lamp.light_color = WorldLight.SUN_COLOR
	lamp.light_energy = 0.95
	lamp.light_bake_mode = Light3D.BAKE_DYNAMIC
	lamp.shadow_enabled = true
	_child(world, lamp, "BakeSun")
	# LightmapGI skips editor-only lights. Generate the actual lamps only
	# in the bake copy so the player scene does not create any omni lights.
	if "--bake-lights" in OS.get_cmdline_user_args():
		var fixtures := Node3D.new()
		_child(world, fixtures, "BakeFixtures")
		for house in data.buildings:
			if not house.upstairs:
				var count := maxi(1, roundi(house.width / 5.5))
				for i in count:
					_fixture(fixtures, house.at(house.width * (i + 0.5) / count, house.depth * 0.5, 2.58))
				continue
			for level in [0.0, MarketBuilding.RISE]:
				for x in [3.6, 11.6]:
					_fixture(fixtures, house.at(x, 6.55, level + 2.58))
			_fixture(fixtures, house.at(5.0, 2.0, MarketBuilding.RISE + 2.45))
			_fixture(fixtures, house.at(10.9, 2.0, 2.65))
	var light := LightmapGI.new()
	light.directional = false
	light.quality = LightmapGI.BAKE_QUALITY_LOW
	light.bounces = 1
	light.use_denoiser = true
	light.environment_mode = LightmapGI.ENVIRONMENT_MODE_CUSTOM_COLOR
	light.environment_custom_color = Color("b9d7fa")
	light.environment_custom_energy = 0.37
	light.generate_probes_subdiv = LightmapGI.GENERATE_PROBES_SUBDIV_8
	light.max_texture_size = 2048
	_child(world, light, "Lightmap")


func _fixture(parent: Node3D, at: Vector3) -> void:
	var bulb := OmniLight3D.new()
	bulb.position = at
	bulb.light_bake_mode = Light3D.BAKE_STATIC
	bulb.shadow_enabled = true
	bulb.light_color = Color("ffeed6")
	bulb.light_energy = 1.8
	bulb.omni_range = 7.0
	bulb.omni_attenuation = 1.15
	_child(parent, bulb, "Lamp%02d" % parent.get_child_count())
