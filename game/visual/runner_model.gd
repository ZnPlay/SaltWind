class_name RunnerModel
extends Node3D

# Original clockwork couriers. CT has a squared crest, T has a wrapped hood and sash.
const MIDNIGHT := Color("163044")
const BRASS := Color("ffc169")
const WHITE := Color("fff2cd")
var legs: Array[MeshInstance3D] = []
var torso: MeshInstance3D
var hand: MeshInstance3D
var halo: MeshInstance3D
var stride := 0.0
var swing := 0.0


func build(team: int) -> void:
	var blue := team == Tuning.CT
	var cloth := Color("197bdc") if blue else Color("dc4b23")
	var light := Color("58d9ff") if blue else Color("ff9b39")
	var dark := Color("143860") if blue else Color("632d38")
	var body := MeshBatch.new()
	body.column(Vector3(0, 0.84, 0), 0.25, 0.29, 0.22, cloth, 8)
	body.column(Vector3(0, 1.13, 0), 0.41, 0.22, 0.31, cloth, 8)
	body.column(Vector3(0, 0.95, 0), 0.105, 0.255, 0.245, MIDNIGHT, 8)
	body.box(Vector3(0, 0.95, -0.24), Vector3(0.128, 0.09, 0.04), BRASS)
	body.box(Vector3(0, 1.18, 0.241), Vector3(0.35, 0.33, 0.14), dark)
	body.box(Vector3(0, 1.19, 0.317), Vector3(0.21, 0.05, 0.01), light)
	for side: float in [-1.0, 1.0]:
		body.box(Vector3(side * 0.08, 1.211, -0.264), Vector3(0.19, 0.047, 0.03),
			WHITE, Basis(Vector3.BACK, side * (0.5 if blue else -0.5)))
		body.column(Vector3(side * 0.286, 1.245, -0.025), 0.235, 0.10, 0.127, dark, 8)
		body.column(Vector3(side * 0.286, 1.294, -0.025), 0.065, 0.125, 0.127, light, 8)
		body.box(Vector3(side * 0.267, 1.145, -0.18), Vector3(0.142, 0.14, 0.30),
			dark, Basis(Vector3.RIGHT, 0.24))
		body.box(Vector3(side * 0.248, 1.194, -0.346), Vector3(0.14, 0.142, 0.15), MIDNIGHT)
		var leg := MeshBatch.new()
		leg.column(Vector3(0, -0.215, 0), 0.43, 0.103, 0.116, dark, 8)
		leg.column(Vector3(0, -0.531, 0), 0.28, 0.08, 0.107, MIDNIGHT, 8)
		leg.box(Vector3(0, -0.423, -0.084), Vector3(0.143, 0.137, 0.072), cloth)
		leg.column(Vector3(0, -0.641, 0), 0.068, 0.085, 0.091, BRASS, 8)
		leg.box(Vector3(0, -0.749, -0.039), Vector3(0.176, 0.16, 0.282), MIDNIGHT)
		var part := leg.attach(self, "BootL" if side < 0 else "BootR")
		part.position = Vector3(side * 0.144, 0.84, 0)
		legs.append(part)
	body.column(Vector3(0, 1.56, 0), 0.30, 0.178, 0.199, MIDNIGHT, 10)
	body.box(Vector3(0, 1.558, -0.162), Vector3(0.291, 0.076, 0.052), light)
	body.box(Vector3(0, 1.563, -0.193), Vector3(0.206, 0.021, 0.012), WHITE)
	body.column(Vector3(0, 1.425, 0), 0.104, 0.239, 0.221, light, 10)
	if blue:
		body.box(Vector3(0, 1.671, 0), Vector3(0.396, 0.14, 0.37), cloth)
		body.box(Vector3(0, 1.635, -0.09), Vector3(0.427, 0.06, 0.32), dark)
		body.box(Vector3(0, 1.752, 0), Vector3(0.114, 0.037, 0.38), light)
	else:
		body.column(Vector3(0, 1.698, 0.025), 0.18, 0.253, 0.137, cloth, 10)
		body.column(Vector3(0, 1.645, 0), 0.075, 0.229, 0.225, light, 10)
		body.box(Vector3(-0.157, 1.253, 0.292), Vector3(0.128, 0.505, 0.065),
			light, Basis(Vector3.RIGHT, -0.41))
	torso = body.attach(self, "Cloak")
	var glove := MeshBatch.new()
	glove.column(Vector3(0, 0, 0), 0.23, 0.119, 0.134, BRASS, 8)
	glove.column(Vector3(0, 0, 0), 0.19, 0.14, 0.13, light, 8)
	hand = glove.attach(torso, "Spark")
	hand.position = Vector3(0.217, 1.21, -0.416)
	var ring := MeshBatch.new()
	ring.column(Vector3(0, 0.055, 0), 0.08, 0.465, 0.465, light, 18)
	halo = ring.attach(self, "Protection")
	halo.visible = false


func pose(distance: float, low: bool, yaw: float, cooldown: int, shield: bool) -> void:
	rotation.y = yaw
	scale.y = 0.655 if low else 1.0
	stride += distance * 3.6
	swing = move_toward(swing, 0.55 if distance > 0.006 else 0.0, 0.1)
	legs[0].rotation.x = sin(stride) * swing
	legs[1].rotation.x = -legs[0].rotation.x
	torso.position.y = absf(sin(stride)) * swing * 0.052
	hand.position.z = -0.416 + 0.08 * cooldown / Tuning.INTERVAL
	halo.visible = shield
