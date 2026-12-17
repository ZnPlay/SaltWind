extends RefCounted

# Local y is up, -z is forward. Torso origin at pelvis, lower limbs originate at
# their rotating joint. Shoulder group follows the view independently of the hips.
const Kit = preload("res://tools/kit_geometry.gd")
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
const LIGHT := Color(0.47, 0.681, 0.727, Kit.GLASS)
const STITCH := Color("7a776b")
const WOVEN := Rect2(4, 564, 504, 455)
var coast: bool
var shirt: Color
var sleeve: Color
var trousers: Color
var webbing: Color
var canvas: Color
var armor: Color
var tape: Color
var trim: Color
var patch: Rect2


func _init(team: int) -> void:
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


func torso() -> Kit:
	var m := Kit.new()
	m.loft(
		Vector3.ZERO,
		[
			Vector4(-0.091, 0.147, 0.080, -0.026),
			Vector4(-0.063, 0.177, 0.116, -0.021),
			Vector4(0.008, 0.181, 0.124, -0.013),
			Vector4(0.079, 0.179, 0.124, -0.003)
		],
		trousers,
		14,
		Basis.IDENTITY,
		0.002,
		0.82
	)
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
		16,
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
		12,
		Basis.IDENTITY,
		0.0016,
		0.69
	)
	# Front panel, pack, waist belt and textile mantle.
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
	m.loft(
		Vector3.ZERO,
		[
			Vector4(0.046, 0.193, 0.159, 0.012),
			Vector4(0.069, 0.198, 0.159, 0.012),
			Vector4(0.123, 0.189, 0.148, 0.010)
		],
		RUBBER,
		12,
		Basis.IDENTITY,
		0,
		0.76
	)
	m.casework(Vector3(0, 0.083, -0.147), Vector3(0.086, 0.050, 0.026), 0.007, CLIP)
	m.box(Vector3(0, 0.083, -0.161), Vector3(0.053, 0.023, 0.008), BLACK)
	for s: float in [-1, 1]:
		var cross := Basis(Vector3.BACK, s * 0.19)
		var shoulder := Vector3(s * 0.146, 0.537, -0.006)
		m.casework(shoulder, Vector3(0.065, 0.087, 0.277), 0.025, webbing, cross)
		m.box(shoulder + Vector3(s * 0.001, -0.066, -0.147), Vector3(0.051, 0.171, 0.028), canvas, cross)
		m.casework(shoulder + Vector3(0, -0.083, -0.165), Vector3(0.061, 0.034, 0.020), 0.005, BLACK, cross)
		m.box(Vector3(s * 0.082, 0.327, 0.25), Vector3(0.026, 0.215, 0.019), armor)
		m.box(Vector3(s * 0.082, 0.332, 0.266), Vector3(0.036, 0.044, 0.015), CLIP)
		var mid := Vector3(s * 0.182, 0.083, -0.028)
		m.casework(mid, Vector3(0.086, 0.115, 0.118), 0.013, webbing)
		m.box(mid + Vector3(s * 0.044, 0.033, 0), Vector3(0.008, 0.039, 0.113), canvas)
		m.box(mid + Vector3(s * 0.045, 0.001, 0), Vector3(0.011, 0.055, 0.024), BLACK)
		m.casework(Vector3(s * 0.173, 0.107, 0.100), Vector3(0.076, 0.114, 0.097), 0.014, armor)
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
			12,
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
				14,
				tilt,
				0.004
			)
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
		16,
		Basis.IDENTITY,
		0.001
	)
	if coast:
		_helmet(m)
	else:
		_scarf(m)
	# Covered lower face, cheek folds and inset, coated goggles.
	var fabric := Color(MASK if coast else Color("775845"), Kit.CANVAS)
	var frame := BLACK if coast else Color(0.239, 0.188, 0.161, Kit.ENAMEL)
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
		16,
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
			12,
			Basis(Vector3.BACK, -0.18 + i * 0.13),
			0.002
		)
	for s: float in [-1, 1]:
		var b := Basis(Vector3.UP, -s * 0.29) * Basis(Vector3.BACK, s * 0.061)
		var p := Vector3(s * 0.044, 0.009, -0.102)
		var width := 0.097 if coast else 0.089
		m.casework(p, Vector3(width, 0.066, 0.050), 0.016, frame, b)
		m.casework(p - b.z * 0.022, Vector3(width - 0.014, 0.051, 0.022), 0.009, GLASS, b)
		m.face(p + b * Vector3(0, 0.010, -0.034), -b.x * 0.027, b.y * 0.003, LIGHT.darkened(0.39))
		m.box(Vector3(s * 0.092, 0.019, -0.001), Vector3(0.016, 0.032, 0.141), BLACK)

	m.box(Vector3(0, 0.019, -0.119), Vector3(0.026, 0.016, 0.019), frame)
	return m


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
		18,
		Basis(Vector3.RIGHT, 0.16)
	)
	m.loft(
		Vector3.ZERO,
		[Vector4(0.015, 0.123, 0.142, 0), Vector4(0.021, 0.132, 0.149, 0), Vector4(0.034, 0.131, 0.152, 0)],
		BLACK,
		18,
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
		14,
		Basis.IDENTITY,
		0.005
	)
	for i in 3:
		var b := Basis(Vector3.BACK, 0.15 if i == 1 else -0.112)
		var c := Vector3(0, 0.048 + i * 0.022, 0.006)
		var r := 0.111 - 0.003 * i
		m.loft(
			c,
			[
				Vector4(-0.011, r - 0.007, r + 0.014, 0),
				Vector4(0.005, r, r + 0.021, 0),
				Vector4(0.025, r + 0.001, r + 0.020, 0),
				Vector4(0.037, r - 0.015, r + 0.011, 0)
			],
			Color("b6976e") if i != 1 else Color("684b3b"),
			14,
			b,
			0.004
		)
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
		var shoulder := Vector3(s * 0.202, -0.028, 0.038 if left else -0.003)
		var elbow := Vector3(-0.207, -0.202, -0.217) if left else Vector3(0.268, -0.255, -0.076)
		var wrist := Vector3(-0.012, -0.107, -0.394) if left else Vector3(0.155, -0.098, -0.172)
		var p := Vector3(0.026, -0.08, -0.452) if left else Vector3(0.103, -0.092, -0.211)
		var b := Basis(Quaternion(Vector3.UP, elbow.direction_to(shoulder)))
		var span := elbow.distance_to(shoulder)
		m.loft(
			elbow,
			[
				Vector4(-0.042, 0.050, 0.047, 0.012),
				Vector4(0, 0.072, 0.076, 0),
				Vector4(span * 0.12, 0.078, 0.073, 0),
				Vector4(span * 0.24, 0.070, 0.073, 0),
				Vector4(span * 0.28, 0.082, 0.084, 0),
				Vector4(span * 0.37, 0.079, 0.078, 0),
				Vector4(span * 0.52, 0.084, 0.078, 0.003),
				Vector4(span * 0.84, 0.091, 0.084, 0),
				Vector4(span, 0.088, 0.080, 0)
			],
			shirt,
			12,
			b,
			0.006
		)
		m.oval(shoulder, Vector3(0.087, 0.085, 0.10), sleeve, b, 10, 5)
		var band := shoulder.lerp(elbow, 0.43)
		m.column(band, 0.064, 0.091, 0.096, tape, 12, b)
		m.column(band + b.y * 0.019, 0.009, 0.096, 0.096, trim, 12, b)
		var top := shoulder.lerp(elbow, 0.095) + Vector3.RIGHT * s * 0.085
		m.casework(top, Vector3(0.024, 0.122, 0.124), 0.011, webbing, b)
		m.label(top + Vector3.RIGHT * s * 0.013, -b.z * s * 0.055, b.y * 0.021, patch)
		m.oval(elbow, Vector3(0.073, 0.074, 0.081), armor, b, 10, 4)
		var fore := Basis(Quaternion(Vector3.UP, elbow.direction_to(wrist)))
		span = elbow.distance_to(wrist)
		m.loft(
			elbow,
			[
				Vector4(0, 0.069, 0.073, 0),
				Vector4(span * 0.17, 0.076, 0.072, 0.005),
				Vector4(span * 0.28, 0.068, 0.071, -0.004),
				Vector4(span * 0.35, 0.079, 0.072, -0.004),
				Vector4(span * 0.42, 0.066, 0.065, 0),
				Vector4(span * 0.46, 0.071, 0.073, 0.006),
				Vector4(span * 0.74, 0.050, 0.048, 0),
				Vector4(span, 0.043, 0.040, 0)
			],
			sleeve,
			12,
			fore,
			0.004
		)
		m.column(elbow.lerp(wrist, 0.57), 0.043, 0.067, 0.062, shirt, 10, fore)
		m.column(elbow.lerp(wrist, 0.815), 0.071, 0.057, 0.053, BLACK, 10, fore)
		m.column(elbow.lerp(wrist, 0.89), 0.023, 0.056, 0.053, webbing, 10, fore)
		m.link(wrist, p, 0.049, 0.045, Gear.HIDE, 10)
		m.oval(p, Vector3(0.040, 0.052, 0.052), Gear.PALM, fore, 10, 5)
		for i in 4:
			var c := p + Vector3(-0.006, -0.037 + i * 0.017, -0.035)
			m.link(c + Vector3(-0.026, 0, 0), c + Vector3(0.026, 0, 0), 0.012, 0.011, Gear.HIDE, 7)
	var device := Vector3(0.082, 0.003, -0.340)
	m.casework(device, Vector3(0.083, 0.085, 0.411), 0.009, Gear.COAT)
	m.casework(device + Vector3(0, -0.016, 0.166), Vector3(0.094, 0.121, 0.179), 0.012, Gear.GRAPHITE)
	m.casework(device + Vector3(0, 0.0, -0.206), Vector3(0.097, 0.093, 0.090), 0.009, BLACK)
	m.casework(device + Vector3(0, 0.0, -0.202), Vector3(0.098, 0.098, 0.018), 0.004, Gear.PEWTER)
	m.casework(device + Vector3(0, 0.0, -0.251), Vector3(0.058, 0.058, 0.015), 0.004, Gear.GRAPHITE)
	m.face(device + Vector3.FORWARD * 0.26, Vector3.LEFT * 0.017, Vector3.UP * 0.017, GLASS)
	m.box(device + Vector3(0, 0.046, 0.068), Vector3(0.085, 0.017, 0.079), BLACK)
	m.box(device + Vector3(0, 0.112, 0.068), Vector3(0.080, 0.010, 0.036), Gear.GRAPHITE)
	for s: float in [-1, 1]:
		m.box(device + Vector3(s * 0.035, 0.078, 0.068), Vector3(0.010, 0.064, 0.036), Gear.GRAPHITE)
		m.box(device + Vector3(s * 0.043, 0, -0.072), Vector3(0.008, 0.040, 0.153), BLACK)
		for j in 5:
			m.box(device + Vector3(s * 0.047, 0, -0.016 - 0.026 * j), Vector3(0.008, 0.025, 0.012), Gear.COAT)
	return m


func thigh(side: float) -> Kit:
	var m := Kit.new()
	m.loft(
		Vector3.ZERO,
		[
			Vector4(-0.390, 0.073, 0.084, 0),
			Vector4(-0.369, 0.075, 0.082, 0),
			Vector4(-0.323, 0.087, 0.086, -0.003),
			Vector4(-0.31, 0.079, 0.089, 0),
			Vector4(-0.282, 0.083, 0.089, 0),
			Vector4(-0.267, 0.089, 0.097, 0),
			Vector4(-0.213, 0.093, 0.106, 0),
			Vector4(-0.148, 0.096, 0.111, 0),
			Vector4(-0.118, 0.093, 0.113, 0),
			Vector4(-0.107, 0.095, 0.125, 0.009),
			Vector4(-0.094, 0.094, 0.111, 0),
			Vector4(-0.075, 0.101, 0.117, 0),
			Vector4(-0.032, 0.103, 0.137, 0.011),
			Vector4(0.029, 0.092, 0.122, 0.012)
		],
		trousers,
		12,
		Basis.IDENTITY,
		0.005
	)
	m.casework(
		Vector3(side * 0.079, -0.166, 0.012), Vector3(0.066, 0.160, 0.144), 0.016, trousers.lightened(0.043)
	)
	m.box(Vector3(side * 0.110, -0.118, 0.013), Vector3(0.018, 0.049, 0.139), webbing)
	m.box(Vector3(side * 0.116, -0.148, 0.013), Vector3(0.013, 0.047, 0.026), armor)
	m.column(Vector3(0, -0.286, 0), 0.044, 0.096, 0.098, webbing, 12)
	return m


func shin() -> Kit:
	var m := Kit.new()
	m.loft(
		Vector3.ZERO,
		[
			Vector4(-0.363, 0.069, 0.072, 0),
			Vector4(-0.289, 0.069, 0.071, 0.004),
			Vector4(-0.263, 0.079, 0.072, 0.013),
			Vector4(-0.238, 0.066, 0.071, 0.016),
			Vector4(-0.222, 0.082, 0.079, 0.011),
			Vector4(-0.201, 0.076, 0.083, 0.016),
			Vector4(-0.15, 0.085, 0.086, 0.011),
			Vector4(-0.129, 0.081, 0.089, 0.007),
			Vector4(-0.089, 0.077, 0.080, 0.002),
			Vector4(-0.047, 0.079, 0.086, 0),
			Vector4(0.027, 0.074, 0.088, 0),
			Vector4(0.060, 0.065, 0.058, 0)
		],
		trousers,
		12,
		Basis.IDENTITY,
		0.005
	)
	m.column(Vector3(0, -0.097, 0), 0.047, 0.089, 0.091, armor, 10)
	m.casework(Vector3(0, -0.005, -0.071), Vector3(0.146, 0.171, 0.071), 0.028, webbing)
	m.casework(Vector3(0, -0.007, -0.096), Vector3(0.120, 0.133, 0.059), 0.024, RUBBER if coast else CLIP)
	for y in [-0.041, -0.021, 0.022, 0.041]:
		m.box(Vector3(0, y, -0.125), Vector3(0.063, 0.006, 0.006), armor)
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
		12,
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
		12,
		Basis.IDENTITY,
		0.002,
		0.83
	)
	m.column(Vector3(0, 0.116, 0), 0.039, 0.082, 0.086, RUBBER, 12)
	for j in 5:
		m.box(Vector3(0, 0.002 + j * 0.017, -0.095 + j * 0.006), Vector3(0.078, 0.008, 0.019), CLIP)
	return m
