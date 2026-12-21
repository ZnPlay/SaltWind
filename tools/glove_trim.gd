extends RefCounted

# Draw once on the flat cutting pattern, in millimetres. Single-channel
# mipmaps keep the recessed stitches legible without flash on distant fingers.
const SIZE := 512
const SCALE := SIZE / 224.0
const ORIGIN := Vector2(96, 72)
var cloth := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_L8)


func emboss() -> ImageTexture:
	cloth.fill(Color(0.63, 0.63, 0.63))
	for i in 4:
		var y := 33.75 - 22.5 * i
		var a := Vector2(6, y)
		var b := Vector2(16, y)
		_panel(a, b, 8.9)
		for j in 3:
			_line(a + Vector2(4*j, -4), a + Vector2(4*j, 4), 0.78, 0.5)
		_panel(Vector2(-26, y), Vector2(-13, y), 6.9)
		_line(Vector2(-54, y), Vector2(-40, y), 7.0, 0.49)
		for v in [-1, 1]:
			_sew(Vector2(-67, y + v * 9), Vector2(0, y + v * 9))
		# Flexion folds and fingertip reinforcement.
		for k in [-58, -36, -32, -4]:
			_line(Vector2(k, y - 8), Vector2(k, y + 8), 0.59, 0.28)
		_line(Vector2(-81, y), Vector2(-70, y), 10.7, 0.36)
	# The radial edge runs around the base of the thumb. A bias-cut
	# insert and short folds follow the pull of the web across the palm.
	_line(Vector2(46, 9), Vector2(55, 21), 17.8, 0.55)
	_line(Vector2(45, 8), Vector2(55, 21), 16.5, 0.72)
	_line(Vector2(43, 8), Vector2(54, 20), 15.1, 0.62)
	var border := PackedVector2Array([Vector2(76, -31), Vector2(40, -37), Vector2(30, -31),
		Vector2(28, -21), Vector2(34, 6), Vector2(32, 17), Vector2(38, 30),
		Vector2(50, 38), Vector2(64, 40), Vector2(72, 35)])
	for i in border.size() - 1:
		_sew(border[i], border[i+1])
	for i in 8:
		for j in 4:
			var p := Vector2(39 + i * 3.7, -31 + j * 3.5 + i * 0.44)
			_line(p, p, 0.67, 0.30)
	_fold(Vector2(41,-19), Vector2(57,16), 0.99, -3.4)
	_fold(Vector2(40,4), Vector2(50,20), 0.91, -2.8)
	_fold(Vector2(61,6), Vector2(67,36), 1.1, 2.1)
	_fold(Vector2(65,-4), Vector2(70,15), 1.05, 1.6)
	# On the thumb, stroke the outer seam inside the turn of the leather.
	# Leave the centre of the pad and its silhouette uninterrupted.
	_sew(Vector2(48,38), Vector2(57,57))
	_sew(Vector2(57,57), Vector2(56,93))
	_fold(Vector2(43,62), Vector2(56,59), 1.5, -2.2)
	_fold(Vector2(46,65), Vector2(56,62), 1.0, -1.5)
	_fold(Vector2(43,85), Vector2(59,83), 1.5, -3.5)
	_fold(Vector2(47,90), Vector2(60,87), 1.1, -2.2)
	_line(Vector2(51, 106), Vector2(51, 113), 10.2, 0.54)
	_sew(Vector2(43,99), Vector2(57,95))
	_sew(Vector2(72, -38), Vector2(72, 35))
	cloth.generate_mipmaps()
	return ImageTexture.create_from_image(cloth)


# Taper the crease and its lit lip at both ends. Baking the relief
# into the existing single channel costs no samples during a match.
func _fold(a: Vector2, b: Vector2, width: float, bow: float) -> void:
	var normal := a.direction_to(b).orthogonal()
	for i in 64:
		var t := float(i) / 63.0
		var k := sin(t * PI)
		var p := a.lerp(b, t) + normal * k * bow
		var lip := p + normal * k * width * 1.6
		_line(lip, lip, k * width, 0.63 + 0.14 * k)
		_line(p, p, k * width * 0.88, 0.63 - 0.17 * k)


func _panel(a: Vector2, b: Vector2, r: float) -> void:
	_line(a, b, r+0.55, 0.33)
	_line(a, b, r-0.26, 0.69)
	_line(a, b, r-1.27, 0.39)
	_line(a + Vector2(0, 0.4), b + Vector2(0, 0.4), r-2.5, 0.45)


func _sew(a: Vector2, b: Vector2) -> void:
	_line(a, b, 1.17, 0.27)
	var count := maxi(1, roundi(a.distance_to(b) / 3.6))
	for i in count:
		_line(a.lerp(b, (i+0.1)/count), a.lerp(b, (i+0.68)/count), 0.36, 0.94)


func _line(a: Vector2, b: Vector2, r: float, shade: float) -> void:
	a = (a + ORIGIN) * SCALE
	b = (b + ORIGIN) * SCALE
	var radius := r * SCALE
	var lo := Vector2i((a.min(b) - Vector2.ONE * (radius+1)).floor())
	var hi := Vector2i((a.max(b) + Vector2.ONE * (radius+1)).ceil())
	var delta := b - a
	var length := maxf(delta.length_squared(), 0.001)
	for y in range(lo.y, hi.y):
		for x in range(lo.x, hi.x):
			var d := Vector2(x, y) - a
			var t := clampf(d.dot(delta) / length, 0, 1)
			var k := (d - t * delta).length()
			if k < radius + 0.5:
				var amount := smoothstep(radius - 0.5, radius + 0.5, k)
				var tone := lerpf(shade, cloth.get_pixel(x, y).r, amount)
				cloth.set_pixel(x, y, Color(tone, tone, tone))
