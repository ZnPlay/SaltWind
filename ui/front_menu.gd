class_name FrontMenu
extends Control

signal play(team: int)
signal options

const COVER := "res://assets/ui/whitewell.jpg"
var prefs: Preferences
var page: Control
var setting_up := false
var side := 0
var mode := Tuning.TDM
var difficulty := Tuning.MEDIUM
var allies := true
var primary := Weapons.Kind.RIFLE
var start_button: Button
var error: Label


func open(settings: Preferences, setup: bool = false) -> void:
	prefs = settings
	var scene := TextureRect.new()
	scene.texture = load(COVER)
	scene.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scene.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	SwUI.fill(self, scene)
	_fade(Vector2.RIGHT, Color("090d13f3"), Color("090d1300"), 0.49)
	_fade(Vector2.UP, Color("0a0e13d1"), Color("0a0e1300"), 0.23)
	page = SwUI.center(self, 1440, 810)
	side = int(prefs.data.team)
	mode = prefs.data.mode
	difficulty = prefs.data.difficulty
	allies = prefs.data.allies
	primary = prefs.data.primary as Weapons.Kind
	if setup:
		show_setup()
	else:
		show_home()


func _fade(direction: Vector2, first: Color, last: Color, extent: float) -> void:
	var gradient := GradientTexture2D.new()
	gradient.gradient = Gradient.new()
	gradient.gradient.colors = PackedColorArray([first, last])
	gradient.fill_from = Vector2.DOWN if direction == Vector2.UP else Vector2.ZERO
	gradient.fill_to = gradient.fill_from + direction * extent
	gradient.width = 512 if direction.x else 2
	gradient.height = 512 if direction.y else 2
	var overlay := TextureRect.new()
	overlay.texture = gradient
	overlay.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SwUI.fill(self, overlay)


func show_home() -> void:
	SwUI.clear(page)
	setting_up = false
	var logo := TextureRect.new()
	logo.texture = preload("res://assets/ui/icon.svg")
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SwUI.place(page, logo, 76, 128, 80, 80)
	SwUI.text(page, "鹽風", 166, 118, 210, 98, 67, SwUI.PAPER, SwUI.TITLE)
	SwUI.text(page, "SALTWIND", 74, 192, 500, 148, 116, SwUI.PAPER, SwUI.NUM)
	SwUI.box(page, 80, 349, 61, 4, SwUI.GOLD)
	var begin := SwUI.button(page, "開始對戰", 79, 410, 298, 66, show_setup, true, 24)
	MenuGlyph.add(begin, MenuGlyph.Kind.START, 25, 19, 28, SwUI.INK)
	var settings := SwUI.button(page, "設定", 79, 489, 298, 60, options.emit, false, 22)
	MenuGlyph.add(settings, MenuGlyph.Kind.OPTIONS, 26, 17, 26, SwUI.PAPER)
	var leave := SwUI.button(page, "離開", 79, 561, 298, 60, get_tree().quit.bind(0), false, 22)
	MenuGlyph.add(leave, MenuGlyph.Kind.EXIT, 26, 17, 26, SwUI.PAPER)
	SwUI.text(page, "v%s    /    離線單機" % ProjectSettings.get_setting("application/config/version"),
		79, 732, 320, 28, 15, SwUI.MUTE)
	MenuGlyph.add(page, MenuGlyph.Kind.LOCATION, 1137, 718, 31, SwUI.GOLD)
	SwUI.text(page, "白井市集", 1183, 701, 230, 42, 25)
	SwUI.text(page, "W H I T E W E L L    M A R K E T", 1184, 742, 230, 22, 15, SwUI.GOLD, SwUI.NUM)
	error = SwUI.text(page, prefs.error_message, 76, 655, 640, 48, 17, SwUI.GOLD)


func show_setup() -> void:
	SwUI.clear(page)
	setting_up = true
	SwUI.box(page, 66, 29, 538, 752, SwUI.PANEL)
	SwUI.box(page, 66, 29, 538, 3, SwUI.GOLD)
	SwUI.text(page, "對戰設定", 108, 51, 300, 58, 36)
	SwUI.text(page, "5  vs  5" if allies else "1  vs  5", 405, 54, 154, 55, 32, SwUI.GOLD, SwUI.NUM, HORIZONTAL_ALIGNMENT_RIGHT)
	SwUI.box(page, 108, 120, 454, 1, SwUI.LINE)
	SwUI.text(page, "模式", 108, 128, 200, 32, 18, SwUI.MUTE)
	for index in 2:
		SwUI.button(page, Tuning.MODES[index], 108 + 233 * index, 164, 221, 46,
			_mode.bind(index), mode == index, 20)
	SwUI.text(page, "陣營", 108, 221, 200, 32, 18, SwUI.MUTE)
	for i in 2:
		var active := side == i
		var btn := SwUI.button(page, ["    反恐方  CT", "    恐怖方  T"][i], 108 + 233 * i,
			258, 221, 52, _choose.bind(i), active)
		var tint := SwUI.CT if i == 0 else SwUI.T
		if active:
			btn.add_theme_stylebox_override("normal", SwUI.flat(tint))
			btn.add_theme_stylebox_override("hover", SwUI.flat(tint.lightened(0.16)))
		MenuGlyph.add(btn, MenuGlyph.Kind.CT if i == 0 else MenuGlyph.Kind.T, 19, 11, 30, SwUI.INK if active else tint)
	SwUI.text(page, "AI 難度", 108, 319, 200, 32, 18, SwUI.MUTE)
	var style: String = ["反應較慢", "槍法穩定", "分路包抄", "預判與增援"][difficulty]
	SwUI.text(page, style + ("   ·   雙方 AI 同級" if allies else "   ·   單人挑戰"), 242, 319, 320, 32, 15, SwUI.MUTE, SwUI.FONT, HORIZONTAL_ALIGNMENT_RIGHT)
	for index in 4:
		SwUI.button(page, Tuning.LEVELS[index], 108 + index * 116, 357, 106, 46,
			_difficulty.bind(index), difficulty == index, 18)
	SwUI.text(page, "主武器", 108, 413, 150, 32, 18, SwUI.MUTE)
	SwUI.text(page, "另配手槍與小刀", 300, 413, 262, 32, 15, SwUI.MUTE, SwUI.FONT, HORIZONTAL_ALIGNMENT_RIGHT)
	for i in 2:
		SwUI.button(page, "%s    %s" % [Weapons.CODES[i], Weapons.NAMES[i]], 108 + 233 * i, 451,
			221, 47, _equip.bind(i), primary == i, 18)
	var handling := "全自動  ·  30 發彈匣  ·  短點射，爆頭一擊制敵" if primary == Weapons.Kind.RIFLE else "栓動  ·  5 發彈匣  ·  %d× 狙擊鏡" % Weapons.SCOPE_ZOOM
	SwUI.text(page, handling, 108, 505, 454, 30, 16, SwUI.PAPER)
	SwUI.box(page, 108, 550, 454, 1, SwUI.LINE)
	MenuGlyph.add(page, MenuGlyph.Kind.LOCATION, 108, 570, 24, SwUI.GOLD)
	SwUI.text(page, "白井市集", 143, 561, 203, 40, 22, SwUI.GOLD)
	SwUI.button(page, "AI 隊友　開" if allies else "AI 隊友　關", 365, 559, 197, 42,
		_toggle_allies, allies, 17)
	var goal := "先得 50 分獲勝。8 分鐘到時，比較雙方得分。"
	var detail := "出局後 3 秒重生，重生保護持續 1.5 秒。"
	if mode == Tuning.DEMOLITION:
		goal = "先贏 5 回合。每回合一命，倒數 105 秒。"
		detail = "T 圈內原地安裝，CT 在 35 秒內靠近裝置解除。"
	SwUI.text(page, goal, 108, 606, 460, 32, 17)
	SwUI.text(page, detail, 108, 638, 460, 32, 17, SwUI.MUTE)
	SwUI.button(page, "返回", 108, 691, 140, 62, show_home)
	start_button = SwUI.button(page, "開始", 262, 691, 300, 62, _start, true, 23)
	error = SwUI.text(page, "", 108, 661, 460, 34, 16, SwUI.GOLD)


func _mode(index: int) -> void:
	mode = index
	show_setup()


func _toggle_allies() -> void:
	allies = not allies
	show_setup()


func _difficulty(index: int) -> void:
	difficulty = index
	show_setup()


func _equip(index: int) -> void:
	primary = index as Weapons.Kind
	show_setup()


func _choose(team: int) -> void:
	side = team
	show_setup()


func _start() -> void:
	prefs.data.team = side
	prefs.data.mode = mode
	prefs.data.difficulty = difficulty
	prefs.data.allies = allies
	prefs.data.primary = primary
	prefs.save_file()
	start_button.disabled = true
	play.emit(side)
