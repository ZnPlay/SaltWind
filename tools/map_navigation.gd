extends RefCounted

# Cut at occupancy or slope changes. Every polygon shares an entire edge with its
# neighbour, including at T-junctions. Do not connect across the inset border.
static func bake(data: MarketLayout) -> NavigationMesh:
	var width := data.size.x
	var cols := PackedInt32Array()
	var rows := PackedInt32Array()
	for x in range(1, width):
		for z in data.size.y:
			var p := z * width + x
			if data.safe[p] != data.safe[p - 1]:
				cols.append(x)
				break
	for z in range(1, data.size.y):
		for x in width:
			var p := z * width + x
			if data.safe[p] != data.safe[p - width]:
				rows.append(z)
				break
	for t in data.terraces:
		for x: int in [t.rect.position.x, t.deck().position.x, t.deck().end.x, t.rect.end.x]:
			if not cols.has(x):
				cols.append(x)
	cols.sort()
	var nav := NavigationMesh.new()
	nav.agent_height = Tuning.STAND
	nav.agent_radius = Tuning.RADIUS
	nav.agent_max_climb = 0.0
	var vertices := PackedVector3Array()
	for z in rows:
		for x in cols:
			var world_z := z + MarketLayout.NORTH
			vertices.append(Vector3(x, data.elevation(x, world_z), world_z))
	nav.vertices = vertices
	var breadth := cols.size()
	for j in rows.size() - 1:
		for i in breadth - 1:
			if not data.safe[rows[j] * width + cols[i]]:
				continue
			var index := j * breadth + i
			nav.add_polygon(PackedInt32Array([index, index + 1, index + breadth + 1, index + breadth]))
	return nav
