class_name OperatorRig
extends RefCounted

# Shared bind pose for the mesh builder and the runtime skeleton. Global rest
# offsets are in metres; the boot soles meet the ground in the rest pose.
enum Joint {
	PELVIS, SPINE, HEAD, ARMS, SUPPORT, THIGH_L, THIGH_R, KNEE_L, KNEE_R, SHIN_L, SHIN_R, FOOT_L, FOOT_R, FIRING
}
const HIP := 0.877
const SEGMENT := 0.405
const HALF_WIDTH := 0.098
# Bind-space landmarks in the arms bone. The weapon, baked grip, support
# forearm and muzzle effects all use the same contact points.
const GRIP := Vector3(0.058, -0.010, -0.309)
const FOREND := Vector3(0.058, 0.045, -0.535)
const ELBOW := Vector3(-0.166, -0.210, -0.282)
const RIGHT_ELBOW := Vector3(0.247, -0.237, -0.127)
const BOLT_PIVOT := Vector3(0.058, 0.051, -0.311)
const BOLT_KNOB := BOLT_PIVOT + Vector3(0.066, -0.023, 0.0)
const EYE := Vector3(0.033, 0.014, -0.112)
const OPTIC := Vector3(0.058, 0.124, -0.376)
const REAR_SIGHT := Vector3(0.058, 0.102, -0.303)
# Bottom of a seated magazine, before the support hand pulls it free.
const FLOORPLATE := [
	Vector3(0.058, -0.137, -0.434), Vector3(0.058, -0.077, -0.430),
	GRIP + Vector3(0, -0.066, 0.0175)
]
# Support grip relative to each floorplate. Rotation is in the bind
# space of the forearm, and pull follows the angle of the magazine well.
const MAGAZINE_GRIP := [
	Vector3(0.001, 0.024, -0.004), Vector3(-0.007, 0.012, 0.0175), Vector3(-0.0145, 0.020, 0.0037)
]
const MAGAZINE_TURN := [
	Vector3(0.757, -0.57, -1.437), Vector3(0.455, -0.496, -0.937), Vector3(0.638, -0.959, -0.85)
]
const MAGAZINE_PULL := [
	Vector3(0, -0.169, -0.021), Vector3(0, -0.114, -0.014), Vector3(0, -0.118, 0.031)
]
const MUZZLE := [
	Vector3(0.058, 0.045, -0.826), Vector3(0.058, 0.045, -0.943),
	Vector3(0.058, 0.077, -0.499), Vector3(0.058, 0.249, -0.309)
]
const REST := [
	Vector3(0, 0.908, 0), Vector3.ZERO, Vector3(0.025, 0.745, -0.068), Vector3(0, 0.569, 0), ELBOW,
	Vector3(-HALF_WIDTH, 0, 0), Vector3(HALF_WIDTH, 0, 0),
	Vector3.DOWN * SEGMENT, Vector3.DOWN * SEGMENT,
	Vector3.DOWN * SEGMENT, Vector3.DOWN * SEGMENT,
	Vector3.DOWN * SEGMENT, Vector3.DOWN * SEGMENT, RIGHT_ELBOW
]
const PARENT := [-1, Joint.PELVIS, Joint.SPINE, Joint.SPINE, Joint.ARMS,
	Joint.PELVIS, Joint.PELVIS, Joint.THIGH_L, Joint.THIGH_R, Joint.THIGH_L, Joint.THIGH_R,
	Joint.SHIN_L, Joint.SHIN_R, Joint.ARMS]


static func origin(joint: int) -> Vector3:
	var at := Vector3.ZERO
	while joint >= 0:
		at += REST[joint]
		joint = PARENT[joint]
	return at


static func bind(skeleton: Skeleton3D) -> Skin:
	var names := Joint.keys()
	for i in REST.size():
		skeleton.add_bone(names[i])
		skeleton.set_bone_parent(i, PARENT[i])
		skeleton.set_bone_rest(i, Transform3D(Basis.IDENTITY, REST[i]))
	skeleton.reset_bone_poses()
	return skeleton.create_skin_from_rest_transforms()
