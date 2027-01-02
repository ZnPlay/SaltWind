class_name SettingsPanel
extends Control

signal closed

var prefs: Preferences
var draft: Dictionary
var pending := ""
var page := 0
var hint: Label
var key_buttons := {}


func open(settings: Preferences) -> void:
	prefs = settings
	draft = prefs.data.duplicate(true)
	_build()


func _build() -> void:
	SwUI.clear(self)
	key_buttons.clear()
	pending = ""
	var backdrop := ColorRect.new()
	backdrop.color = Color("0b1014c7")
	SwUI.fill(self, backdrop)
	var card := SwUI.center(self, 924, 668)
	SwUI.box(card, 0, 0, 924, 668, SwUI.PANEL)
	SwUI.box(card, 0, 0, 924, 3, SwUI.GOLD)
	SwUI.text(card, "設定", 48, 28, 180, 52, 34)
	SwUI.text(card, "S E T T I N G S", 140, 37, 200, 42, 18, SwUI.MUTE, SwUI.NUM)
	for i in 3:
		SwUI.button(card, ["操作與畫面", "按鍵配置", "開鏡與歪頭"][i], 48 + 183 * i, 99, 175, 45, _tab.bind(i), page == i, 18)
	SwUI.box(card, 48, 159, 828, 1, SwUI.LINE)
	if page == 0:
		_slider(card, 177, "滑鼠靈敏度", "sensitivity", 0.02, 0.5, 0.005)
		_toggle(card, 239, "垂直視角", "invert_y", ["一般", "反轉"])
		_slider(card, 301, "主音量", "volume", 0.0, 1.0, 0.01)
		_toggle(card, 363, "螢幕模式", "fullscreen", ["視窗", "全螢幕"])
		SwUI.button(card, "自動", 220, 425, 88, 42, _scale_mode, draft.auto_scale, 17)
		if draft.auto_scale:
			var size_limit: Vector2i = Preferences.BUDGETS[draft.quality]
			var target := "%d × %d" % [size_limit.x, size_limit.y]
			var note := "依流暢度調整，介面維持原解析度" if draft.quality == Preferences.Quality.LOW else "介面維持原解析度"
			SwUI.text(card, "上限約  " + target + "    ·    " + note, 330, 425, 530, 42, 18, SwUI.PAPER)
			SwUI.text(card, "3D 解析度", 48, 425, 147, 42)
		else:
			_slider(card, 425, "3D 解析度", "scale", 0.5, 1.0, 0.05)
		_toggle(card, 487, "畫質", "quality", ["低   流暢", "中   均衡", "高   精細"])
	elif page == 2:
		_toggle(card, 188, "開鏡方式", "ads_hold", ["按一下切換", "按住開鏡"])
		_slider(card, 250, "開鏡靈敏度", "ads_scale", 0.2, 1.0, 0.01)
		_toggle(card, 312, "歪頭方式", "lean_hold", ["按一下切換", "按住歪頭"])
		SwUI.box(card, 48, 378, 828, 1, SwUI.LINE)
		var keys := "瞄準  %s        左歪頭  %s        右歪頭  %s" % [Preferences.key_name(draft.keys.focus),
			Preferences.key_name(draft.keys.lean_left), Preferences.key_name(draft.keys.lean_right)]
		SwUI.text(card, keys, 48, 394, 828, 42, 20, SwUI.GOLD)
		var lean_note := "按住歪頭鍵探身，放開回正。左右同時按住也會回正。" if draft.lean_hold \
			else "按一下歪頭鍵探身，再按同一鍵回正。按另一側可直接換邊。"
		SwUI.text(card, lean_note, 48, 441, 828, 38, 18)
		SwUI.text(card, "開鏡靈敏度以一般視角為基準。換彈、切換武器或操作目標時會退出開鏡。", 48, 483, 828, 38, 18, SwUI.MUTE)
	else:
		var i := 0
		for action: String in Preferences.ACTIONS:
			var x := 48 + 436 * (i / 10)
			var y := 168 + 37 * (i % 10)
			SwUI.text(card, Preferences.ACTIONS[action], x, y, 160, 33, 18)
			key_buttons[action] = SwUI.button(card, Preferences.key_name(draft.keys[action]),
				x + 169, y, 223, 33, _capture.bind(action), false, 17)
			i += 1
	hint = SwUI.text(card, "" if page != 1 else "點選欄位後輸入新鍵，Esc 取消。可在「開鏡與歪頭」設定操作方式。滾輪切換武器。", 48, 539, 828, 34, 16, SwUI.MUTE)
	if page == 0:
		var detail: String = [
			"簡化手套和人物，保留基本街景與固定光影。",
			"加細人物與手套，加入陽台、石材凹凸與近景陰影。",
			"細緻裝備、屋外木作、遠景陰影與 2× MSAA。",
		][draft.quality]
		hint.text = detail + ("關閉「自動」可自訂 3D 解析度。" if draft.auto_scale
			else "目前使用手動比例，若不流暢可切回「自動」。")
	SwUI.box(card, 48, 581, 828, 1, SwUI.LINE)
	SwUI.button(card, "恢復預設", 48, 598, 168, 46, _defaults, false, 18)
	SwUI.button(card, "取消", 540, 598, 152, 46, closed.emit, false, 18)
	SwUI.button(card, "套用設定", 704, 598, 172, 46, _save, true, 18)


func _scale_mode() -> void:
	draft.auto_scale = not draft.auto_scale
	_build()


func _tab(index: int) -> void:
	page = index
	_build()


func _slider(card: Control, y: int, caption: String, key: String, low: float, high: float, step: float) -> void:
	SwUI.text(card, caption, 48, y, 161 if key == "scale" else 225, 42)
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = step
	slider.value = draft[key]
	slider.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	slider.add_theme_stylebox_override("slider", SwUI.flat(Color("465056")))
	slider.add_theme_stylebox_override("grabber_area", SwUI.flat(SwUI.SEA))
	slider.add_theme_stylebox_override("grabber_area_highlight", SwUI.flat(SwUI.GOLD))
	SwUI.place(card, slider, 330, y + 2, 435, 38)
	var label := SwUI.text(card, "", 775, y, 100, 42, 22, SwUI.PAPER, SwUI.NUM, HORIZONTAL_ALIGNMENT_RIGHT)
	var update := func(value: float) -> void:
		draft[key] = value
		label.text = "%.3f" % value if key == "sensitivity" else "%d%%" % roundi(value * 100)
	slider.value_changed.connect(update)
	update.call(slider.value)


func _toggle(card: Control, y: int, caption: String, key: String, options: Array) -> void:
	SwUI.text(card, caption, 48, y, 220, 42)
	var step := 552 / options.size()
	for i in options.size():
		var change := func() -> void:
			if key == "quality":
				draft[key] = i
			else:
				draft[key] = (i == 1)
			_build()
		SwUI.button(card, options[i], 330 + i * step, y, step - 8, 42, change, int(draft[key]) == i, 18)


func _defaults() -> void:
	draft = Preferences.DEFAULTS.duplicate(true)
	draft.team = prefs.data.team
	draft.mode = prefs.data.mode
	draft.difficulty = prefs.data.difficulty
	draft.allies = prefs.data.allies
	draft.primary = prefs.data.primary
	_build()


func _save() -> void:
	prefs.data = draft
	prefs.apply(get_viewport())
	if prefs.save_file() != OK:
		hint.text = prefs.error_message
		return
	closed.emit()


func _capture(action: String) -> void:
	pending = action
	key_buttons[action].text = "等待輸入…"
	hint.text = "輸入新按鍵或滑鼠按鈕，Esc 可取消。"


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event.is_pressed() or event.is_echo():
		return
	var code := 0
	if event is InputEventKey:
		code = event.physical_keycode if event.physical_keycode else event.keycode
	elif event is InputEventMouseButton:
		code = -event.button_index
	else:
		return
	if pending.is_empty():
		if code == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			closed.emit()
		return
	get_viewport().set_input_as_handled()
	if code != KEY_ESCAPE:
		var owner_action: Variant = draft.keys.find_key(code)
		if not Preferences.valid_key(code):
			hint.text = "此按鍵無法使用，請換一個按鍵。"
			return
		if owner_action != null and owner_action != pending:
			hint.text = "此按鍵已用於「%s」，請換一個按鍵。" % Preferences.ACTIONS[owner_action]
			return
		draft.keys[pending] = code
	key_buttons[pending].text = Preferences.key_name(draft.keys[pending])
	pending = ""
	hint.text = "點選欄位後輸入新鍵，Esc 取消。也可用滾輪切換武器。"
