class_name OperatorRig
extends RefCounted

# Shared bind pose for the mesh builder and the runtime skeleton. Global rest
# offsets are in metres; the boot soles meet the ground in the rest pose.
enum Joint {
	PELVIS, SPINE, HEAD, ARMS, SUPPORT, THIGH_L, THIGH_R, KNEE_L, KNEE_R, SHIN_L, SHIN_R, FOOT_L, FOOT_R
}
const HIP := 0.877
const SEGMENT := 0.405
const HALF_WIDTH := 0.098
const ELBOW := Vector3(-0.205, -0.188, -0.178)
const REST := [
	Vector3(0, 0.908, 0), Vector3.ZERO, Vector3(0.025, 0.745, -0.068), Vector3(0, 0.569, 0), ELBOW,
	Vector3(-HALF_WIDTH, 0, 0), Vector3(HALF_WIDTH, 0, 0),
	Vector3.DOWN * SEGMENT, Vector3.DOWN * SEGMENT,
	Vector3.DOWN * SEGMENT, Vector3.DOWN * SEGMENT,
	Vector3.DOWN * SEGMENT, Vector3.DOWN * SEGMENT
]
const PARENT := [-1, Joint.PELVIS, Joint.SPINE, Joint.SPINE, Joint.ARMS,
	Joint.PELVIS, Joint.PELVIS, Joint.THIGH_L, Joint.THIGH_R, Joint.THIGH_L, Joint.THIGH_R,
	Joint.SHIN_L, Joint.SHIN_R]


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
