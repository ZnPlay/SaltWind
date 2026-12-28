class_name ResultsPanel
extends Control

signal replay
signal setup
signal home

var replay_button: Button


func open(game: MatchController) -> void:
	var result := game.rules
	var winner := result.winner
	var title := "和局" if winner < 0 else ("勝利" if winner == game.team else "落敗")
	var color := SwUI.GOLD if winner < 0 or winner == game.team else SwUI.PAPER
	var overlay := ColorRect.new()
	overlay.color = Color("090c0faa")
	SwUI.fill(self, overlay)
	var card := SwUI.center(self, 812, 632)
	SwUI.box(card, 0, 0, 812, 632, SwUI.PANEL)
	SwUI.box(card, 0, 0, 812, 3, color)
	SwUI.logo(card, 50, 37, 48)
	SwUI.text(card, "白井市集    /    " + Tuning.MODES[game.prefs.data.mode] + "    /    " + Tuning.LEVELS[game.prefs.data.difficulty], 0, 35, 812, 32, 18, SwUI.MUTE, SwUI.FONT, HORIZONTAL_ALIGNMENT_CENTER)
	SwUI.text(card, title, 0, 63, 812, 99, 68, color, SwUI.FONT, HORIZONTAL_ALIGNMENT_CENTER)
	var elapsed := game.tick / Tuning.HZ
	var why := "先得五勝  ·  " + result.reason_text() if game.demolition else result.reason_text()
	var detail := "%s      /      %02d:%02d" % [why, elapsed / 60, elapsed % 60]
	SwUI.text(card, detail, 0, 166, 812, 33, 18, SwUI.PAPER, SwUI.FONT, HORIZONTAL_ALIGNMENT_CENTER)
	for side in 2:
		var team_color := SwUI.CT if side == 0 else SwUI.T
		var x := 50 + 362 * side
		SwUI.box(card, x, 228, 350, 119, Color(team_color, 0.12))
		SwUI.box(card, x, 228, 5, 119, team_color)
		MenuGlyph.add(card, MenuGlyph.Kind.CT if side == 0 else MenuGlyph.Kind.T, x + 25, 265, 44, team_color)
		SwUI.text(card, Tuning.TEAM_NAMES[side], x + 86, 248, 134, 43, 23, team_color)
		var affiliation := "你的隊伍" if side == game.team else "對手"
		SwUI.text(card, affiliation, x + 86, 291, 134, 32, 16, SwUI.MUTE)
		SwUI.text(card, str(result.score[side]), x + 218, 235, 105, 99, 76,
			SwUI.PAPER, SwUI.NUM, HORIZONTAL_ALIGNMENT_RIGHT)
	SwUI.text(card, "個人表現", 50, 364, 712, 36, 17, SwUI.MUTE)
	var stats := [str(result.eliminations[0]), str(result.headshots[0]), str(result.deaths[0]), "%.0f%%" % result.accuracy(0)]
	for i in stats.size():
		var x := 50 + i * 180
		if i > 0:
			SwUI.box(card, x - 5, 406, 1, 71, SwUI.LINE)
		SwUI.text(card, stats[i], x, 392, 172, 56, 44, SwUI.PAPER, SwUI.NUM, HORIZONTAL_ALIGNMENT_CENTER)
		SwUI.text(card, ["擊敗", "爆頭擊敗", "出局", "命中率"][i], x, 451, 172, 30, 17, SwUI.MUTE, SwUI.FONT, HORIZONTAL_ALIGNMENT_CENTER)
	SwUI.box(card, 50, 510, 712, 1, SwUI.LINE)
	SwUI.button(card, "回首頁", 50, 536, 170, 58, home.emit)
	SwUI.button(card, "對戰設定", 232, 536, 196, 58, setup.emit)
	replay_button = SwUI.button(card, "再戰一場", 440, 536, 322, 58, replay.emit, true, 22)
