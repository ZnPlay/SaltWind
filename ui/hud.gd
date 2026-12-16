class_name GameHUD
extends Control

const SHADOW := Color("03151dcc")
const LIGHT := Color("fff6de")
var game: MatchController
var _map_rects: Array[Rect2i] = []
var _cached_zone := ""
var _zone_tick := -1
var _last_view := -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_PAUSABLE


func _process(_delta: float) -> void:
	queue_redraw()


func _label(caption: String, at: Vector2, px: int, color := LIGHT, font: Font = SwUI.FONT,
		center := true) -> void:
	if center:
		at.x -= font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x * 0.5
	draw_string(font, at + Vector2(1, 2), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, px, SHADOW)
	draw_string(font, at, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)


func _draw() -> void:
	if not is_instance_valid(game):
		return
	var mid := size * 0.5
	if game.phase == MatchController.Phase.LOADING:
		var art := FrontMenu.PAINTING
		var extent := art.get_size() * maxf(size.x / art.get_width(), size.y / art.get_height())
		draw_texture_rect(art, Rect2(mid - extent * 0.5, extent), false)
		draw_rect(Rect2(Vector2.ZERO, size), Color("051f29bf"))
		_label("W H I T E W E L L    M A R K E T", mid + Vector2(0, -60), 24, SwUI.GOLD, SwUI.NUM)
		_label("白井市集", mid + Vector2(0, 21), 58)
		draw_rect(Rect2(mid.x - 65, mid.y + 53, 130, 3), SwUI.GOLD)
		_label("正在載入對戰…", mid + Vector2(0, 107), 20)
		return
	var actor := game.player
	if game.rules:
		_top(mid.x)
		_map()
		_team_markers()
		_feed()
	if game.phase == MatchController.Phase.ROUND_END:
		_round_banner(mid)
	elif actor.hp > 0:
		_vitals(actor)
		_crosshair(mid)
		if game.hurt_ticks > 0:
			var flash := Color(0.98, 0.18, 0.10, 0.055 * game.hurt_ticks)
			draw_rect(Rect2(Vector2.ZERO, size), flash, false, 17)
		if game.credit_ticks > 0:
			draw_rect(Rect2(mid + Vector2(-105, 112), Vector2(210, 39)), SHADOW)
			_label("擊敗   " + game.last_credit, mid + Vector2(0, 139), 20, SwUI.GOLD)
	elif game.demolition:
		_spectate(mid)
	elif game.rules:
		var remaining: int = game.tdm.pending.get(0, game.tick) - game.tick
		draw_rect(Rect2(Vector2.ZERO, size), Color("08152657"))
		draw_rect(Rect2(mid + Vector2(-192, -75), Vector2(384, 148)), SHADOW)
		_label("已出局", mid + Vector2(0, -28), 28, SwUI.T)
		var source := "超出邊界" if game.last_out == "出界" else "遭 " + game.last_out + " 擊敗"
		_label(source, mid + Vector2(0, 7), 18)
		_label("%.1f 秒後重生" % (remaining / 60.0), mid + Vector2(0, 49), 22, SwUI.GOLD)
	if game.phase == MatchController.Phase.READY:
		_ready_count(mid)
	if game.demolition and game.phase != MatchController.Phase.ROUND_END:
		_objectives(mid)
	if game.benchmarking:
		draw_rect(Rect2(mid.x - 141, size.y - 59, 282, 34), SHADOW)
		_label(game.benchmark_status, Vector2(mid.x, size.y - 36), 16, SwUI.GOLD)
	if game.show_scores and game.rules:
		_scoreboard(mid)


func _ready_count(mid: Vector2) -> void:
	var at := mid + Vector2(0, -128)
	draw_circle(at, 44, SHADOW)
	draw_arc(at, 44, -PI / 2.0, -PI / 2.0 + TAU * game.ready_left / Tuning.READY_TICKS, 90, SwUI.GOLD, 3, true)
	_label(str(ceili(game.ready_left / 60.0)), at + Vector2(0, 18), 55, SwUI.PAPER, SwUI.NUM)
	draw_rect(Rect2(at + Vector2(-109, 54), Vector2(218, 38)), SHADOW)
	_label("準備開始  /  " + Tuning.TEAM_NAMES[game.team], at + Vector2(0, 81), 19)


func _vitals(actor: SaltActor) -> void:
	var left := Vector2(36, size.y - 99)
	var right := Vector2(size.x - 271, size.y - 99)
	draw_rect(Rect2(left, Vector2(235, 72)), SHADOW)
	draw_rect(Rect2(right, Vector2(235, 72)), SHADOW)
	var color := SwUI.CT if actor.team == Tuning.CT else SwUI.T
	if actor.hp <= 25:
		color = Color("ff8462")
	draw_rect(Rect2(left + Vector2(20, 23), Vector2(23, 7)), color)
	draw_rect(Rect2(left + Vector2(28, 15), Vector2(7, 23)), color)
	_label(str(actor.hp), left + Vector2(58, 43), 42, LIGHT, SwUI.NUM, false)
	_label("生命", left + Vector2(181, 36), 16, SwUI.MUTE, SwUI.FONT, false)
	for i in 4:
		draw_rect(Rect2(left + Vector2(19 + 50 * i, 53), Vector2(47, 6)), color if actor.hp > i * 25 else SwUI.LINE)
	_label("脈衝能量", right + Vector2(20, 35), 16, SwUI.MUTE, SwUI.FONT, false)
	_label("%02d" % actor.energy, right + Vector2(147, 42), 40, LIGHT, SwUI.NUM)
	_label("/ %d" % Tuning.CAPACITY, right + Vector2(199, 39), 24, SwUI.MUTE, SwUI.NUM)
	for i in Tuning.CAPACITY:
		draw_rect(Rect2(right + Vector2(19 + i * 10, 52), Vector2(7, 8)),
			SwUI.GOLD if i < actor.energy else SwUI.LINE)
	var message := ""
	if actor.charging:
		message = "補充能量中"
		var bar := Rect2(size * 0.5 + Vector2(-70, 84), Vector2(140, 4))
		draw_rect(bar, SHADOW)
		bar.size.x *= 1.0 - float(actor.charging) / Tuning.CHARGE
		draw_rect(bar, SwUI.GOLD)
	elif actor.energy == 0:
		message = "[ %s ]   補充能量" % Preferences.key_name(game.prefs.data.keys.charge)
	elif actor.protection:
		message = "重生保護  %.1f" % (actor.protection / 60.0)
	if message:
		draw_rect(Rect2(size * 0.5 + Vector2(-94, 44), Vector2(188, 35)), SHADOW)
		_label(message, size * 0.5 + Vector2(0, 68), 16, SwUI.GOLD)


func _crosshair(mid: Vector2) -> void:
	var aim := game.controls.aim
	var tint := SwUI.CT if game.team == Tuning.CT else SwUI.T
	for i in 4:
		var d := Vector2.from_angle(PI * 0.5 * i)
		var gap := lerpf(5.0 + game.player.cooldown * 0.33, 20.0, aim)
		var length := lerpf(8.0, 16.0, aim)
		draw_line(mid + d * (gap - 1), mid + d * (gap + length + 1), SHADOW, 3.5)
		draw_line(mid + d * gap, mid + d * (gap + length), Color.WHITE.lerp(tint, aim), 1.75)
		if aim >= 0.95:
			for r in [49, 67, 85]:
				draw_line(mid + d * r - d.orthogonal() * 3, mid + d * r + d.orthogonal() * 3, SHADOW, 2.0)
		if game.hit_ticks:
			var diagonal := d.rotated(PI * 0.25)
			var tone := SwUI.T if game.last_hit_was_out else Color.WHITE
			draw_line(mid + diagonal * 11, mid + diagonal * 21, SHADOW, 5.0, true)
			draw_line(mid + diagonal * 11, mid + diagonal * 21, tone, 3.0, true)
	draw_circle(mid, 2.4 + aim, SHADOW)
	draw_circle(mid, 1.25 + aim * 0.5, Color.WHITE.lerp(tint.lightened(0.6), aim))


func _top(x: float) -> void:
	draw_rect(Rect2(x - 182, 20, 364, 61), SHADOW)
	for side in 2:
		var team_color := SwUI.CT if side == 0 else SwUI.T
		var left := x - 182 if side == 0 else x + 67
		draw_rect(Rect2(left, 20, 115, 61), Color(team_color, 0.16))
		draw_rect(Rect2(left, 20, 115, 4), team_color)
		_label(Tuning.TEAM_CODES[side], Vector2(left + (24 if side == 0 else 91), 60), 22, team_color, SwUI.NUM)
		_label(str(game.rules.score[side]), Vector2(left + (76 if side == 0 else 39), 68), 49, LIGHT, SwUI.NUM)
	var round_over := game.phase == MatchController.Phase.ROUND_END
	if round_over:
		_label("回合結束", Vector2(x, 59), 23, LIGHT)
	else:
		_label(game.clock_text(), Vector2(x, 64), 40, SwUI.T if game.time_left() < 30 else LIGHT, SwUI.NUM)
	if game.demolition:
		var rules := game.demolition
		var caption := "第 %d 回合   /   %s" % [rules.round_id, _objective_caption()]
		draw_rect(Rect2(x - 182, 81, 364, 34), SHADOW)
		_label(caption, Vector2(x, 105), 17, SwUI.GOLD if rules.site >= 0 and not round_over else LIGHT)
		for side in 2:
			for i in 5:
				var at := Vector2(x + (-168 if side == 0 else 77) + i * 19, 72)
				draw_rect(Rect2(at, Vector2(15, 4)), _color(side) if i < rules.remaining[side] else SwUI.LINE)
		return
	draw_rect(Rect2(x - 124, 81, 248, 31), SHADOW)
	_label("團隊死鬥     /     先得 %d 分" % Tuning.SCORE_LIMIT, Vector2(x, 103), 16)


func _map() -> void:
	var layout := game.market.layout
	if _map_rects.is_empty():
		_map_rects = layout.rectangles()
	var corner := Vector2(37, 30)
	var k := 1.88
	draw_rect(Rect2(corner - Vector2(8, 6), Vector2(227, 191)), SHADOW)
	for rect in _map_rects:
		draw_rect(Rect2(corner + Vector2(rect.position) * k, Vector2(rect.size) * k), Color("628184"))
	if game.demolition:
		for i in 2:
			var center := layout.zone_center(i)
			var spot := corner + Vector2(center.x, center.z) * k
			var color := _zone_color(i)
			draw_circle(spot, 10.5, SwUI.INK, true, -1, true)
			draw_arc(spot, 10.5, 0, TAU, 28, color, 2.0, true)
			_label(layout.source.zones[i], spot + Vector2(0, 6), 16, color, SwUI.NUM)
	for unit in game.actors:
		if unit.hp == 0 or unit.team != game.team:
			continue
		var pos := corner + Vector2(unit.position.x, unit.position.z) * k
		if unit == game.view_actor():
			var yaw := game.controls.command.yaw if unit == game.player else unit.yaw
			var ahead := Vector2(-sin(yaw), -cos(yaw))
			var right := ahead.orthogonal()
			draw_colored_polygon(PackedVector2Array([pos + ahead * 9, pos - ahead * 6 + right * 6,
				pos - ahead * 3, pos - ahead * 6 - right * 6]), SwUI.GOLD)
		else:
			draw_circle(pos, 4.8, SwUI.INK, true, -1, true)
			draw_circle(pos, 3.4, _color(unit.team), true, -1, true)
	if _cached_zone.is_empty() or game.tick - _zone_tick >= 6 or _last_view != game.watching:
		_last_view = game.watching
		_cached_zone = layout.location(game.view_actor().position)
		if game.demolition and game.player.hp == 0 and game.watching == -1 and game.demolition.site >= 0:
			_cached_zone = MarketLayout.LABELS[layout.source.zones[game.demolition.site]]
		_zone_tick = game.tick
	draw_rect(Rect2(corner.x - 8, corner.y + 149, 227, 1), SwUI.LINE)
	_label(_cached_zone, corner + Vector2(7, 173), 17, LIGHT, SwUI.FONT, false)
	_label(Tuning.TEAM_CODES[game.team], corner + Vector2(195, 174), 22, _color(game.team), SwUI.NUM)


func _team_markers() -> void:
	if not game.camera or game.show_scores:
		return
	for unit in game.actors:
		if unit.hp <= 0 or unit.team != game.team or unit == game.view_actor():
			continue
		var origin := unit.get_global_transform_interpolated().origin
		var world := origin + Vector3.UP * (1.44 if unit.crouched else 2.12)
		if game.camera.is_position_behind(world):
			continue
		var p := game.camera.unproject_position(world)
		if not Rect2(Vector2.ZERO, size).has_point(p) or p.distance_to(size * 0.5) < 28.0:
			continue
		var points := PackedVector2Array([p + Vector2(-7, -4), p + Vector2(0, 2), p + Vector2(7, -4)])
		draw_polyline(points, SHADOW, 7, true)
		draw_polyline(points, _color(unit.team), 3.5, true)


func _feed() -> void:
	var i := 0
	for event in game.feed:
		var source: int = event.source
		var victim: SaltActor = game.actors[event.victim]
		var pos := Vector2(size.x - 263, 28 + i * 36)
		draw_rect(Rect2(pos, Vector2(235, 32)), SHADOW)
		if source >= 0:
			var credited := game.actors[source]
			_label(credited.callsign, pos + Vector2(48, 22), 16, _color(credited.team))
			_label("擊敗", pos + Vector2(117, 22), 14, SwUI.MUTE)
		else:
			_label("出界", pos + Vector2(83, 22), 16, SwUI.MUTE)
		_label(victim.callsign, pos + Vector2(186, 22), 16, _color(victim.team))
		i += 1


func _scoreboard(mid: Vector2) -> void:
	var corner := mid - Vector2(505, 214)
	draw_rect(Rect2(corner, Vector2(1010, 428)), SwUI.PANEL)
	_label("白井市集     /     " + Tuning.MODES[game.prefs.data.mode] + "    /    " + Tuning.LEVELS[game.prefs.data.difficulty], corner + Vector2(505, 49), 25)
	for side in 2:
		var base := corner + Vector2(32 + side * 484, 80)
		draw_rect(Rect2(base, Vector2(462, 3)), _color(side))
		_label(Tuning.TEAM_NAMES[side], base + Vector2(70, 41), 21, _color(side))
		_label("擊敗", base + Vector2(246, 41), 16, SwUI.MUTE)
		_label("出局", base + Vector2(317, 41), 16, SwUI.MUTE)
		_label("狀態", base + Vector2(404, 41), 16, SwUI.MUTE)
		var y := 59
		for actor in game.actors:
			if actor.team != side:
				continue
			var id := actor.actor_id
			var selected := actor == game.player
			var origin := base + Vector2(0, y)
			draw_rect(Rect2(origin, Vector2(462, 47)), Color(_color(side), 0.2 if selected else 0.065))
			_label(actor.callsign if selected else actor.callsign + "   ·   Bot", origin + Vector2(19, 31), 17,
				SwUI.GOLD if selected else LIGHT, SwUI.FONT, false)
			_label(str(game.rules.eliminations[id]), origin + Vector2(246, 33), 25, LIGHT, SwUI.NUM)
			_label(str(game.rules.deaths[id]), origin + Vector2(317, 33), 25, LIGHT, SwUI.NUM)
			var status := "已出局" if game.demolition else "重生中"
			_label(status if actor.hp == 0 else "在場", origin + Vector2(404, 31), 16, SwUI.MUTE)
			y += 51


func _color(side: int) -> Color:
	return SwUI.CT if side == Tuning.CT else SwUI.T


func _objective_caption() -> String:
	if game.phase == MatchController.Phase.ROUND_END:
		return game.demolition.reason_text()
	var site := game.demolition.site
	if site < 0:
		return "在 A 或 B 啟動目標" if game.team == Tuning.T else "守住 A 與 B"
	var label: String = game.market.layout.source.zones[site]
	return label + " 已啟動  ·  " + ("保護目標" if game.team == Tuning.T else "前往解除")


func _zone_color(index: int) -> Color:
	if index == game.demolition.site and game.phase != MatchController.Phase.ROUND_END:
		return SwUI.GOLD
	if game.demolition.site >= 0:
		return Color("748e93")
	return SwUI.SEA if index == 0 else Color("ffa573")


func _objectives(mid: Vector2) -> void:
	var rules := game.demolition
	var layout := game.market.layout
	if game.camera and not game.show_scores:
		for index in 2:
			if rules.site >= 0 and rules.site != index:
				continue
			var origin := layout.zone_center(index)
			var distance := game.camera.global_position.distance_to(origin)
			var world := origin + Vector3.UP * 2.85
			if distance < 4.5 or game.camera.is_position_behind(world):
				continue
			var pos := game.camera.unproject_position(world)
			if not Rect2(33, 125, size.x - 66, size.y - 240).has_point(pos):
				continue
			if pos.distance_squared_to(mid) < 85.0 * 85.0:
				pos.y = mid.y - 87
			var color := _zone_color(index)
			draw_circle(pos, 18, SHADOW, true, -1, true)
			draw_arc(pos, 17, 0, TAU, 36, color, 2, true)
			_label(layout.source.zones[index], pos + Vector2(0, 8), 24, color, SwUI.NUM)
			_label("%d m" % roundi(distance), pos + Vector2(0, 36), 17, LIGHT, SwUI.NUM)
	if game.phase != MatchController.Phase.PLAYING or game.player.hp <= 0 or game.player.charging > 0:
		return
	var zone := layout.zone_index(game.player.position)
	if not rules.eligible(game.team, zone):
		return
	var key := Preferences.key_name(game.prefs.data.keys.use)
	var verb := "啟動" if rules.site == -1 else "解除"
	var label: String = layout.source.zones[zone]
	var progress := rules.progress[0]
	var detail := "停下並按住 %s   ·   %s %s" % [key, verb, label]
	if progress > 0:
		detail = "%s %s 中    %.1f 秒" % [verb, label, (rules.duration() - progress) / float(Tuning.HZ)]
	var at := Vector2(mid.x, size.y - 126)
	draw_rect(Rect2(at - Vector2(163, 30), Vector2(326, 63)), SHADOW)
	_label(detail, at + Vector2(0, 3), 18, LIGHT)
	draw_rect(Rect2(at + Vector2(-142, 14), Vector2(284, 5)), SwUI.LINE)
	draw_rect(Rect2(at + Vector2(-142, 14), Vector2(284.0 * progress / rules.duration(), 5)), SwUI.GOLD)


func _spectate(mid: Vector2) -> void:
	var at := Vector2(mid.x, size.y - 82)
	draw_rect(Rect2(at - Vector2(215, 41), Vector2(430, 82)), SHADOW)
	if game.watching >= 0:
		var ally := game.view_actor()
		_label("觀戰中    /    %s      %d HP" % [ally.callsign, ally.hp], at + Vector2(0, -7), 20, _color(ally.team))
		_label("←    切換隊友    →", at + Vector2(0, 23), 17)
	else:
		_label("目標區觀戰", at + Vector2(0, -7), 21, SwUI.GOLD)
		_label("隊友已全數出局，等待回合結束", at + Vector2(0, 23), 16)


func _round_banner(mid: Vector2) -> void:
	var rules := game.demolition
	draw_rect(Rect2(mid - Vector2(245, 93), Vector2(490, 186)), SwUI.PANEL)
	draw_rect(Rect2(mid - Vector2(245, 93), Vector2(490, 4)), _color(rules.winner))
	_label("第 %d 回合   /   %s獲勝" % [rules.round_id, Tuning.TEAM_NAMES[rules.winner]],
		mid + Vector2(0, -30), 30, _color(rules.winner))
	_label(rules.reason_text(), mid + Vector2(0, 11), 22)
	var next := "查看結算" if rules.match_over() else "下一回合"
	_label("%d 秒後%s" % [ceili(game.round_left / 60.0), next], mid + Vector2(0, 59), 17, SwUI.MUTE)
