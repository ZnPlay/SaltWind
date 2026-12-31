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
	var best := INF
	for bot in _bots:
		if bot.actor.hp <= 0 or bot.actor.team != Tuning.CT:
			continue
		var distance := bot.actor.position.distance_squared_to(_rules.captive)
		if (not waiting and bot.actor.actor_id == _rules.carrier) or (waiting and distance < best):
			assigned = bot
			best = distance
	_next_review = tick + _review_delay()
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
		if bot.brain.level >= Tuning.HARD:
			if waiting:
				_secure_order(bot, lane, house)
			else:
				_extract_order(bot, lane, house)
			continue
		var guard := house.doors[lane % house.doors.size()].street()
		var watch := _rules.captive
		if waiting:
			if not house.upstairs:
				var entry := house.doors[lane % house.doors.size()]
				if lane < house.doors.size():
					guard = entry.inside()
					watch = entry.street()
			elif lane == 0:
				guard = house.at(3.1, 5.4, _rules.captive.y)
				watch = house.at(11, 7, _rules.captive.y)
			elif lane == 1:
				guard = house.at(12.8, 5.7)
				watch = house.doors[0].street()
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
			watch = house.doors[1].street()
		bot.assign_post(watch, guard, 0, false, watch)


# Give the entry pair different angles and leave the interaction point
# free. A second pair covers the public exits and upper stair.
func _secure_order(bot: BotController, lane: int, house: MarketBuilding) -> void:
	var defending := bot.actor.team == Tuning.T
	var door := house.doors[lane % house.doors.size()]
	var advanced := bot.brain.level >= Tuning.EXPERT
	var guard := door.inside()
	var watch := door.street() if defending else _rules.captive
	var route := Vector3.INF
	if lane == 0 and house.upstairs:
		guard = house.at(6.35, 6.55, _rules.captive.y)
		watch = house.at(12, 7, _rules.captive.y) if defending else _rules.captive
	elif lane == 1 and house.upstairs:
		guard = house.at(12.6, 5.6)
		watch = house.at(5, 2, MarketBuilding.RISE) if not defending else house.doors[0].street()
	elif lane == 2 and house.upstairs and advanced:
		# The upstairs window covers a lane, not the room below it.
		var window := house.windows[0]
		guard = window.center - window.normal * 1.22
		watch = window.center + window.normal * 9
	elif lane >= house.doors.size():
		guard = door.street()
		watch = door.inside() if not defending else _rules.extraction
		if lane == 4:
			guard = _layout.center("NE" if _rules.captive.z < 40 else "SE")
			watch = _rules.extraction
	if bot.brain.level == Tuning.AUTHORITY and lane < 2:
		# An entry pair uses separate doors, including in single-storey homes.
		route = door.street()
	bot.assign_post(_rules.captive, _floor_post(bot, guard), 0, false, watch, route)


func _extract_order(bot: BotController, lane: int, house: MarketBuilding) -> void:
	var north := _rules.captive.z < 40
	var defending := bot.actor.team == Tuning.T
	var door := house.doors[lane % house.doors.size()]
	var lane_id := "NE" if north else "SE"
	var guard := _layout.center(lane_id)
	var watch := door.street()
	if lane == 1:
		guard = _layout.center("E") + Vector3(0, 0, -2.0 if north else 2.0)
	elif lane == 2:
		guard = _rules.extraction + Vector3(-4, 0, 4 if north else -4)
		watch = _layout.center("E")
	elif lane == 3:
		guard = _rules.extraction + Vector3(-3, 0, -5 if north else 5)
		watch = _layout.center(lane_id)
	elif lane == 4:
		guard = _layout.center("N" if north else "S")
	# Only CT bots have a friendly carrier. T can intercept the advertised
	# extraction route but receives no carrier handle or tracking updates.
	if bot.brain.level >= Tuning.EXPERT and lane == 0:
		guard = door.street()
		watch = door.inside() if defending else _layout.center(lane_id)
	if bot.brain.level == Tuning.AUTHORITY and lane == 1:
		var screen := _layout.building_at(Vector3(90, 0, 34 if north else 46))
		if screen:
			guard = screen.room(false)
			watch = _layout.center("E")
	bot.assign_post(_rules.extraction, _floor_post(bot, guard), 0, false, watch)


# Snap sentries to the same navigable floor as their chosen entrance.
func _floor_post(bot: BotController, point: Vector3) -> Vector3:
	return NavigationServer3D.map_get_closest_point(bot.actor.get_world_3d().navigation_map, point)


func update(tick: int, changed: bool) -> void:
	if changed or (assigned and assigned.actor.hp <= 0):
		deploy(tick)
	elif tick >= _next_review and assigned and _rules.carrier == HostageRules.NONE:
		# A teammate can take over a stalled approach. Never interrupt a hold.
		if _rules.progress[assigned.actor.actor_id] == 0 and (assigned.navigator.failed or assigned.navigator.stalled > 30):
			deploy(tick)
		_next_review = tick + _review_delay()


func _review_delay() -> int:
	return Tuning.HZ * (7 - assigned.brain.level if assigned else 6)
