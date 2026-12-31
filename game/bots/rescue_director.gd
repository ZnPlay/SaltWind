class_name RescueDirector
extends RefCounted

# Assign one rescuer and spread the rest between floors and doorways.
# Defenders learn when the hostage leaves, never the carrier's position.
var assigned: BotController
var _bots: Array[BotController]
var _layout: MarketLayout
var _rules: HostageRules
var _next_review := 0


func _init(layout: MarketLayout, rules: HostageRules, bots: Array[BotController]) -> void:
	_layout = layout
	_rules = rules
	_bots = bots


func deploy(tick: int) -> void:
	var house := _rules.shelter
	var waiting := _rules.carrier == HostageRules.NONE
	assigned = null
	_next_review = tick + 6 * Tuning.HZ
	var best := INF
	for bot in _bots:
		if bot.actor.hp <= 0 or bot.actor.team != Tuning.CT:
			continue
		var distance := bot.actor.position.distance_squared_to(_rules.captive)
		if (not waiting and bot.actor.actor_id == _rules.carrier) or (waiting and distance < best):
			assigned = bot
			best = distance
	var lanes := [0, 0]
	for bot in _bots:
		if bot.actor.hp <= 0:
			continue
		if bot == assigned:
			if waiting:
				bot.assign_rescue(_rules)
			else:
				bot.assign_post(_rules.extraction, _rules.extraction, 0, false)
			continue
		var team := bot.actor.team
		var lane: int = lanes[team]
		lanes[team] += 1
		var guard := house.entrance(lane % 2 == 0)
		var watch := _rules.captive
		if waiting:
			if lane == 0:
				guard = house.at(3.1, 5.4, _rules.captive.y)
				watch = house.at(11, 7, _rules.captive.y)
			elif lane == 1:
				guard = house.at(12.8, 5.7)
				watch = house.entrance(false)
			elif lane == 4:
				guard = house.room(_rules.captive.y == 0)
			elif team == Tuning.T:
				watch = _layout.center("NE" if guard.z < 40 else "SE")
		else:
			var north := _rules.captive.z < 40
			var post: String = ["NE" if north else "SE", "E", "CT", "CT", "N" if north else "S"][lane]
			guard = _layout.center(post)
			if post == "CT":
				guard += Vector3(-4, 0, 5 if lane == 2 else -5)
			watch = house.entrance(true)
		bot.assign_post(watch, guard, 0, false, watch)


func update(tick: int, changed: bool) -> void:
	if changed or (assigned and assigned.actor.hp <= 0):
		deploy(tick)
	elif tick >= _next_review and assigned and _rules.carrier == HostageRules.NONE:
		# A teammate can take over a stalled approach. Never interrupt a hold.
		if _rules.progress[assigned.actor.actor_id] == 0 and (assigned.navigator.failed or assigned.navigator.stalled > 30):
			deploy(tick)
		_next_review = tick + 6 * Tuning.HZ
