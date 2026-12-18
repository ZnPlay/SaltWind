extends RefCounted

# Local y is up, -z is forward. Torso origin at pelvis, lower limbs originate at
# their rotating joint. Shoulder group follows the view independently of the hips.
const Kit = preload("res://tools/kit_geometry.gd")
const Glove = preload("res://tools/field_glove.gd")
const Gear = preload("res://tools/field_equipment.gd")
const BLACK := Color(0.12, 0.133, 0.137, Kit.LEATHER)
const DARK := Color(0.081, 0.095, 0.096, Kit.LEATHER)
const RUBBER := Color(0.168, 0.172, 0.162, Kit.LEATHER)
const MASK := Color("2b2a28")
const DUST := Color("958873")
const BRASS := Color(0.64, 0.51, 0.31, Kit.ENAMEL)
const CLIP := Color(0.254, 0.242, 0.215, Kit.ENAMEL)
const LACES := Color("857a68")
const GLASS := Color(0.034, 0.06, 0.069, Kit.GLASS)
const STITCH := Color("7a776b")
const WOVEN := Rect2(4, 564, 504, 455)
var coast: bool
var tier: int
var shirt: Color
var sleeve: Color
var trousers: Color
var webbing: Color
var canvas: Color
var armor: Color
var tape: Color
var trim: Color
var patch: Rect2


func _init(team: int, quality: int) -> void:
	tier = quality
	coast = team == Tuning.CT
	shirt = Color(Color("383f4d") if coast else Color("968563"), Kit.CANVAS)
	sleeve = Color(Color("465664") if coast else Color("b5a17e"), Kit.CANVAS)
	trousers = Color(Color("3c4a54") if coast else Color("645b4a"), Kit.CANVAS)
	webbing = Color("414b49") if coast else Color("584732")
	canvas = Color("565e58") if coast else Color("827054")
	armor = Color("323e44") if coast else Color("63563f")
	tape = Color("35729c") if coast else Color("b04b34")
	trim = Color("b7c5c7") if coast else Color("dbb073")
	patch = Rect2(6 if coast else 523, 370, 492, 178)


func _sides(n: int) -> int:
	return [maxi(8, roundi(n * 0.62)), n, roundi(n * 1.38)][tier]


func torso() -> Kit:
	var m := Kit.new()
	m.loft(
		Vector3.ZERO,
		[
			Vector4(0.077, 0.172, 0.121, 0),
			Vector4(0.13, 0.173, 0.129, 0),
			Vector4(0.216, 0.161, 0.118, 0),
			Vector4(0.322, 0.201, 0.143, 0),
			Vector4(0.462, 0.219, 0.150, -0.006),
			Vector4(0.535, 0.231, 0.129, -0.008),
			Vector4(0.578, 0.186, 0.091, -0.009),
			Vector4(0.621, 0.102, 0.091, -0.036)
		],
		shirt,
		_sides(16),
		Basis.IDENTITY,
		0.006,
		0.83
	)
	m.loft(
		Vector3.ZERO,
		[
			Vector4(0.175, 0.188, 0.142, 0),
			Vector4(0.192, 0.192, 0.151, 0),
			Vector4(0.313, 0.197, 0.166, 0.003),
			Vector4(0.44, 0.203, 0.163, 0),
			Vector4(0.512, 0.178, 0.159, 0),
			Vector4(0.535, 0.125, 0.116, 0)
		],
		armor,
		_sides(12),
		Basis.IDENTITY,
		0.0016,
		0.69
	)
	# Front panel, pack and textile mantle.
	m.casework(Vector3(0, 0.377, -0.141), Vector3(0.295, 0.310, 0.086), 0.036, webbing)
	m.casework(Vector3(0, 0.376, 0.157), Vector3(0.307, 0.349, 0.112), 0.034, webbing)
	m.casework(Vector3(0, 0.331, 0.206), Vector3(0.257, 0.223, 0.083), 0.029, canvas)
	m.casework(Vector3(0, 0.229, 0.187), Vector3(0.302, 0.088, 0.081), 0.016, armor)
	m.label(Vector3(0, 0.481, 0.216), Vector3.RIGHT * 0.097, Vector3.UP * 0.035, patch)
	m.label(Vector3(0, 0.473, -0.185), Vector3.LEFT * 0.089, Vector3.UP * 0.032, patch)
	for i in 3:
		m.box(Vector3(0, 0.28 + 0.052 * i, 0.247), Vector3(0.211, 0.026, 0.014), webbing)
		var c := Vector3((i - 1) * 0.094, 0.305, -0.185)
		m.casework(c, Vector3(0.089, 0.172, 0.060), 0.011, canvas)
		m.box(c + Vector3(0, 0.046, -0.031), Vector3(0.086, 0.050, 0.011), webbing)
		m.box(c + Vector3(0, 0.006, -0.036), Vector3(0.023, 0.079, 0.009), armor)
		m.box(c + Vector3(0, 0.010, -0.044), Vector3(0.032, 0.017, 0.009), CLIP)
	for s: float in [-1, 1]:
		var cross := Basis(Vector3.BACK, s * 0.19)
		var shoulder := Vector3(s * 0.146, 0.537, -0.006)
		m.casework(shoulder, Vector3(0.065, 0.087, 0.277), 0.025, webbing, cross)
		m.box(shoulder + Vector3(s * 0.001, -0.066, -0.147), Vector3(0.051, 0.171, 0.028), canvas, cross)
		m.casework(shoulder + Vector3(0, -0.083, -0.165), Vector3(0.061, 0.034, 0.020), 0.005, BLACK, cross)
		m.box(Vector3(s * 0.082, 0.327, 0.25), Vector3(0.026, 0.215, 0.019), armor)
		m.box(Vector3(s * 0.082, 0.332, 0.266), Vector3(0.036, 0.044, 0.015), CLIP)
	if tier == 2:
		_webbing(m)
	# Collar and visible neck cover.
	m.link(Vector3(0, 0.537, -0.035), Vector3(0, 0.695, -0.064), 0.096, 0.075, MASK, 12, 0.003)
	if coast:
		m.loft(
			Vector3(0, 0.578, -0.024),
			[
				Vector4(-0.011, 0.138, 0.130, 0),
				Vector4(0.004, 0.149, 0.132, 0),
				Vector4(0.060, 0.115, 0.104, 0)
			],
			shirt,
			_sides(12),
			Basis.IDENTITY,
			0.006
		)
		m.casework(Vector3(0.13, 0.491, 0.171), Vector3(0.056, 0.126, 0.071), 0.009, BLACK)
		m.column(Vector3(0.138, 0.604, 0.179), 0.16, 0.007, 0.003, DARK, 6)
	else:
		for i in 3:
			var tilt := Basis(Vector3.BACK, -0.22 if i % 2 else 0.13)
			var a := Vector3(0, 0.555 + i * 0.028, -0.036)
			var r := 0.168 - 0.014 * i
			m.loft(
				a,
				[
					Vector4(-0.051, r * 0.85, r * 0.90, 0),
					Vector4(-0.027, r, r * 0.99, 0),
					Vector4(0.007, r * 1.03, r, 0),
					Vector4(0.043, r * 0.78, r * 0.83, 0)
				],
				Color("875344") if i == 1 else Color("654036"),
				_sides(14),
				tilt,
				0.004
			)
	return m


# A single surface for buckles, pack lash points and radio cable. Only
# bake these small fittings into the close-detail uniform.
func _webbing(m: Kit) -> void:
	for i in 3:
		var center := Vector3((i - 1) * 0.094, 0.305, -0.185)
		for s: float in [-1, 1]:
			m.box(center + Vector3(0.033 * s, 0.046, -0.037), Vector3(0.003, 0.042, 0.003), canvas)
			m.box(center + Vector3(0.015 * s, 0.010, -0.049), Vector3(0.0035, 0.025, 0.005), RUBBER)
		for j in 5:
			m.box(Vector3((j-2) * 0.046, 0.28 + 0.052*i, 0.255),
				Vector3(0.010, 0.028, 0.008), armor)
	for s: float in [-1, 1]:
		m.box(Vector3(s * 0.117, 0.335, 0.244), Vector3(0.009, 0.162, 0.013), armor)
		m.casework(Vector3(s * 0.088, 0.407, -0.192), Vector3(0.053, 0.027, 0.018), 0.004, BLACK)
		m.box(Vector3(s * 0.088, 0.407, -0.202), Vector3(0.038, 0.010, 0.005), webbing)
		m.casework(Vector3(s * 0.082, 0.330, 0.268), Vector3(0.043, 0.034, 0.019), 0.005, RUBBER)
		m.box(Vector3(s * 0.082, 0.330, 0.279), Vector3(0.028, 0.010, 0.004), CLIP)
	if coast:
		var wire := PackedVector3Array([Vector3(0.139, 0.53, 0.179), Vector3(0.157, 0.593, 0.12),
			Vector3(0.158, 0.597, 0.041), Vector3(0.155, 0.583, -0.096),
			Vector3(0.135, 0.538, -0.162), Vector3(0.122, 0.456, -0.177)])
		for j in wire.size()-1:
			m.link(wire[j], wire[j+1], 0.005, 0.005, RUBBER, 6)
		m.casework(wire[-1], Vector3(0.036, 0.061, 0.028), 0.007, BLACK)
		for i in 4:
			m.box(wire[-1]+Vector3(0,(i-1.5)*0.007,-0.014), Vector3(0.022, 0.003, 0.004), CLIP)


# The equipment belt and pouches turn together with the pelvis. They
# should not shear when tracking a target while moving sideways.
func belt() -> Kit:
	var m := Kit.new()
	m.loft(
		Vector3.ZERO,
		[
			Vector4(0.046, 0.193, 0.159, 0.012),
			Vector4(0.069, 0.198, 0.159, 0.012),
			Vector4(0.123, 0.189, 0.148, 0.010)
		],
		RUBBER,
		_sides(12),
		Basis.IDENTITY,
		0,
		0.76
	)
	m.casework(Vector3(0, 0.083, -0.147), Vector3(0.086, 0.050, 0.026), 0.007, CLIP)
	m.box(Vector3(0, 0.083, -0.161), Vector3(0.053, 0.023, 0.008), BLACK)
	for s: float in [-1, 1]:
		var mid := Vector3(s * 0.182, 0.083, -0.028)
		m.casework(mid, Vector3(0.086, 0.115, 0.118), 0.013, webbing)
		m.box(mid + Vector3(s * 0.044, 0.033, 0), Vector3(0.008, 0.039, 0.113), canvas)
		m.box(mid + Vector3(s * 0.045, 0.001, 0), Vector3(0.011, 0.055, 0.024), BLACK)
		m.casework(Vector3(s * 0.173, 0.107, 0.100), Vector3(0.076, 0.114, 0.097), 0.014, armor)
	return m


func head() -> Kit:
	var m := Kit.new()
	m.loft(
		Vector3.ZERO,
		[
			Vector4(-0.119, 0.049, 0.066, -0.035),
			Vector4(-0.105, 0.070, 0.080, -0.026),
			Vector4(-0.055, 0.088, 0.099, -0.010),
			Vector4(-0.025, 0.091, 0.109, -0.006),
			Vector4(0.005, 0.093, 0.107, 0),
			Vector4(0.064, 0.098, 0.106, 0.002),
			Vector4(0.108, 0.081, 0.091, 0.006),
			Vector4(0.130, 0.036, 0.067, 0.013)
		],
		MASK,
		_sides(16),
		Basis.IDENTITY,
		0.001
	)
	if coast:
		_helmet(m)
	else:
		_scarf(m)
	# Covered lower face, cheek folds and eye protection.
	var fabric := Color(MASK if coast else Color("775845"), Kit.CANVAS)
	var frame := BLACK
	m.loft(
		Vector3.ZERO,
		[
			Vector4(-0.123, 0.054, 0.082, -0.032),
			Vector4(-0.101, 0.076, 0.099, -0.024),
			Vector4(-0.06, 0.089, 0.109, -0.021),
			Vector4(-0.034, 0.092, 0.114, -0.022),
			Vector4(-0.016, 0.097, 0.109, -0.017)
		],
		fabric,
		_sides(16),
		Basis.IDENTITY,
		0.003
	)
	m.oval(Vector3(0, -0.017, -0.117), Vector3(0.022, 0.023, 0.021), fabric, Basis.IDENTITY, 10, 4)
	# Layered folds cross the lower face and tuck beneath the goggles.
	for i in 3:
		var r := 0.092 - i * 0.005
		var offset := Vector3(0, -0.034 - i * 0.023, -0.021)
		var dye := fabric.lightened(0.026) if i != 1 else fabric
		m.loft(
			offset,
			[
				Vector4(-0.024, r - 0.004, r + 0.013, -0.001),
				Vector4(-0.013, r + 0.004, r + 0.019, -0.003),
				Vector4(-0.006, r + 0.004, r + 0.022, -0.004),
				Vector4(0.003, r - 0.003, r + 0.017, 0)
			],
			dye,
			_sides(12),
			Basis(Vector3.BACK, -0.18 + i * 0.13),
			0.002
		)
	# Only the eyes above the scarf are visible. The CT visor is opaque.
	if not coast:
		_face(m)
	if coast:
		# A single shallow, wraparound visor with a shaped nose cut-out.
		for s: float in [-1, 1]:
			var prev := PackedVector3Array()
			for i in 11:
				var u := i / 10.0
				var angle := u * 1.35
				var x := s * sin(angle) * 0.105
				var z := -0.021 - cos(angle) * 0.115
				var top := 0.039 - 0.012 * pow(u, 3)
				var bottom := -0.011 + 0.018 * exp(-u * 9.0) + 0.008 * pow(u, 4)
				var ring := PackedVector3Array()
				for h: float in [bottom - 0.005, bottom, top - 0.013, top - 0.010, top, top + 0.004]:
					ring.append(Vector3(x, h, z))
				if i > 0:
					for j in 5:
						var tint: Color = [frame, GLASS, Color(0.156, 0.240, 0.242, Kit.GLASS), GLASS, frame][j]
						if s > 0:
							m.quad(prev[j], prev[j+1], ring[j+1], ring[j], tint)
						else:
							m.quad(ring[j], ring[j+1], prev[j+1], prev[j], tint)
				prev = ring
			m.casework(Vector3(s * 0.096, 0.013, -0.025), Vector3(0.015, 0.026, 0.065), 0.004, BLACK)
		m.casework(Vector3(0, 0.001, -0.136), Vector3(0.019, 0.015, 0.009), 0.003, BLACK)
	return m


func _face(m: Kit) -> void:
	var skin := Color("955f43")
	# Brow ridge, cheekbones, eye sockets and bridge follow the tapered face.
	m.oval(Vector3(0, 0.014, -0.067), Vector3(0.096, 0.062, 0.055), skin, Basis.IDENTITY, _sides(20), 5 if tier == 0 else 9)
	m.oval(Vector3(0, 0.003, -0.114), Vector3(0.012, 0.028, 0.013), skin, Basis(Vector3.RIGHT, 0.34), _sides(12))
	for s: float in [-1, 1]:
		var b := Basis(Vector3.UP, -s * 0.22) * Basis(Vector3.BACK, s * 0.08)
		var p := Vector3(s * 0.034, 0.014, -0.11)
		if tier == 0:
			m.oval(p - b.z * 0.008, Vector3(0.016, 0.005, 0.004), Color("997d64"), b, 8, 4)
			m.oval(p - b.z * 0.011, Vector3(0.0058, 0.0044, 0.0025), DARK, b, 6, 4)
			m.link(p - b.x * 0.021 + b.y * 0.012, p + b.x * 0.021 + b.y * 0.013,
				0.004, 0.004, Color("372b21"), 6)
			continue
		m.oval(p + b.y * 0.007, Vector3(0.024, 0.013, 0.008), Color("754833"), b, 14)
		m.oval(p - b.z * 0.005, Vector3(0.017, 0.0068, 0.0055), Color("382a25"), b, 14)
		m.oval(p - b.z * 0.008, Vector3(0.014, 0.0044, 0.004), Color("957e67"), b, 12)
		m.oval(p - b.z * 0.011, Vector3(0.0059, 0.0041, 0.0024), Color("271e19"), b, 10)
		m.oval(p - b.z * 0.013 + b.y * 0.001, Vector3(0.0007, 0.0007, 0.0006), Color("dcc9a9"), b, 6, 3)
		m.oval(p - b.y * 0.010, Vector3(0.023, 0.0068, 0.010), skin, b, 12)
		var brow := p + b.y * 0.011 - b.z * 0.009
		m.link(brow - b.x * s * 0.019, brow + b.x * s * 0.009 + b.y * 0.004, 0.0043, 0.005, Color("392c23"), 7)
		m.link(brow + b.x * s * 0.009 + b.y * 0.004, brow + b.x * s * 0.027, 0.005, 0.002, Color("463126"), 7)


func _helmet(m: Kit) -> void:
	var shell := Color(0.214, 0.258, 0.261, Kit.ENAMEL)
	m.loft(
		Vector3.ZERO,
		[
			Vector4(0.017, 0.119, 0.140, 0.003),
			Vector4(0.033, 0.130, 0.151, 0),
			Vector4(0.076, 0.123, 0.145, 0.002),
			Vector4(0.120, 0.100, 0.123, 0.005),
			Vector4(0.144, 0.073, 0.094, 0.004),
			Vector4(0.156, 0.042, 0.049, 0)
		],
		shell,
		_sides(18),
		Basis(Vector3.RIGHT, 0.16)
	)
	m.loft(
		Vector3.ZERO,
		[Vector4(0.015, 0.123, 0.142, 0), Vector4(0.021, 0.132, 0.149, 0), Vector4(0.034, 0.131, 0.152, 0)],
		BLACK,
		_sides(18),
		Basis(Vector3.RIGHT, 0.16)
	)
	m.casework(
		Vector3(0, 0.089, -0.137), Vector3(0.070, 0.067, 0.031), 0.009, BLACK, Basis(Vector3.RIGHT, 0.38)
	)
	m.casework(
		Vector3(0, 0.091, -0.148), Vector3(0.040, 0.045, 0.022), 0.006, CLIP, Basis(Vector3.RIGHT, 0.38)
	)
	m.box(Vector3(0, 0.089, -0.163), Vector3(0.023, 0.020, 0.011), DARK)
	m.casework(Vector3(0, 0.053, 0.139), Vector3(0.125, 0.052, 0.036), 0.012, webbing)
	m.box(Vector3(0, 0.053, 0.159), Vector3(0.074, 0.019, 0.009), trim)
	for s: float in [-1, 1]:
		var axis := Basis(Vector3.BACK, -s * PI / 2)
		var at := Vector3(s * 0.111, -0.021, 0.005)
		m.oval(at, Vector3(0.030, 0.064, 0.048), RUBBER, Basis.IDENTITY, 10, 5)
		m.column(at + Vector3.RIGHT * s * 0.026, 0.018, 0.041, 0.037, armor, 10, axis)
		m.box(at + Vector3(s * 0.018, 0.066, -0.018), Vector3(0.016, 0.033, 0.112), webbing)
		m.box(at + Vector3(s * 0.029, 0.066, -0.018), Vector3(0.007, 0.025, 0.082), tape)
		m.box(at + Vector3(s * 0.022, 0.034, 0.007), Vector3(0.009, 0.079, 0.021), CLIP)
		if tier == 2:
			m.column(at + Vector3.RIGHT * s * 0.038, 0.012, 0.031, 0.027, BLACK, 16, axis)
			for j in 4:
				m.box(at + Vector3(s * 0.044, (j - 1.5)*0.011, 0),
					Vector3(0.003, 0.004, 0.031), CLIP)
			for j in [-1, 1]:
				m.column(at + Vector3(s * 0.036, 0.065, j * 0.042 - 0.018),
					0.007, 0.006, 0.006, BLACK, 8, axis)
			m.link(Vector3(0.093*s, 0.060, -0.064), Vector3(0.097*s,-0.047,-0.048),
				0.010, 0.009, BLACK, 8)
			m.link(Vector3(0.097*s,-0.047,-0.048), Vector3(0.037*s,-0.113,-0.060),
				0.010, 0.009, BLACK, 8)
	m.link(Vector3(-0.134, -0.035, 0.009), Vector3(-0.119, -0.070, -0.085), 0.006, 0.004, BLACK, 6)
	m.link(Vector3(-0.119, -0.070, -0.085), Vector3(-0.053, -0.073, -0.128), 0.004, 0.004, BLACK, 6)
	m.oval(Vector3(-0.048, -0.073, -0.129), Vector3(0.019, 0.011, 0.013), RUBBER, Basis.IDENTITY, 8, 4)


func _scarf(m: Kit) -> void:
	m.loft(
		Vector3(0, 0.015, 0.020),
		[
			Vector4(-0.065, 0.093, 0.072, 0.038),
			Vector4(0.013, 0.101, 0.108, 0.011),
			Vector4(0.059, 0.111, 0.123, -0.009),
			Vector4(0.109, 0.096, 0.111, -0.014),
			Vector4(0.138, 0.040, 0.057, -0.016)
		],
		Color("957552"),
		_sides(14),
		Basis.IDENTITY,
		0.005
	)
	# A single wrapped band with a dyed selvage avoids intersecting folds.
	var first := m.vertices.size()
	var n := _sides(16)
	m.loft(Vector3(0, 0.062, 0), [
		Vector4(-0.012, 0.111, 0.125, 0),
		Vector4(-0.005, 0.117, 0.139, 0),
		Vector4(0.013, 0.118, 0.137, 0),
		Vector4(0.018, 0.113, 0.134, 0),
		Vector4(0.023, 0.117, 0.136, 0),
		Vector4(0.036, 0.115, 0.134, 0),
		Vector4(0.039, 0.112, 0.132, 0),
		Vector4(0.044, 0.114, 0.133, 0),
		Vector4(0.062, 0.105, 0.114, 0),
		Vector4(0.074, 0.082, 0.096, 0)
	], Color("b6976e"), n, Basis(Vector3.BACK, -0.102), 0.002)
	for j in [3, 4, 5]:
		for i in n+1:
			m.colors[first + j * (n+1) + i] = Color("644633") if j < 5 else Color("90694b")
	for s: float in [-1, 1]:
		m.link(
			Vector3(s * 0.080, 0.009, 0.067), Vector3(s * 0.103, -0.139, 0.107), 0.039, 0.051, DUST, 8, 0.005
		)
	var b := Basis(Vector3.RIGHT, -0.24)
	m.casework(Vector3(0, -0.068, 0.110), Vector3(0.205, 0.213, 0.075), 0.022, DUST, b)
	m.label(Vector3(0, -0.066, 0.149), b.x * 0.078, b.y * 0.081, WOVEN)


func upper() -> Kit:
	var m := Kit.new()
	for s: float in [-1, 1]:
		var left := s < 0
		var shoulder := Vector3(s * 0.197, -0.032, 0.021 if left else -0.006)
		var elbow := OperatorRig.ELBOW if left else Vector3(0.278, -0.237, -0.056)
		var wrist := Vector3(-0.025, -0.09, -0.393) if left else Vector3(0.121, -0.085, -0.089)
		_sleeve(m, shoulder, elbow, wrist)
		var b := Basis(Quaternion(Vector3.UP, elbow.direction_to(shoulder)))
		var band := shoulder.lerp(elbow, 0.50)
		m.column(band, 0.055, 0.086, 0.089, tape, 16, b)
		m.column(band + b.y * 0.016, 0.005, 0.0896, 0.0896, trim, 16, b)
		var top := shoulder.lerp(elbow, 0.132) + Vector3.RIGHT * s * 0.082
		m.casework(top, Vector3(0.020, 0.088, 0.103), 0.009, webbing, b)
		m.label(top + b.x * s * 0.0107, -b.z * s * 0.042, b.y * 0.016, patch)
		_fitted_grip(m, left)
	return m


func _fitted_grip(m: Kit, left: bool) -> void:
	var arrays := Glove.new().carried(not left, tier > 0)
	var offset := m.vertices.size()
	var at := Vector3(0.067, -0.036, -0.442) if left else Vector3(0.067, -0.085, -0.183)
	var grip := Basis(Vector3.UP, Vector3.FORWARD, Vector3.LEFT) if left else Basis(Vector3.RIGHT, -0.21)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for i in points.size():
		m._vertex(at + grip * points[i], grip * normals[i], arrays[Mesh.ARRAY_COLOR][i])
	for i: int in arrays[Mesh.ARRAY_INDEX]:
		m.indices.append(offset + i)


func _sleeve(m: Kit, shoulder: Vector3, elbow: Vector3, wrist: Vector3) -> void:
	# Continuous rings transported over the elbow. The bend uses a quadratic
	# arc, so the outer cloth stretches without exposing a flat end cap.
	var centres := PackedVector3Array()
	var widths := PackedFloat32Array()
	for v: Vector2 in [Vector2(-0.25, 0.020), Vector2(-0.16, 0.066), Vector2(-0.05, 0.085),
		Vector2(0.12, 0.090), Vector2(0.27, 0.087), Vector2(0.37, 0.090), Vector2(0.46, 0.080),
		Vector2(0.57, 0.082), Vector2(0.65, 0.072), Vector2(0.71, 0.079)]:
		centres.append(shoulder.lerp(elbow, v.x))
		widths.append(v.y)
	var a := centres[centres.size() - 1]
	var b := elbow.lerp(wrist, 0.29)
	for i in range(1, 7):
		var t := i / 6.0
		centres.append(a.lerp(elbow, t).lerp(elbow.lerp(b, t), t))
		widths.append(0.072 + cos(i * 2.2) * 0.004)
	for v: Vector2 in [Vector2(0.37, 0.066), Vector2(0.42, 0.073), Vector2(0.52, 0.063),
		Vector2(0.58, 0.067), Vector2(0.69, 0.057), Vector2(0.75, 0.061),
		Vector2(0.78, 0.053), Vector2(0.80, 0.054), Vector2(0.84, 0.054),
		Vector2(0.875, 0.053), Vector2(0.895, 0.050), Vector2(0.95, 0.045), Vector2(1.05, 0.037)]:
		centres.append(elbow.lerp(wrist, v.x))
		widths.append(v.y)
	var n := _sides(14)
	var offset := m.vertices.size()
	var x := Vector3.RIGHT
	var along := 0.0
	for j in centres.size():
		var prev := centres[maxi(0, j-1)]
		var next := centres[mini(centres.size()-1, j+1)]
		var axis := prev.direction_to(next)
		x = (x - axis * x.dot(axis)).normalized()
		var z := x.cross(axis)
		along += prev.distance_to(centres[j])
		var dye := shirt.lerp(sleeve, smoothstep(0.18, 0.34, along))
		var cuff := centres.size() - j
		if cuff <= 6:
			dye = webbing if cuff == 5 else BLACK
		for i in n + 1:
			var t := TAU * (i % n) / n
			var wave := sin(t * 3.0 + j * 1.23) * cos(t * 2.0 - j)
			if cuff <= 7:
				wave *= 0.155
			var radial := x * cos(t) + z * sin(t)
			var p := centres[j] + radial * (widths[j] + 0.0055 * wave)
			var tint := 0.98 + wave * 0.115
			m.seams[m.vertices.size()] = Vector2(i * TAU * 0.078 / n, along) * 3.9
			m._vertex(p, radial, Color(dye * tint, Kit.CANVAS))
			if j == 0 or i == 0:
				continue
			var idx := offset + j * (n + 1) + i
			var low := idx - n - 1
			m.indices.append_array(PackedInt32Array([low - 1, idx, idx - 1, low - 1, low, idx]))

	# Seal and tint both ends. Preserve original wrist and shoulder normals
	# on the outer rings so clothing stays round under animation.
	var end := offset + (centres.size()-1) * (n+1)
	for i in n:
		m.triangle(centres[0], m.vertices[offset+i], m.vertices[offset+i+1], shirt)
		m.triangle(centres[-1], m.vertices[end+i+1], m.vertices[end+i], BLACK)


func leg(side: float) -> Kit:
	var m := Kit.new()
	var n: int = [12, 16, 24][tier]
	m.loft(Vector3.ZERO, [
		Vector4(-0.745, 0.063, 0.068, 0),
		Vector4(-0.696, 0.073, 0.076, 0.005),
		Vector4(-0.670, 0.079, 0.075, 0.011),
		Vector4(-0.651, 0.067, 0.069, 0.014),
		Vector4(-0.623, 0.077, 0.077, 0.016),
		Vector4(-0.589, 0.073, 0.082, 0.016),
		Vector4(-0.549, 0.082, 0.087, 0.012),
		Vector4(-0.503, 0.078, 0.085, 0.007),
		Vector4(-0.476, 0.072, 0.077, 0.001),
		Vector4(-0.446, 0.078, 0.084, -0.001),
		Vector4(-0.417, 0.078, 0.089, -0.005),
		Vector4(-0.405, 0.081, 0.090, -0.006),
		Vector4(-0.388, 0.079, 0.082, -0.006),
		Vector4(-0.353, 0.080, 0.087, 0),
		Vector4(-0.326, 0.084, 0.087, -0.004),
		Vector4(-0.311, 0.076, 0.088, 0),
		Vector4(-0.275, 0.087, 0.094, 0),
		Vector4(-0.256, 0.092, 0.102, 0),
		Vector4(-0.206, 0.098, 0.106, 0),
		Vector4(-0.176, 0.096, 0.117, 0)
	], trousers, n, Basis.IDENTITY, 0.0057, 0.899)
	var count := m.seams.size()
	_waist(m, side, count - (n + 1), n)
	# Dye bands on the cloth rather than overlapping rigid cylinders.
	for i in count:
		var y := m.seams[i].y / 3.9
		if (y >= -0.3111 and y < -0.2749) or (y >= -0.530 and y < -0.487):
			m.colors[i] = Color(webbing, Kit.CANVAS)
	m.casework(Vector3(side * 0.087, -0.180, 0.016), Vector3(0.051, 0.163, 0.139), 0.016, trousers.lightened(0.043))
	m.casework(Vector3(side * 0.109, -0.125, 0.012), Vector3(0.016, 0.052, 0.141), 0.006, webbing)
	for dir: float in [-1, 1]:
		m.box(Vector3(side * 0.116, -0.152, 0.014 + dir * 0.043), Vector3(0.009, 0.050, 0.019), armor)
		m.box(Vector3(side * 0.121, -0.158, 0.014 + dir * 0.043), Vector3(0.006, 0.011, 0.023), CLIP)
	return m


func _waist(m: Kit, side: float, last: int, n: int) -> void:
	# Join each leg to half of the waistband. The two inner arcs terminate on
	# the same centre line with identical pelvic weights, even at a full crouch.
	var previous := last
	for row in 5:
		var start := m.vertices.size()
		for i in n + 1:
			var angle := (i % n) * TAU / n
			var x := cos(angle)
			var z := sin(angle)
			var outer := maxf(0, side * x)
			var inner := maxf(0, -side * x)
			var radius: float = [0.195, 0.197, 0.199, 0.195, 0.18][row]
			var h: float = [-0.071, -0.071, -0.018, 0.049, 0.098][row]
			var at := Vector3(side * (radius * outer - OperatorRig.HALF_WIDTH),
				h - inner * 0.062, z * (0.129 + row * 0.002) + 0.006)
			var normal := Vector3(side * outer * 0.78, -0.11 - inner, z).normalized()
			if row == 0:
				at = m.vertices[last + i].lerp(at, 0.45)
				normal = m.normals[last + i].lerp(normal, 0.45).normalized()
			m.seams[m.vertices.size()] = Vector2(i * 0.17, at.y * 3.9)
			m._vertex(at, normal, trousers)
			if i == 0 or (row > 1 and side * cos(angle - PI / n) < 0.0):
				continue
			var a := previous + i
			var b := start + i
			m.indices.append_array(PackedInt32Array([a - 1, b, b - 1, a - 1, a, b]))
		previous = start


func knee() -> Kit:
	var m := Kit.new()
	m.loft(Vector3(0, 0, -0.068), [
		Vector4(-0.102, 0.046, 0.021, 0.017), Vector4(-0.068, 0.069, 0.032, 0.002),
		Vector4(-0.023, 0.076, 0.038, 0), Vector4(0.036, 0.077, 0.036, 0),
		Vector4(0.079, 0.062, 0.029, 0.007), Vector4(0.096, 0.042, 0.022, 0.014)
	], webbing, _sides(12), Basis.IDENTITY, 0.001)
	m.casework(Vector3(0, -0.003, -0.095), Vector3(0.118, 0.128, 0.045), 0.019, RUBBER if coast else CLIP)
	for y: float in [-0.041, -0.021, 0.022, 0.041]:
		m.box(Vector3(0, y, -0.118), Vector3(0.065, 0.004, 0.004), armor)
	return m


func boot() -> Kit:
	var m := Kit.new()
	var hide := BLACK if coast else Gear.HIDE
	m.loft(
		Vector3.ZERO,
		[
			Vector4(-0.098, 0.076, 0.144, -0.049),
			Vector4(-0.084, 0.079, 0.149, -0.049),
			Vector4(-0.063, 0.077, 0.148, -0.049)
		],
		RUBBER,
		_sides(12),
		Basis.IDENTITY,
		0.0,
		0.68
	)
	m.loft(
		Vector3.ZERO,
		[
			Vector4(-0.066, 0.077, 0.146, -0.049),
			Vector4(-0.025, 0.072, 0.136, -0.051),
			Vector4(-0.014, 0.073, 0.111, -0.03),
			Vector4(0.021, 0.068, 0.088, -0.004),
			Vector4(0.095, 0.071, 0.072, 0.012),
			Vector4(0.121, 0.080, 0.079, 0.005)
		],
		hide,
		_sides(12),
		Basis.IDENTITY,
		0.002,
		0.83
	)
	m.column(Vector3(0, 0.116, 0), 0.039, 0.082, 0.086, RUBBER, _sides(12))
	if tier > 0:
		for j in 5:
			var here := Vector3(0, 0.002 + j * 0.017, -0.095 + j * 0.006)
			m.box(here, Vector3(0.078, 0.008, 0.019), BLACK)
			if tier == 2:
				for x: float in [-1, 1]:
					var eye := here + Vector3(x * 0.038, 0, 0)
					m.column(eye, 0.010, 0.008, 0.008, CLIP, 8, Basis(Vector3.RIGHT, PI/2))
					m.box(here + Vector3(0, 0.008, -0.010), Vector3(0.079, 0.004, 0.005),
						LACES, Basis(Vector3.BACK, x * 0.226))
	if tier == 2:
		for j in 6:
			m.box(Vector3(0, -0.089, -0.153 + j * 0.043),
				Vector3(0.14 if j in [1,2,3,4] else 0.11, 0.016, 0.017), BLACK)
	return m
