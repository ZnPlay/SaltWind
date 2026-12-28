class_name SwUI
extends RefCounted

const LOGO := preload("res://assets/ui/icon.svg")
const FONT := preload("res://assets/fonts/NotoSansTC-SemiBold.ttf")
const NUM := preload("res://assets/fonts/BarlowCondensed-Bold.ttf")
const TITLE := preload("res://assets/fonts/Saltwind-Title.ttf")
const INK := Color("101419")
const PAPER := Color("f2f3ed")
const GOLD := Color("f0b14b")
const MUTE := Color("c4cac9")
const SEA := Color("80c6c3")
const CT := Color("8ac8f1")
const T := Color("ff995f")
const PANEL := Color("11161bf5")
const LINE := Color("d0d7db51")


static func place(parent: Node, node: Control, x: float, y: float, w: float, h: float) -> void:
	parent.add_child(node)
	node.position = Vector2(x, y)
	node.size = Vector2(w, h)


static func logo(parent: Control, x: float, y: float, width: float) -> void:
	var image := TextureRect.new()
	image.texture = LOGO
	image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(parent, image, x, y, width, width)


static func fill(parent: Node, node: Control) -> void:
	parent.add_child(node)
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


static func center(parent: Node, w: float, h: float) -> Control:
	var canvas := Control.new()
	parent.add_child(canvas)
	canvas.set_anchors_preset(Control.PRESET_CENTER)
	canvas.grow_horizontal = Control.GROW_DIRECTION_BOTH
	canvas.grow_vertical = Control.GROW_DIRECTION_BOTH
	canvas.offset_left = -w / 2
	canvas.offset_top = -h / 2
	canvas.offset_right = w / 2
	canvas.offset_bottom = h / 2
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return canvas


static func box(parent: Node, x: float, y: float, w: float, h: float, color: Color) -> ColorRect:
	var rect := ColorRect.new()
	rect.color = color
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(parent, rect, x, y, w, h)
	return rect


static func text(parent: Node, caption: String, x: float, y: float, w: float, h: float,
		pt: int = 20, color: Color = PAPER, font: Font = FONT,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.text = caption
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", pt)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(parent, label, x, y, w, h)
	return label


static func flat(fill_color: Color, edge: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var bg := StyleBoxFlat.new()
	bg.bg_color = fill_color
	bg.set_border_width_all(1)
	bg.border_color = edge
	bg.set_corner_radius_all(1)
	return bg


static func button(parent: Node, caption: String, x: float, y: float, w: float,
		h: float, action: Callable, primary := false, pt := 20) -> Button:
	var btn := Button.new()
	btn.text = caption
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_override("font", FONT)
	btn.add_theme_font_size_override("font_size", pt)
	btn.add_theme_stylebox_override("normal", flat(GOLD) if primary else flat(Color("192026dd"), LINE))
	btn.add_theme_stylebox_override("hover", flat(Color("ffcc79")) if primary else flat(Color("303d45"), SEA))
	btn.add_theme_stylebox_override("pressed", flat(Color("d79331")) if primary else flat(Color("26323a"), GOLD))
	btn.add_theme_stylebox_override("focus", flat(Color.TRANSPARENT, PAPER))
	for key: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		btn.add_theme_color_override(key, INK if primary else PAPER)
	if action.is_valid():
		btn.pressed.connect(action)
	place(parent, btn, x, y, w, h)
	return btn


static func clear(parent: Node) -> void:
	for child: Node in parent.get_children():
		parent.remove_child(child)
		child.queue_free()
