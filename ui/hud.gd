class_name GameHUD
extends Control

const SHADOW := Color("0b1016b9")
const LIGHT := Color("f6f6f2")
# Rasterize recurring HUD symbols once per display scale, including Retina.
const DOT := """<svg xmlns="http://www.w3.org/2000/svg" width="12" height="12" viewBox="0 0 12 12">
<circle cx="6" cy="6" r="4.8" fill="#%s"/>
<circle cx="6" cy="6" r="3.4" fill="#%s"/></svg>"""
const CHEVRON := """<svg xmlns="http://www.w3.org/2000/svg" width="20" height="14" viewBox="0 0 20 14">
<path d="M4 4L10 8L16 4" fill="none" stroke="#%s" stroke-opacity="0.725" stroke-width="6"/>
<path d="M4 4L10 8L16 4" fill="none" stroke="#%s" stroke-width="3"/></svg>"""
const SITE_MAP := """<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24">
<circle cx="12" cy="12" r="10" fill="#%s" stroke="#%s" stroke-width="1.5"/></svg>"""
const SITE_WORLD := """<svg xmlns="http://www.w3.org/2000/svg" width="32" height="32" viewBox="0 0 32 32">
<circle cx="16" cy="16" r="15" fill="#%s" fill-opacity="0.725"/>
<circle cx="16" cy="16" r="14" fill="none" stroke="#%s" stroke-width="1.8"/></svg>"""
const SITE_B := Color("ffa573")
const INACTIVE := Color("748e93")
var game: MatchController
var _optic := Control.new()
var _map_icons: Dictionary[Color, DPITexture] = {}
var _world_icons: Dictionary[Color, DPITexture] = {}
var _ally_dot: DPITexture
var _ally_arrow: DPITexture
var _loading_image: Texture2D
var _map_surface: ImageTexture
var _cached_zone := ""
var _zone_font_size := 16
var _zone_tick := -1
var _last_view := -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_PAUSABLE
	# Read the camera pose for this frame before switching the scope mask.
	process_priority = game.process_priority + 1
	# Keep the scope's fixed rings and tick marks behind the live HUD.
	# CanvasItem reuses them until the scope is shown again or resized.
	_optic.hide()
	_optic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_optic.show_behind_parent = true
	_optic.draw.connect(_scope)
	SwUI.fill(self, _optic)
	var color := _color(game.team).to_html(false)
	_ally_dot = DPITexture.create_from_string(DOT % [SwUI.INK.to_html(false), color])
	_ally_arrow = DPITexture.create_from_string(CHEVRON % [SHADOW.to_html(false), color])
	if not game.practice and game.prefs.data.mode == Tuning.DEMOLITION:
		for tone: Color in [SwUI.SEA, SITE_B, SwUI.GOLD, INACTIVE]:
			var ink := tone.to_html(false)
			_map_icons[tone] = DPITexture.create_from_string(SITE_MAP % [SwUI.INK.to_html(false), ink])
			_world_icons[tone] = DPITexture.create_from_string(SITE_WORLD % [SHADOW.to_html(false), ink])


func _process(_delta: float) -> void:
	_optic.visible = is_instance_valid(game) and game.phase != MatchController.Phase.LOADING \
		and game.player.hp > 0 and game.player.weapon.kind == Weapons.Kind.SNIPER and game.controls.aim >= Weapons.SCOPE_ENTER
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
		if not _loading_image:
			_loading_image = load(FrontMenu.COVER)
		var art := _loading_image
		var extent := art.get_size() * maxf(size.x / art.get_width(), size.y / art.get_height())
		draw_texture_rect(art, Rect2(mid - extent * 0.5, extent), false)
		draw_rect(Rect2(Vector2.ZERO, size), Color("0e141ab5"))
		draw_texture_rect(SwUI.LOGO, Rect2(mid + Vector2(-40, -194), Vector2(80, 80)), false)
		_label("W H I T E W E L L    M A R K E T", mid + Vector2(0, -60), 24, SwUI.GOLD, SwUI.NUM)
		_label("白井市集", mid + Vector2(0, 21), 58)
		draw_rect(Rect2(mid.x - 65, mid.y + 53, 130, 3), SwUI.GOLD)
		_label("正在載入對戰…", mid + Vector2(0, 107), 20)
		return
	_loading_image = null
	var actor := game.player
	if game.rules:
		_top(mid.x)
		if not game.blast_position.is_finite():
			_map()
			_team_markers()
		_feed()
	if game.phase == MatchController.Phase.ROUND_END:
		_round_banner(mid)
	elif actor.hp > 0:
		_vitals(actor)
		if not actor.sprinting and game.drops.progress == 0 and (not game.rounds or game.rounds.progress[0] == 0):
			_crosshair(mid)
		if game.phase == MatchController.Phase.PLAYING:
			_pickup(mid)
		if game.hurt_ticks > 0:
			var flash := Color(0.98, 0.18, 0.10, 0.032 * game.hurt_ticks)
			draw_rect(Rect2(Vector2.ZERO, size), flash, false, 12)
			var from := angle_difference(game.hurt_yaw, game.controls.command.yaw) - PI * 0.5
			draw_arc(mid, 122, from - 0.34, from + 0.34, 22, SHADOW, 8.0, true)
			draw_arc(mid, 122, from - 0.33, from + 0.33, 22, flash, 6.0, true)
		if game.credit_ticks > 0:
			draw_rect(Rect2(mid + Vector2(-105, 112), Vector2(210, 39)), SHADOW)
			_label(("爆頭   " if game.headshot_credit else "擊敗   ") + game.last_credit, mid + Vector2(0, 139), 20, SwUI.GOLD)
	elif game.rounds:
		_spectate(mid)
	elif game.rules:
		var remaining: int = game.tdm.pending.get(0, game.tick) - game.tick
		draw_rect(Rect2(Vector2.ZERO, size), Color("08152657"))
		draw_rect(Rect2(mid + Vector2(-192, -75), Vector2(384, 148)), SHADOW)
		_label("已出局", mid + Vector2(0, -28), 28, SwUI.T)
		var how := " 爆頭" if game.headshot_out else " 擊敗"
		var source := "超出邊界" if game.last_out == "出界" else "遭 " + game.last_out + how
		_label(source, mid + Vector2(0, 7), 18)
		_label("%.1f 秒後重生" % (remaining / 60.0), mid + Vector2(0, 49), 22, SwUI.GOLD)
	if game.phase == MatchController.Phase.READY:
		_ready_count(mid)
	if game.choosing_primary():
		_choose_weapon(mid + Vector2(0, 122 if actor.hp == 0 else 70))
	if game.demolition and game.phase != MatchController.Phase.ROUND_END:
		_objectives(mid)
	elif game.hostage and game.phase == MatchController.Phase.PLAYING:
		_rescue(mid)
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
	if game.hostage:
		var room := game.market.layout.location(game.hostage.captive)
		draw_rect(Rect2(at + Vector2(-160, 103), Vector2(320, 36)), SHADOW)
		_label("人質位置    /    " + room, at + Vector2(0, 128), 18, SwUI.GOLD)
		draw_rect(Rect2(at + Vector2(-160, 139), Vector2(320, 32)), SHADOW)
		_label("殺害人質的一方輸掉本回合", at + Vector2(0, 161), 16)
	elif game.demolition:
		var ids := game.market.layout.active_sites
		for i in 2:
			var spot := at + Vector2(-88 if i == 0 else 88, 121)
			var text: String = game.market.layout.source.zones[i] + "   " + MarketLayout.LABELS[ids[i]]
			draw_rect(Rect2(spot - Vector2(85, 18), Vector2(170, 36)), SHADOW)
			_label(text, spot + Vector2(0, 7), 18, _zone_color(i))


func _choose_weapon(mid: Vector2) -> void:
	_label("本局主武器" if game.player.hp > 0 else "重生主武器", mid + Vector2(0, -10), 18)
	for i in [Weapons.Kind.RIFLE, Weapons.Kind.SNIPER]:
		var active: bool = game.selected_primary == i
		var ink := SwUI.GOLD if active else SwUI.MUTE
		var origin := mid + Vector2(-271 + 276 * i, 0)
		draw_rect(Rect2(origin, Vector2(266, 75)), SwUI.PANEL)
		draw_rect(Rect2(origin, Vector2(266, 3)), ink if active else SwUI.LINE)
		var key := Preferences.key_name(game.prefs.data.keys[Weapons.SLOT_KEYS[i]])
		var key_px := 15 if key.length() > 5 else 19
		_label("[ %s ]" % key, origin + Vector2(13, 32), key_px, ink, SwUI.FONT, false)
		_label(Weapons.CODES[i], origin + Vector2(198, 33), 28, ink, SwUI.NUM)
		var hint := "全自動步槍" if i == Weapons.Kind.RIFLE else "栓動狙擊槍"
		_label("%s    %d / %d" % [hint, Weapons.CAPACITY[i], Weapons.RESERVE[i]],
			origin + Vector2(13, 60), 16, LIGHT, SwUI.FONT, false)
		if active:
			draw_polyline(PackedVector2Array([origin + Vector2(227, 53), origin + Vector2(233, 59),
				origin + Vector2(246, 46)]), ink, 2.5, true)


func _pickup(mid: Vector2) -> void:
	var field := game.drops
	var at := mid + Vector2(0, 174)
	if field.receipt_ticks > 0 and field.progress == 0:
		draw_rect(Rect2(at - Vector2(135, 0), Vector2(270, 38)), SHADOW)
		_label(field.receipt, at + Vector2(0, 26), 18, SwUI.SEA)
		return
	if not field.target:
		return
	var aimed := field.target.point + Vector3.UP * 0.19
	if game.camera and not game.camera.is_position_behind(aimed):
		var point := game.camera.unproject_position(aimed)
		if Rect2(20, 80, size.x - 40, size.y - 135).has_point(point):
			var mark := PackedVector2Array([point + Vector2(-7, -6), point, point + Vector2(7, -6)])
			draw_polyline(mark, SHADOW, 6, true)
			draw_polyline(mark, SwUI.GOLD, 3, true)
	var code: String = Weapons.CODES[field.kind]
	var swap := field.duration == FieldDrops.SWAP_TICKS
	var what := "換上 %s    %d / %d" % [code, field.target.loaded, field.target.spare] if swap \
		else "補充 %s    +%d" % [code, field.available]
	var key := Preferences.key_name(game.prefs.data.keys.loot)
	var seconds := float(field.duration - field.progress) / Tuning.HZ
	var line := "停下並按住 %s   %s   %.1f 秒" % [key, what, ceilf(seconds * 10) / 10]
	if field.progress:
		line = "%s    %.1f 秒" % [what, ceilf(seconds * 10) / 10]
	elif not swap and field.available <= 0:
		var empty := field.target.pistol_rounds == 0 if field.kind == Weapons.Kind.PISTOL \
			else field.target.loaded + field.target.spare == 0
		line = code + ("  沒有剩餘彈藥" if empty else "  備彈已滿")
	var width := maxf(272, SwUI.FONT.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 38)
	draw_rect(Rect2(at - Vector2(width * 0.5, 0), Vector2(width, 45)), SwUI.PANEL)
	_label(line, at + Vector2(0, 27), 18, SwUI.GOLD if field.progress else LIGHT)
	if field.progress:
		var bar := Rect2(at - Vector2(width * 0.5, -41), Vector2(width, 4))
		draw_rect(bar, SwUI.LINE)
		bar.size.x *= float(field.progress) / field.duration
		draw_rect(bar, SwUI.GOLD)


func _vitals(actor: SaltActor) -> void:
	var left := Vector2(31, size.y - 87)
	var right := Vector2(size.x - 279, size.y - 87)
	var color := LIGHT if actor.hp > 25 else Color("ff8a60")
	draw_rect(Rect2(left, Vector2(170, 59)), SHADOW)
	draw_rect(Rect2(left + Vector2(14, 24), Vector2(21, 6)), color)
	draw_rect(Rect2(left + Vector2(21, 17), Vector2(7, 20)), color)
	_label(str(actor.hp), left + Vector2(50, 40), 39, color, SwUI.NUM, false)
	_label("生命", left + Vector2(119, 35), 16, LIGHT, SwUI.FONT, false)
	for i in 4:
		var amount := clampf(actor.hp / 25.0 - i, 0, 1)
		var bar := Rect2(left + Vector2(14 + 36 * i, 49), Vector2(33, 3))
		draw_rect(bar, SwUI.LINE)
		bar.size.x *= amount
		draw_rect(bar, _color(actor.team))
	var gear := actor.weapon
	var kind := gear.kind
	draw_rect(Rect2(right, Vector2(248, 59)), SHADOW)
	_label(Weapons.CODES[kind], right + Vector2(14, 36), 23, SwUI.MUTE, SwUI.NUM, false)
	_label(Weapons.NAMES[kind], right + Vector2(78, 35), 16, LIGHT, SwUI.FONT, false)
	if kind == Weapons.Kind.KNIFE:
		_label("近戰", right + Vector2(200, 37), 18, SwUI.GOLD)
	else:
		var capacity: int = Weapons.CAPACITY[kind]
		var power := LIGHT if gear.ammo > capacity / 5 else SwUI.GOLD
		_label("%02d" % gear.ammo, right + Vector2(162, 40), 39, power, SwUI.NUM)
		_label("/  %d" % gear.reserve, right + Vector2(215, 37), 23, SwUI.MUTE, SwUI.NUM)
		var width := 220.0 / capacity
		for i in capacity:
			draw_rect(Rect2(right + Vector2(14 + i * width, 49), Vector2(width - 1.6, 3)),
				SwUI.GOLD if i < gear.ammo else SwUI.LINE)
	if gear.draw_left:
		var key := Preferences.key_name(game.prefs.data.keys[Weapons.SLOT_KEYS[gear.slot]])
		var names := [Weapons.NAMES[gear.primary], "手槍", "小刀"]
		for i in 3:
			var k := Preferences.key_name(game.prefs.data.keys[Weapons.SLOT_KEYS[i]])
			var at := right + Vector2(0, -35 * (3 - i))
			draw_rect(Rect2(at, Vector2(248, 32)), SHADOW)
			_label("[ %s ]   %s" % [k, names[i]], at + Vector2(14, 22), 16,
				SwUI.GOLD if k == key else SwUI.MUTE, SwUI.FONT, false)
	var message := ""
	if gear.reload_left:
		var at := right - Vector2(0, 39)
		draw_rect(Rect2(at, Vector2(248, 36)), SHADOW)
		_label("換彈中    %.1f" % (gear.reload_left / float(Tuning.HZ)), at + Vector2(13, 24),
			16, SwUI.GOLD, SwUI.FONT, false)
		var bar := Rect2(at + Vector2(111, 17), Vector2(123, 4))
		draw_rect(bar, SwUI.LINE)
		bar.size.x *= 1.0 - float(gear.reload_left) / Weapons.RELOAD[kind]
		draw_rect(bar, SwUI.GOLD)
	elif gear.draw_left == 0 and kind != Weapons.Kind.KNIFE and gear.ammo == 0:
		message = "[ %s ]   換彈" % Preferences.key_name(game.prefs.data.keys.charge)
		if gear.reserve == 0:
			message = "彈藥用盡  ·  滾輪切換"
	elif actor.protection:
		message = "重生保護  %.1f" % (actor.protection / 60.0)
	if message:
		draw_rect(Rect2(size * 0.5 + Vector2(-94, 44), Vector2(188, 35)), SHADOW)
		_label(message, size * 0.5 + Vector2(0, 68), 16, SwUI.GOLD)


func _crosshair(mid: Vector2) -> void:
	var aim := game.controls.aim
	var gear := game.player.weapon
	var sniper := gear.kind == Weapons.Kind.SNIPER
	var blade := gear.kind == Weapons.Kind.KNIFE
	if aim < 0.85 and not gear.busy():
		# Project the spread cone to UI space at the current FOV. No precise
		# dot at the centre of a hip-fire group.
		var fov := game.camera.fov if game.camera else Tuning.FOV
		var gap := 5.0 if blade else clampf(mid.y * tan(deg_to_rad(gear.spread)) / tan(deg_to_rad(fov * 0.5)), 5.0, 100.0)
		# An even-sized window puts the centre between two pixel columns.
		# Keep the light stroke and its border visible after canvas scaling.
		var pixel := 1.0 / get_viewport_transform().get_scale().x
		var stroke := maxf(1.45, 1.1 * pixel)
		var border := maxf(3.3, stroke + 2.0 * pixel)
		for i in 4:
			var d := Vector2.from_angle(PI * 0.5 * i)
			var a := mid + d * gap
			var b := a + d * 7.5
			draw_line(a - d, b + d, SHADOW, border)
			draw_line(a, b, LIGHT, stroke)
	elif aim >= 0.85 and not sniper and gear.can_aim():
		draw_circle(mid, 6, Color("fe602425"), true, -1.0, true)
		draw_circle(mid, 3.15, Color("4a180acc"), true, -1.0, true)
		draw_circle(mid, 2.35, Color("ff4425"), true, -1.0, true)
		draw_circle(mid, 1, Color("fff3d4"), true, -1.0, true)
	if game.hit_ticks:
		var tone := SwUI.GOLD if game.last_hit_was_out else Color.WHITE
		tone.a = minf(1, game.hit_ticks / 5.0)
		var radius := 10.0 + 0.6 * game.hit_ticks
		if game.last_hit_was_head:
			tone = Color(1.0, 0.54, 0.28, tone.a)
			draw_arc(mid, radius + 0.5, 0, TAU, 36, Color(0, 0, 0, tone.a * 0.75), 4.5, true)
			draw_arc(mid, radius + 0.5, 0, TAU, 36, tone, 2.0, true)
		for i in 4:
			var d := Vector2.from_angle(PI * (0.5 * i + 0.25))
			var a := mid + d * radius
			var b := a + d * (14 if game.last_hit_was_out else 9)
			draw_line(a, b, Color(0, 0, 0, tone.a * 0.76), 5.0, true)
			draw_line(a, b, tone, 2.6, true)


# One projection for the world and the optical reticle. The opaque surround
# masks the view model without a second viewport or an extra 3D scene pass.
func _scope() -> void:
	var mid := _optic.size * 0.5
	var r := minf(mid.x, mid.y) * 0.88
	var edge := mid.length() - r + 3.0
	_optic.draw_arc(mid, r + edge * 0.5, 0.0, TAU, 128, Color("080a0c"), edge, true)
	for i in 6:
		_optic.draw_arc(mid, r - i * 4.0, 0.0, TAU, 128, Color(0.01, 0.02, 0.03, 0.65 - i * 0.11), 5.0)
	_optic.draw_arc(mid, r + 4, 0, TAU, 128, Color("404346"), 1.6, true)
	_optic.draw_arc(mid, r + 9, 0, TAU, 128, Color("25292c"), 3.0, true)
	var ink := Color("101214")
	for i in 4:
		var d := Vector2.from_angle(PI * 0.5 * i)
		_optic.draw_line(mid + d * 4, mid + d * r, ink, 1.4, true)
		if i != 3:
			_optic.draw_line(mid + d * r * 0.43, mid + d * r, ink, 5.5, true)
		for j in range(1, 8):
			var tick := mid + d * j * r * 0.05
			var half := d.orthogonal() * (5.0 if j % 2 == 0 else 2.5)
			_optic.draw_line(tick - half, tick + half, ink, 1.5, true)
	_optic.draw_circle(mid, 2, Color("be2814"), true, -1, true)
	_optic.draw_string(SwUI.NUM, mid + Vector2(r * 0.86, r * 0.66), "%d×" % Weapons.SCOPE_ZOOM,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color("c6cbc7"))


func _top(x: float) -> void:
	draw_rect(Rect2(x - 145, 17, 290, 49), SHADOW)
	for side in 2:
		var team_color := _color(side)
		var at := Vector2(x - 145 if side == 0 else x + 55, 17)
		draw_rect(Rect2(at, Vector2(90, 49)), Color(team_color, 0.12))
		draw_rect(Rect2(at, Vector2(90, 3)), team_color)
		_label(Tuning.TEAM_CODES[side], at + Vector2(19 if side == 0 else 71, 32), 20, team_color, SwUI.NUM)
		_label(str(game.rules.score[side]), at + Vector2(59 if side == 0 else 31, 37), 36, LIGHT, SwUI.NUM)
	var round_over := game.phase == MatchController.Phase.ROUND_END
	if round_over:
		_label("回合結束", Vector2(x, 49), 20, LIGHT)
	else:
		_label(game.clock_text(), Vector2(x, 53), 33, SwUI.T if game.time_left() < 30 else LIGHT, SwUI.NUM)
	var caption := "團隊死鬥    /    先得 %d 分" % Tuning.SCORE_LIMIT
	var tone := LIGHT
	if game.rounds:
		var rules := game.rounds
		caption = "第 %d 回合    /    %s" % [rules.round_id, _objective_caption()]
		if not round_over and ((game.demolition and game.demolition.site >= 0) or (game.hostage and game.hostage.carrier >= 0)):
			tone = SwUI.GOLD
		for side in 2:
			for i in rules.sides.count(side):
				var p := Vector2(x + (-139 if side == 0 else 61) + i * 16, 60)
				draw_rect(Rect2(p, Vector2(13, 3)), _color(side) if i < rules.remaining[side] else SwUI.LINE)
	draw_rect(Rect2(x - 145, 66, 290, 28), SHADOW)
	_label(caption, Vector2(x, 86), 16, tone)


func _map() -> void:
	var layout := game.market.layout
	# Rasterize the static walkable footprint once. Only markers and the
	# current location need to be redrawn over it.
	if not _map_surface:
		var map := Image.create_empty(layout.size.x * 4, layout.size.y * 4, false, Image.FORMAT_RGBA8)
		map.fill(Color.TRANSPARENT)
		for rect in layout.rectangles():
			map.fill_rect(Rect2i((rect.position - MarketLayout.ORIGIN) * 4, rect.size * 4), Color("869395"))
		for t in layout.terraces:
			map.fill_rect(Rect2i((t.rect.position - MarketLayout.ORIGIN) * 4, t.rect.size * 4), Color("c3bba6"))
		for c in layout.cover:
			map.fill_rect(Rect2i((c.rect.position - MarketLayout.ORIGIN) * 4, c.rect.size * 4), Color("2a3b42"))
		for house in layout.buildings:
			var area := Rect2i((house.bounds.position - MarketLayout.ORIGIN) * 4, house.bounds.size * 4)
			map.fill_rect(area, Color("29373a"))
			map.fill_rect(area.grow(-3), Color("c1aa80"))
			for door in house.doors:
				var center := Vector2i((Vector2(door.center.x, door.center.z) - Vector2(MarketLayout.ORIGIN)) * 4)
				var half := Vector2i.ONE * (door.width * 2 - 1)
				map.fill_rect(Rect2i(center - half, half * 2), Color("c1aa80"))
			for fixture in house.furniture:
				if fixture.item != "wall" or fixture.box.position.y > 0:
					continue
				var rect := fixture.box
				var start := Vector2(rect.position.x, rect.position.z) - Vector2(MarketLayout.ORIGIN)
				var span := Vector2i(Vector2(rect.size.x, rect.size.z) * 4).max(Vector2i(2, 2))
				map.fill_rect(Rect2i(Vector2i(start * 4), span), Color("564937"))
			if not house.upstairs:
				continue
			var stairs := house.at(MarketBuilding.STAIR_TOP, 1)
			for i in 4:
				var p := stairs + house.along * (1.6 * i + 0.8) + house.across
				var center := Vector2i((Vector2(p.x, p.z) - Vector2(MarketLayout.ORIGIN)) * 4)
				var half := Vector2i(absf(house.along.x) * 1 + absf(house.across.x) * 4,
					absf(house.along.z) * 1 + absf(house.across.z) * 4)
				map.fill_rect(Rect2i(center - half, half * 2), Color("534331"))
		map.generate_mipmaps()
		_map_surface = ImageTexture.create_from_image(map)
	var corner := Vector2(31, 23)
	var k := 1.54
	var origin := corner - Vector2(MarketLayout.ORIGIN) * k
	var span := Vector2(layout.size) * k
	draw_rect(Rect2(corner - Vector2(7, 6), span + Vector2(14, 40)), Color("0e1419cb"))
	draw_texture_rect(_map_surface, Rect2(corner, span), false)
	if game.demolition:
		for i in 2:
			var center := game.demolition.device_position if game.demolition.site == i else layout.zone_center(i)
			var spot := origin + Vector2(center.x, center.z) * k
			var color := _zone_color(i)
			draw_texture_rect(_map_icons[color], Rect2(spot - Vector2(12, 12), Vector2(24, 24)), false)
			_label(layout.source.zones[i], spot + Vector2(0, 6), 16, color, SwUI.NUM)
	if game.hostage:
		var rescue := game.hostage
		var exit := origin + Vector2(rescue.extraction.x, rescue.extraction.z) * k
		draw_circle(exit, 10, SwUI.INK)
		draw_circle(exit, 9, SwUI.SEA, false, 2)
		_label("+", exit + Vector2(0, 6), 17, SwUI.SEA, SwUI.NUM)
		if rescue.hp > 0 and (rescue.carrier < 0 or game.team == Tuning.CT):
			var person := rescue.captive if rescue.carrier < 0 else game.actors[rescue.carrier].position
			var pos := origin + Vector2(person.x, person.z) * k
			draw_circle(pos, 10, SwUI.INK)
			draw_circle(pos, 9, SwUI.GOLD, false, 2)
			if rescue.carrier < 0:
				_label("H", pos + Vector2(0, 6), 16, SwUI.GOLD, SwUI.NUM)
	for unit in game.actors:
		if unit.hp == 0 or unit.team != game.team:
			continue
		var pos := origin + Vector2(unit.position.x, unit.position.z) * k
		if unit == game.view_actor():
			var yaw := game.controls.command.yaw if unit == game.player else unit.yaw
			var ahead := Vector2(-sin(yaw), -cos(yaw))
			var right := ahead.orthogonal()
			draw_colored_polygon(PackedVector2Array([pos + ahead * 9, pos - ahead * 6 + right * 6,
				pos - ahead * 3, pos - ahead * 6 - right * 6]), SwUI.GOLD)
		else:
			draw_texture_rect(_ally_dot, Rect2(pos - Vector2(6, 6), Vector2(12, 12)), false)
	if _cached_zone.is_empty() or game.tick - _zone_tick >= 6 or _last_view != game.watching:
		_last_view = game.watching
		var feet := game.view_actor().position
		if game.watching_rescue() and game.watching < 0:
			feet = game.hostage.captive
		_cached_zone = layout.location(feet)
		var building := layout.building_at(feet)
		if building:
			_cached_zone += " " + building.area_name(feet)
		if game.demolition and game.player.hp == 0 and game.watching == -1 and game.demolition.site >= 0:
			_cached_zone = MarketLayout.LABELS[layout.active_sites[game.demolition.site]]
		_zone_font_size = 16
		while _zone_font_size > 12 and SwUI.FONT.get_string_size(_cached_zone,
				HORIZONTAL_ALIGNMENT_LEFT, -1, _zone_font_size).x > span.x - 34:
			_zone_font_size -= 1
		_zone_tick = game.tick
	draw_rect(Rect2(corner.x - 7, corner.y + span.y, span.x + 14, 1), SwUI.LINE)
	_label(_cached_zone, corner + Vector2(6, span.y + 23), _zone_font_size, LIGHT, SwUI.FONT, false)
	_label(Tuning.TEAM_CODES[game.team], corner + Vector2(span.x - 12, span.y + 24), 20, _color(game.team), SwUI.NUM)


func _team_markers() -> void:
	if not game.camera or game.show_scores:
		return
	for unit in game.actors:
		if unit.hp <= 0 or unit.team != game.team or unit == game.view_actor():
			continue
		var origin := unit.get_global_transform_interpolated().origin
		var world := origin + Vector3.UP * lerpf(2.12, 1.44, unit.zones.stance)
		if game.camera.is_position_behind(world):
			continue
		var p := game.camera.unproject_position(world)
		if not Rect2(Vector2.ZERO, size).has_point(p) or p.distance_to(size * 0.5) < 28.0:
			continue
		draw_texture_rect(_ally_arrow, Rect2(p - Vector2(10, 7), Vector2(20, 14)), false)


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
			_label("爆頭" if event.headshot else "擊敗", pos + Vector2(117, 22), 14,
				SwUI.GOLD if event.headshot else SwUI.MUTE)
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
		_label("擊敗", base + Vector2(195, 41), 16, SwUI.MUTE)
		_label("爆頭", base + Vector2(256, 41), 16, SwUI.MUTE)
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
			_label(str(game.rules.eliminations[id]), origin + Vector2(195, 33), 25, LIGHT, SwUI.NUM)
			_label(str(game.rules.headshots[id]), origin + Vector2(256, 33), 25, SwUI.GOLD, SwUI.NUM)
			_label(str(game.rules.deaths[id]), origin + Vector2(317, 33), 25, LIGHT, SwUI.NUM)
			var status := "已出局" if game.rounds else "重生中"
			var escort := actor.carrying_hostage and side == game.team
			if actor.hp > 0:
				status = "護送中" if escort else "在場"
			_label(status, origin + Vector2(404, 31), 16, SwUI.GOLD if escort else SwUI.MUTE)
			y += 51


func _color(side: int) -> Color:
	return SwUI.CT if side == Tuning.CT else SwUI.T


func _objective_caption() -> String:
	if game.phase == MatchController.Phase.ROUND_END:
		return game.rounds.reason_text()
	if game.hostage:
		if game.hostage.remaining[Tuning.T] == 0:
			if game.team == Tuning.T:
				return "全隊出局  ·  等待救援結果"
			return "T 已全滅  ·  仍須救出人質" if game.hostage.carrier < 0 else "T 已全滅  ·  仍須撤離"
		if game.hostage.carrier == 0:
			return "護送中  ·  移速 50%"
		if game.hostage.carrier > 0:
			return "掩護隊友撤離" if game.team == Tuning.CT else "攔截救援隊"
		return "救出人質" if game.team == Tuning.CT else "阻止人質撤離"
	var site := game.demolition.site
	if site < 0:
		return "在 A 或 B 啟動目標" if game.team == Tuning.T else "守住 A 與 B"
	var label: String = game.market.layout.source.zones[site]
	return label + " 已啟動  ·  " + ("保護目標" if game.team == Tuning.T else "前往解除")


func _zone_color(index: int) -> Color:
	if index == game.demolition.site and game.phase != MatchController.Phase.ROUND_END:
		return SwUI.GOLD
	if game.demolition.site >= 0:
		return INACTIVE
	return SwUI.SEA if index == 0 else SITE_B


func _objectives(mid: Vector2) -> void:
	var rules := game.demolition
	var layout := game.market.layout
	if game.camera and not game.show_scores:
		for index in 2:
			if rules.site >= 0 and rules.site != index:
				continue
			var active := rules.site == index
			var origin := rules.device_position if active else layout.zone_center(index)
			var distance := game.camera.global_position.distance_to(origin)
			var world := origin + Vector3.UP * (0.42 if active else 2.85)
			if distance < (1.8 if active else 4.5) or game.camera.is_position_behind(world):
				continue
			var pos := game.camera.unproject_position(world)
			if not Rect2(33, 125, size.x - 66, size.y - 240).has_point(pos):
				continue
			if game.phase == MatchController.Phase.READY and absf(pos.x - mid.x) < 200.0:
				continue
			if pos.distance_squared_to(mid) < 85.0 * 85.0:
				pos.y = mid.y - 87
			var color := _zone_color(index)
			draw_texture_rect(_world_icons[color], Rect2(pos - Vector2(16, 16), Vector2(32, 32)), false)
			_label(layout.source.zones[index], pos + Vector2(0, 7), 20, color, SwUI.NUM)
			_label("%d m" % roundi(distance), pos + Vector2(0, 32), 16, LIGHT, SwUI.NUM)
	if game.phase != MatchController.Phase.PLAYING or game.player.hp <= 0 or game.player.weapon.busy():
		return
	var zone := rules.interaction_zone(layout, game.player.position)
	if not rules.eligible(game.team, zone):
		if rules.site >= 0 and game.team == Tuning.CT:
			var gap := game.player.position.distance_to(rules.device_position)
			if gap <= Tuning.PLANT_RADIUS * 2.0:
				var guide := "靠近裝置　%.1f m" % gap if gap > Tuning.DISARM_RADIUS else "繞過掩體接近裝置"
				draw_rect(Rect2(mid.x - 121, 101, 242, 37), SHADOW)
				_label(guide, Vector2(mid.x, 126), 18, SwUI.GOLD)
		return
	var key := Preferences.key_name(game.prefs.data.keys.use)
	var verb := "原地安裝" if rules.site == -1 else "解除"
	var label: String = layout.source.zones[zone]
	var progress := rules.progress[0]
	var detail := "停下並按住 %s   ·   %s %s" % [key, verb, label]
	if progress > 0:
		detail = "%s %s 中    %.1f 秒" % [verb, label, (rules.duration() - progress) / float(Tuning.HZ)]
	_hold_prompt(mid, detail, progress, rules.duration())


func _rescue(mid: Vector2) -> void:
	var rescue := game.hostage
	var hp_color := LIGHT if rescue.hp > Tuning.HP / 2 else Color("ff8a60")
	draw_rect(Rect2(mid.x - 53, 157, 106, 27), SHADOW)
	_label("人質  %d HP" % rescue.hp, Vector2(mid.x, 176), 16, hp_color)
	var waiting := rescue.carrier < 0
	var location := rescue.captive if waiting else rescue.extraction
	var district := game.market.layout.location(location)
	var color := SwUI.GOLD if waiting else SwUI.SEA
	var distance := game.view_actor().position.distance_to(location)
	var icon := "H" if waiting else "+"
	var text := "%s   %s    ·    %d m" % [icon, district, roundi(distance)]
	if waiting and game.watching_rescue():
		text = "人質位置    /    " + district
	elif game.camera and not game.show_scores:
		var point := location + Vector3.UP * (1.68 if waiting else 2.2)
		if distance > 2 and not game.camera.is_position_behind(point):
			var spot := game.camera.unproject_position(point)
			if spot.distance_to(mid) < 82.0:
				spot.y = mid.y - 86.0
			if Rect2(36, 170, size.x - 72, size.y - 270).has_point(spot):
				draw_circle(spot, 15, SHADOW)
				draw_circle(spot, 14, color, false, 2.0, true)
				_label(icon, spot + Vector2(0, 7), 20, color, SwUI.NUM)
				_label("%d m" % roundi(distance), spot + Vector2(0, 33), 15, LIGHT, SwUI.NUM)
	if waiting and game.player.hp > 0 and game.team == Tuning.CT and not game.player.weapon.busy() \
			and distance <= Tuning.RESCUE_RADIUS and game.player.is_on_floor():
		var key := Preferences.key_name(game.prefs.data.keys.use)
		var progress := rescue.progress[0]
		text = "停下並按住 %s   ·   救援人質" % key
		if progress > 0:
			text = "正在救援人質    %.1f 秒" % ((Tuning.SECURE - progress) / float(Tuning.HZ))
		_hold_prompt(mid, text, progress, Tuning.SECURE)
		return
	if not waiting:
		text = "撤離區    /    " + district + "    ·    %d m" % roundi(distance)
	draw_rect(Rect2(mid.x - 145, 99, 290, 32), SHADOW)
	_label(text, Vector2(mid.x, 121), 16, color)


func _hold_prompt(mid: Vector2, detail: String, progress: int, duration: int) -> void:
	# Keep both hands and every row of the keypad visible. Align the prompt
	# with the timer, leaving room for longer custom key names.
	var text_width := SwUI.FONT.get_string_size(detail, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var width := maxf(290.0, text_width + 28.0)
	var at := Vector2(mid.x, 101)
	draw_rect(Rect2(at - Vector2(width * 0.5, 0), Vector2(width, 51 if progress > 0 else 37)), SHADOW)
	_label(detail, at + Vector2(-text_width * 0.5, 25), 18, LIGHT, SwUI.FONT, false)
	if progress > 0:
		var bar := Rect2(at + Vector2(-131, 35), Vector2(262, 5))
		draw_rect(bar, SwUI.LINE)
		bar.size.x *= float(progress) / duration
		draw_rect(bar, SwUI.GOLD)


func _spectate(mid: Vector2) -> void:
	var at := Vector2(mid.x, size.y - 82)
	draw_rect(Rect2(at - Vector2(215, 41), Vector2(430, 82)), SHADOW)
	if game.watching_rescue():
		var caption := "人質觀戰" if game.watching < 0 else "撤離觀戰    /    " + game.view_actor().callsign
		_label(caption, at + Vector2(0, -7), 20, SwUI.GOLD)
		_label("若反恐方未能及時撤離，恐怖方仍獲勝", at + Vector2(0, 23), 16)
	elif game.watching >= 0:
		var ally := game.view_actor()
		_label("觀戰中    /    %s      %d HP" % [ally.callsign, ally.hp], at + Vector2(0, -7), 20, _color(ally.team))
		_label("←    切換隊友    →", at + Vector2(0, 23), 17)
	else:
		_label("目標區觀戰", at + Vector2(0, -7), 21, SwUI.GOLD)
		_label("隊友已全數出局，等待回合結束", at + Vector2(0, 23), 16)


func _round_banner(mid: Vector2) -> void:
	var rules := game.rounds
	if game.blast_position.is_finite():
		mid.y = size.y - 138.0
		var glow := float(game.round_left - Tuning.ROUND_BREAK + 19) / 19.0
		if glow > 0.0:
			draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.69, 0.29, 0.35 * glow * glow))
	draw_rect(Rect2(mid - Vector2(245, 93), Vector2(490, 186)), SwUI.PANEL)
	draw_rect(Rect2(mid - Vector2(245, 93), Vector2(490, 4)), _color(rules.winner))
	_label("第 %d 回合   /   %s獲勝" % [rules.round_id, Tuning.TEAM_NAMES[rules.winner]],
		mid + Vector2(0, -30), 30, _color(rules.winner))
	_label(rules.reason_text(), mid + Vector2(0, 11), 22)
	var next := "查看結算" if rules.match_over() else "下一回合"
	_label("%d 秒後%s" % [ceili(game.round_left / 60.0), next], mid + Vector2(0, 59), 17, SwUI.MUTE)
