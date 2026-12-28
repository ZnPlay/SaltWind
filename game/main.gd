extends Node

var prefs := Preferences.new()
var layer: CanvasLayer
var menu: FrontMenu
var settings: SettingsPanel
var arena: MatchController
var hud: GameHUD
var pause_panel: Control
var results: ResultsPanel
var serial := 0
var _transitioning := false
var _quitting := false
var _benchmark: BenchmarkRun


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().auto_accept_quit = false
	get_window().min_size = Vector2i(960, 540)
	var options := OS.get_cmdline_user_args()
	prefs.transient = OS.get_cmdline_args().has("--script") or options.has("--benchmark")
	prefs.load_file()
	if options.has("--benchmark"):
		_benchmark = BenchmarkRun.new()
		add_child(_benchmark)
		var error := _benchmark.configure(options, prefs)
		if error:
			printerr("BENCHMARK ", error)
			get_tree().quit(2)
			return
		_benchmark.finished.connect(_quit)
	prefs.apply(get_viewport(), not prefs.transient)
	get_window().size_changed.connect(prefs.apply_scale.bind(get_viewport()))
	layer = CanvasLayer.new()
	add_child(layer)
	show_menu()
	if _benchmark:
		await RenderingServer.frame_post_draw
		_benchmark.menu_us = Time.get_ticks_usec()
		_start_benchmark.call_deferred()


func _start_benchmark() -> void:
	if _quitting:
		return
	_benchmark.start_us = Time.get_ticks_usec()
	start_match(Tuning.CT, false, _benchmark.seed_value)
	_benchmark.watch(arena)


func _discard_session() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Input.use_accumulated_input = true
	Preferences.release_inputs()
	if is_instance_valid(arena):
		remove_child(arena)
		arena.queue_free()
		arena = null
	SwUI.clear(layer)
	menu = null
	hud = null
	settings = null
	pause_panel = null
	results = null


# Static screens can skip redraws between input events. Capture and
# benchmarking scripts always need frame_post_draw, even with a frozen UI.
func _static_screen() -> void:
	OS.low_processor_usage_mode = not prefs.transient


func show_menu(setup := false) -> void:
	_static_screen()
	_discard_session()
	menu = FrontMenu.new()
	SwUI.fill(layer, menu)
	menu.options.connect(show_settings)
	menu.play.connect(start_match)
	menu.open(prefs, setup)


func show_settings() -> void:
	if settings:
		return
	settings = SettingsPanel.new()
	SwUI.fill(layer, settings)
	settings.closed.connect(_close_settings)
	settings.open(prefs)


func _close_settings() -> void:
	layer.remove_child(settings)
	settings.queue_free()
	settings = null
	if arena:
		arena.apply_quality(prefs.data.quality)


func start_match(team: int, practice := false, game_seed := -1) -> void:
	if _transitioning:
		return
	_transitioning = true
	OS.low_processor_usage_mode = false
	_discard_session()
	serial += 1
	arena = MatchController.new()
	arena.practice = practice
	arena.benchmarking = _benchmark != null
	arena.seed_value = Time.get_ticks_usec() if game_seed < 0 else game_seed
	arena.ended.connect(_show_results)
	arena.load_failed.connect(_load_error.bind(serial))
	arena.setup(prefs, team, serial)
	add_child(arena)
	hud = GameHUD.new()
	hud.game = arena
	SwUI.fill(layer, hud)
	_capture()
	_transitioning = false


func _show_results(session: int) -> void:
	if results or not arena or serial != session:
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Input.use_accumulated_input = true
	hud.visible = false
	results = ResultsPanel.new()
	SwUI.fill(layer, results)
	results.replay.connect(start_match.bind(arena.team))
	results.setup.connect(show_menu.bind(true))
	results.home.connect(show_menu)
	results.open(arena)
	_static_screen()


func _load_error(reason: String, session: int) -> void:
	if arena and serial == session:
		if _benchmark:
			printerr(reason)
			_quit(4)
			return
		show_menu()
		menu.error.text = reason


func _capture() -> void:
	arena.clear_input()
	Input.use_accumulated_input = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func pause_game() -> void:
	if not arena or get_tree().paused or arena.phase == MatchController.Phase.RESULTS:
		return
	get_tree().paused = true
	_static_screen()
	arena.clear_input()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	pause_panel = Control.new()
	SwUI.fill(layer, pause_panel)
	var overlay := ColorRect.new()
	overlay.color = Color("0b1017ac")
	SwUI.fill(pause_panel, overlay)
	var card := SwUI.center(pause_panel, 408, 450)
	SwUI.box(card, 0, 0, 408, 450, SwUI.PANEL)
	SwUI.box(card, 0, 0, 408, 3, SwUI.GOLD)
	SwUI.logo(card, 105, 43, 44)
	SwUI.text(card, "暫停對戰", 159, 38, 146, 55, 32, SwUI.PAPER, SwUI.FONT, HORIZONTAL_ALIGNMENT_CENTER)
	SwUI.text(card, "P A U S E D", 0, 91, 408, 24, 17, SwUI.GOLD, SwUI.NUM, HORIZONTAL_ALIGNMENT_CENTER)
	SwUI.button(card, "繼續", 45, 149, 318, 57, resume_game, true)
	SwUI.button(card, "設定", 45, 216, 318, 54, show_settings)
	SwUI.button(card, "重新開始", 45, 280, 318, 54, start_match.bind(arena.team, arena.practice))
	SwUI.button(card, "回首頁", 45, 344, 318, 54, show_menu)


func resume_game() -> void:
	if not pause_panel or settings:
		return
	OS.low_processor_usage_mode = false
	layer.remove_child(pause_panel)
	pause_panel.queue_free()
	pause_panel = null
	_capture()
	get_tree().paused = false


func _unhandled_input(event: InputEvent) -> void:
	if _benchmark:
		if event.is_action_pressed("ui_cancel"):
			_quit(130)
		return
	if settings:
		return
	if event.is_action_pressed("ui_cancel"):
		if menu and menu.setting_up:
			menu.show_home()
		elif arena:
			pause_game()
		get_viewport().set_input_as_handled()
	elif arena and not get_tree().paused:
		arena.handle(event)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree():
		_quit(130 if _benchmark else 0)
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		if is_inside_tree() and arena:
			if _benchmark:
				printerr("Benchmark lost focus. Run again with the window active.")
				_quit(130)
			else:
				pause_game()


func _quit(code: int) -> void:
	if _quitting:
		return
	_quitting = true
	if _benchmark:
		_benchmark.stop()
	_transitioning = true
	if arena:
		_discard_session()
		# Let the audio thread finish mixing its last buffers before shutdown.
		var until := Time.get_ticks_msec() + 120
		while Time.get_ticks_msec() < until:
			await get_tree().process_frame
	get_tree().quit(code)


func _exit_tree() -> void:
	OS.low_processor_usage_mode = false
	Input.use_accumulated_input = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
