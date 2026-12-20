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
	var border := PackedVector2Array([Vector2(77, -32), Vector2(34, -39), Vector2(28, -30),
		Vector2(27, 19), Vector2(35, 34), Vector2(46, 38), Vector2(74, 28)])
	for i in border.size() - 1:
		_sew(border[i], border[i+1])
	for j in 3:
		_line(Vector2(36, -20 + j*14), Vector2(66, -14 + j*8), 1.7, 0.42)
	for i in 9:
		for j in 5:
			var p := Vector2(33 + i * 3.7, -34 + j * 2)
			_line(p, p, 0.48, 0.16)
	# The thumb bends through a broad gusset. Keep the seam along the
	# edge and place two light creases across the hinge, clear of the pad.
	for joint in [73, 77]:
		_line(Vector2(43, joint - 1), Vector2(58, joint + 1), 0.8, 0.49)
	_line(Vector2(51, 98), Vector2(51, 113), 11.4, 0.47)
	for v in [-1, 1]:
		_sew(Vector2(51 + v * 11, 49), Vector2(51 + v * 10, 96))
	_sew(Vector2(41, 89), Vector2(61, 85))
	_sew(Vector2(74, -36), Vector2(74, 35))
	cloth.generate_mipmaps()
	return ImageTexture.create_from_image(cloth)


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
