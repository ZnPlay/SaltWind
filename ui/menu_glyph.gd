class_name MenuGlyph
extends Control

enum Kind { START, OPTIONS, EXIT, LOCATION, SUN, CT, T }
var glyph: Kind
var tint: Color


static func add(parent: Control, kind: Kind, px: float, py: float, width: float, color: Color) -> MenuGlyph:
	var art := MenuGlyph.new()
	art.glyph = kind
	art.tint = color
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SwUI.place(parent, art, px, py, width, width)
	return art


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0, size / 32.0)
	var c := Vector2(16, 16)
	var mark := SwUI.INK if tint != SwUI.INK else (SwUI.CT if glyph == Kind.CT else SwUI.T)
	match glyph:
		Kind.START:
			draw_colored_polygon(PackedVector2Array([Vector2(7, 5), Vector2(24, 16), Vector2(7, 27)]), tint)
		Kind.OPTIONS:
			draw_arc(c, 10, 0, TAU, 32, tint, 2.4, true)
			draw_arc(c, 4, 0, TAU, 24, tint, 2.2, true)
			for i in 8:
				var d := Vector2.from_angle(TAU * i / 8.0)
				draw_line(c + d * 10, c + d * 14, tint, 4.5, true)
		Kind.EXIT:
			draw_polyline(PackedVector2Array([Vector2(17, 8), Vector2(17, 4), Vector2(5, 4),
				Vector2(5, 28), Vector2(17, 28), Vector2(17, 24)]), tint, 2.4, true)
			draw_line(Vector2(11, 16), Vector2(29, 16), tint, 2.5, true)
			draw_polyline(PackedVector2Array([Vector2(22, 9), Vector2(29, 16), Vector2(22, 23)]), tint, 2.5, true)
		Kind.LOCATION:
			draw_arc(Vector2(16, 12), 10, deg_to_rad(143), deg_to_rad(397), 30, tint, 2.2, true)
			draw_polyline(PackedVector2Array([Vector2(8, 18), Vector2(16, 30), Vector2(24, 18)]), tint, 2.2, true)
			draw_circle(Vector2(16, 12), 3.5, tint)
		Kind.SUN:
			c.y = 19
			draw_arc(c, 8, PI, TAU, 24, tint, 1.5, true)
			for i in 9:
				var d := Vector2.from_angle(PI + PI * i / 8.0)
				draw_line(c + d * 10.4, c + d * (16 if i % 2 == 0 else 13), tint, 1.2, true)
			for i in 3:
				draw_line(Vector2(4 + i * 3, 19 + i * 3), Vector2(28 - i * 3, 19 + i * 3), tint, 1.35, true)
		Kind.CT:
			draw_colored_polygon(PackedVector2Array([Vector2(16, 1), Vector2(29, 6), Vector2(26, 22),
				Vector2(16, 31), Vector2(6, 22), Vector2(3, 6)]), tint)
			draw_polyline(PackedVector2Array([Vector2(8, 12), Vector2(16, 19), Vector2(24, 12)]), mark, 3.4, true)
		Kind.T:
			draw_colored_polygon(PackedVector2Array([Vector2(16, 1), Vector2(31, 24), Vector2(16, 30), Vector2(1, 24)]), tint)
			draw_polyline(PackedVector2Array([Vector2(10, 22), Vector2(16, 13), Vector2(22, 22)]), mark, 3.4, true)
