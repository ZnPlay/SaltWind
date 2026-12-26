extends RefCounted

# Bake one indexed, LOD-enabled skin per team. Clothing is continuous across
# articulated joints. Rigid accessories are weighted to the nearest bone.
const Kit = preload("res://tools/kit_geometry.gd")
const Uniform = preload("res://tools/field_uniform.gd")
const Occlusion = preload("res://tools/kit_ao.gd")
const Rig = preload("res://game/visual/operator_rig.gd")
const J := Rig.Joint
var joined := Kit.new()
var bones := PackedInt32Array()
var weights := PackedFloat32Array()


func bake(team: int, material: Material, quality: int, cuffs: Dictionary[bool, Vector3] = {}) -> ArrayMesh:
	var suit := Uniform.new(team, quality)
	_add(suit.torso(), J.SPINE)
	_add(suit.belt(), J.PELVIS)
	for left: bool in [false, true]:
		var sleeve := suit.arm(left, cuffs.get(left, Vector3.ZERO))
		assert(suit.arm_weights.size() == sleeve.vertices.size())
		_add(sleeve, J.ARMS, suit.arm_weights, J.SUPPORT if left else J.FIRING)
	_add(suit.head(), J.HEAD)
	for i in 2:
		_add(suit.leg(-1.0 if i == 0 else 1.0), J.THIGH_L + i)
		_add(suit.knee(), J.KNEE_L + i)
		_add(suit.boot(), J.FOOT_L + i)
	var arrays := joined.surface_arrays()
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	var importer := ImporterMesh.new()
	importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, material)
	var bind: Array[Transform3D] = []
	for i in Rig.REST.size():
		bind.append(Transform3D.IDENTITY)
	importer.generate_lods(35.0, 60.0, bind)
	print("OPERATOR team=", team, " tier=", quality, " triangles=", joined.indices.size() / 3,
		" joints=", Rig.REST.size(), " lods=", importer.get_surface_lod_count(0))
	return importer.get_mesh()


func _add(part: Kit, bone: int, arm_weights := PackedFloat32Array(), forearm := -1) -> void:
	Occlusion.new().shade(part)
	var start := joined.vertices.size()
	var bind := Rig.origin(bone)
	for i in part.vertices.size():
		var p := part.vertices[i]
		joined.vertices.append(p + bind)
		_skin(bone, p, part.seams.has(i), arm_weights[i] if bone == J.ARMS else 0.0, forearm)
	joined.normals.append_array(part.normals)
	joined.colors.append_array(part.colors)
	for i in part.indices:
		joined.indices.append(start + i)
	for i: int in part.seams:
		joined.seams[start + i] = part.seams[i]
	for i: int in part.labels:
		joined.labels[start + i] = part.labels[i]


func _skin(bone: int, p: Vector3, cloth: bool, sleeve: float, forearm: int) -> void:
	var second := bone
	var blend := 0.0
	match bone:
		J.SPINE:
			second = J.PELVIS
			blend = 1.0 - smoothstep(0.025, 0.20, p.y)
		J.HEAD:
			# Only the neck extends this far below the skull. Keep its base
			# tucked into the collar even when turning over a planted foot.
			second = J.SPINE
			blend = 1.0 - smoothstep(-0.205, -0.105, p.y)
		J.ARMS:
			second = forearm if sleeve > 0.0 else J.SPINE
			blend = absf(sleeve)
		J.THIGH_L, J.THIGH_R:
			var knee := p.y + Rig.SEGMENT
			var side := bone - J.THIGH_L
			if p.y > -0.180 and cloth:
				second = J.PELVIS
				var centre := absf(p.x + Rig.REST[bone].x) < 0.0001 and p.y > -0.14
				blend = 1.0 if centre else smoothstep(-0.18, -0.01, p.y)
			elif p.y <= -0.63:
				# Let the last folds sit in the boot while the ankle rolls.
				bone = J.SHIN_L + side
				second = J.FOOT_L + side
				blend = 1.0 - smoothstep(-0.753, -0.63, p.y)
			elif knee > 0:
				second = J.KNEE_L + side
				blend = 1.0 - smoothstep(0.0, 0.122, knee)
			else:
				bone = J.SHIN_L + side
				second = J.KNEE_L + side
				blend = 1.0 - smoothstep(0.0, 0.120, -knee)
	bones.append_array(PackedInt32Array([bone, second, 0, 0]))
	weights.append_array(PackedFloat32Array([1.0 - blend, blend, 0, 0]))
