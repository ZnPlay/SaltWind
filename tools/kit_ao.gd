extends RefCounted

# Bake ambient occlusion into vertex colours in the editor. A depth buffer per
# direction counts exposed surface area. The game never runs a screen-space
# occlusion pass or allocates any textures for this.
const SIZE := 156
const VIEWS := 26
const STEP := 2.3999632297
var depth := PackedFloat32Array()
var projected := PackedVector3Array()


func shade(batch: MeshBatch) -> void:
	var count := batch.vertices.size()
	var bounds := AABB(batch.vertices[0], Vector3.ZERO)
	for p in batch.vertices:
		bounds = bounds.expand(p)
	var centre := bounds.get_center()
	var units := (SIZE - 4.0) / bounds.size.length()
	var grade := PackedFloat32Array()
	var total := PackedFloat32Array()
	grade.resize(count)
	total.resize(count)
	depth.resize(SIZE * SIZE)
	projected.resize(count)
	for v in VIEWS:
		var z := (v + 0.5) / VIEWS * 2.0 - 1.0
		var r := sqrt(1.0 - z * z)
		var look := Vector3(r * cos(STEP * v), z, r * sin(STEP * v))
		var basis := Basis.looking_at(-look)
		var projection := basis.transposed() * units
		var offset := Vector3(SIZE, SIZE, SIZE) * 0.5 - projection * centre
		for i in count:
			projected[i] = projection * batch.vertices[i] + offset
		depth.fill(0.0)
		_project(batch.indices)
		for i in count:
			var facing := batch.normals[i].dot(look)
			if facing < 0.08:
				continue
			var p := projected[i]
			var nearest := depth[roundi(p.y) * SIZE + roundi(p.x)]
			var delta := (nearest - p.z) * facing
			total[i] += facing
			grade[i] += facing * smoothstep(0.68, 2.48, delta)
	for i in count:
		var c := batch.colors[i]
		if c.a < 0.1:
			continue
		var exposure := grade[i] / maxf(total[i], 0.0001)
		batch.colors[i] = Color(c * (1.042 - exposure * 0.53), c.a)


func _project(indices: PackedInt32Array) -> void:
	for i in range(0, indices.size(), 3):
		var a := projected[indices[i]]
		var b := projected[indices[i + 1]]
		var c := projected[indices[i + 2]]
		if a.y > b.y:
			var swap := a
			a = b
			b = swap
		if b.y > c.y:
			var swap := b
			b = c
			c = swap
		if a.y > b.y:
			var swap := a
			a = b
			b = swap
		if c.y - a.y < 0.0001:
			continue
		var outside := (c - a) / (c.y - a.y)
		for y in range(ceili(a.y), ceili(c.y)):
			var p := a + outside * (y - a.y)
			var q := b.lerp(c, (y - b.y) / (c.y - b.y)) if y >= b.y else a.lerp(b, (y - a.y) / (b.y - a.y))
			if p.x > q.x:
				var swap := p
				p = q
				q = swap
			if q.x - p.x < 0.0001:
				continue
			var dz := (q.z - p.z) / (q.x - p.x)
			var begin := ceili(p.x)
			var z := p.z + (begin - p.x) * dz
			var index := y * SIZE + begin
			for x in range(begin, ceili(q.x)):
				depth[index] = maxf(depth[index], z)
				z += dz
				index += 1
