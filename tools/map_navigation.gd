extends RefCounted

# Cut at occupancy or slope changes on either storey. Reuse identical
# corners so stair landings share a complete edge with the correct floor.
static func bake(data: MarketLayout) -> NavigationMesh:
	var width := data.size.x
	var cols := PackedInt32Array()
	var rows := PackedInt32Array()
	for x in range(1, width):
		for z in data.size.y:
			var p := z * width + x
			if data.safe[p] != data.safe[p - 1] or data.upper[p] != data.upper[p - 1]:
				cols.append(x)
				break
	for z in range(1, data.size.y):
		for x in width:
			var p := z * width + x
			if data.safe[p] != data.safe[p - width] or data.upper[p] != data.upper[p - width]:
				rows.append(z)
				break
	for t in data.terraces:
		for x: int in [t.rect.position.x, t.deck().position.x, t.deck().end.x, t.rect.end.x]:
			if not cols.has(x):
				cols.append(x)
	for house in data.buildings:
		if not house.upstairs:
			continue
		for offset in [MarketBuilding.STAIR_TOP, MarketBuilding.STAIR_FOOT]:
			var landing := house.at(offset, 0)
			if house.along.x != 0 and not cols.has(int(landing.x)):
				cols.append(int(landing.x))
			if house.along.z != 0 and not rows.has(int(landing.z) - MarketLayout.NORTH):
				rows.append(int(landing.z) - MarketLayout.NORTH)
	cols.sort()
	rows.sort()
	var nav := NavigationMesh.new()
	nav.agent_height = Tuning.STAND
	nav.agent_radius = Tuning.RADIUS
	nav.agent_max_climb = 0.0
	var vertices := PackedVector3Array()
	var lookup: Dictionary[Vector3, int] = {}
	var polygons: Array[PackedInt32Array] = []
	for j in rows.size() - 1:
		for i in cols.size() - 1:
			var index := rows[j] * width + cols[i]
			for upper in [false, true]:
				if not (data.upper[index] if upper else data.safe[index]):
					continue
				var face := PackedInt32Array()
				for delta in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.ONE, Vector2i.DOWN]:
					var x := cols[i + delta.x]
					var z := rows[j + delta.y] + MarketLayout.NORTH
					var point := Vector3(x, data.elevation(x, z), z)
					if upper:
						point.y = MarketBuilding.RISE
						point.y = data.building_at(point).floor_height(point)
					if not lookup.has(point):
						lookup[point] = vertices.size()
						vertices.append(point)
					face.append(lookup[point])
				polygons.append(face)
	nav.vertices = vertices
	for face in polygons:
		nav.add_polygon(face)
	return nav
