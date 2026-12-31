class_name ObjectiveDirector
extends RefCounted

# Only allied controllers and public phase/site data enter a team's assignments.
# The chosen T destination is never used by CT while both sites are inactive.
const RETRY := 8 * Tuning.HZ
# Local Z points towards mid. One guard for each site can take the high road.
const POSTS := [Vector2(-5.5, -2.3), Vector2(5.5, 2.7), Vector2(-5.4, 2.8),
	Vector2(5.6, -2.8), Vector2(0.0, 5.6)]
# Whitewell sightlines. West and east are reversed for a defender and a
# retaker. Ground positions are deliberately outside the solid boxes.
const PLANT := {
	"A": Vector3(69, 0, 13.8), "B": Vector3(64, 0, 64.7),
	"A2": Vector3(37, 0, -11), "A3": Vector3(83, 0, -8),
	"B2": Vector3(39, 0, 86), "B3": Vector3(81, 0, 91)
}
# In order: eastern approach, cross-lane, western approach, close cover.
const GUARDS := {
	"A": [Vector3(73, 0, 15.9), Vector3(67.6, 0, 18.7), Vector3(62.8, 0, 12), Vector3(68.8, 0, 11.4)],
	"B": [Vector3(68.1, 0, 66.7), Vector3(63.1, 0, 60), Vector3(58, 0, 63.2), Vector3(62.8, 0, 68)],
	"A2": [Vector3(42, 0, -9), Vector3(36, 0, -3), Vector3(31, 0, -10), Vector3(36, 0, -12)],
	"A3": [Vector3(87, 0, -9), Vector3(83, 0, -3), Vector3(77, 0, -8), Vector3(82, 0, -12)],
	"B2": [Vector3(43, 0, 86), Vector3(38, 0, 83), Vector3(33, 0, 89), Vector3(38, 0, 90)],
	"B3": [Vector3(86, 0, 89), Vector3(80, 0, 83), Vector3(75, 0, 88), Vector3(79, 0, 92)]
}
# Interior waypoints along the six approach lanes. Each point lies in
# a public room with a second exit, never in an objective or spawn.
const COVERED := {
	"A": Vector3(20.5, 0, 33.5), "B": Vector3(20.5, 0, 46.5),
	"A2": Vector3(31.5, 0, 4.5), "A3": Vector3(31.5, 0, 4.5),
	"B2": Vector3(31.5, 0, 76.5), "B3": Vector3(31.5, 0, 76.5)
}
const SCREEN := {
	"A": Vector3(81.5, 0, 22.5), "B": Vector3(81.5, 0, 56.5),
	"A2": Vector3(90.5, 0, 34.5), "A3": Vector3(90.5, 0, 34.5),
	"B2": Vector3(90.5, 0, 45.5), "B3": Vector3(90.5, 0, 45.5)
}
# One sentry holds a real window. Each pair is a navigable position and
# the portion of the matching site visible above that sill.
const WINDOWS := {
	"A": [Vector3(83.2, 0, 9), Vector3(69, 0, 19)],
	"A2": [Vector3(49.2, 3.2, 2), Vector3(36, 0, -8)],
	"A3": [Vector3(70.8, 0, -14), Vector3(82, 0, -8)],
	"B": [Vector3(79.2, 3.2, 73), Vector3(63, 0, 65)],
	"B2": [Vector3(50.2, 3.2, 78), Vector3(37, 0, 87)],
	"B3": [Vector3(92.2, 3.2, 94), Vector3(80, 0, 88)]
}
var reserve: BotController
var rotations := 0
var _reinforcing := -1
var _rotate_after := 0
var layout: MarketLayout
var squads: Array[Array] = [[], []]
var chosen := 0
var _rng := RandomNumberGenerator.new()
var _paired_round := false
var _spread := true
var public_site := -2
var public_device := Vector3.INF
var _approach := Vector3.INF
var _jumps := PackedVector3Array()
var assigned: BotController
var handoffs := 0
var expired_tasks := 0
var _last_advance := 0
var _best_distance := INF
var _last_try := -100


func _init(data: MarketLayout, members: Array[BotController], match_seed: int) -> void:
	layout = data
	_rng.seed = match_seed
	for bot in members:
		squads[bot.actor.team].append(bot)


func start(now: int) -> void:
	# Pick the first site of each pair from the seed, then visit the other.
	# Assignments do not depend on score, player position or opposing roles.
	chosen = 1 - chosen if _paired_round else _rng.randi_range(0, 1)
	_paired_round = not _paired_round
	_spread = _rng.randi_range(0, 2) != 0
	assigned = null
	reserve = null
	_reinforcing = -1
	_rotate_after = now
	public_site = -2
	_last_try = now - Tuning.HZ
	update(-1, now)


func update(site: int, now: int, device := Vector3.INF) -> void:
	var side := Tuning.T if site < 0 else Tuning.CT
	var changed := public_site != site
	if changed:
		public_site = site
		public_device = device
		_jumps = PackedVector3Array()
		_approach = Vector3.INF
		if site >= 0:
			_jumps = RetakeRoute.for_panel(layout, device)
			_approach = _disarm_approach(device) if _jumps.is_empty() else _jumps[0]
	var target := layout.zone_center(chosen) if site < 0 else _approach
	if changed:
		assigned = null
		_assign(side, target, now)
		_position_team(1 - side)
		return
	if site < 0 and reserve and now % Tuning.THINK_EVERY == 0:
		_reinforce(now)
	if assigned == null:
		if now - _last_try >= Tuning.HZ:
			_assign(side, target, now)
		return
	if assigned.actor.hp <= 0 or assigned.navigator.failed:
		_assign(side, target, now)
		return
	if now % Tuning.THINK_EVERY != 0:
		return
	var distance := assigned.actor.position.distance_to(target)
	if distance < _best_distance - 0.7 or assigned.cmd.interact:
		_best_distance = distance
		_last_advance = now
	elif now - _last_advance >= RETRY:
		expired_tasks += 1
		print("TASK_RETRY tick=", now, " actor=", assigned.actor.actor_id, " site=", target)
		_assign(side, target, now)


# A carrier can stand closer to the edge of a ramp or crate than the
# navigation mesh allows. Pick a reachable side of the panel once per plant.
func _disarm_approach(device: Vector3) -> Vector3:
	if squads[Tuning.CT].is_empty():
		return device
	var defender: BotController = squads[Tuning.CT][0]
	var nav := defender.actor.get_world_3d().navigation_map
	var snapped := NavigationServer3D.map_get_closest_point(nav, device)
	if layout.can_reach_device(snapped, device):
		return snapped
	# At the foot of a ramp the Euclidean nearest point can be on the
	# upper deck. Prefer a ground-level approach to the final short walk.
	var best := snapped
	var cost := snapped.distance_to(device) + absf(snapped.y - device.y)
	for i in 12:
		var offset := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 12.0) * 1.1
		var candidate := NavigationServer3D.map_get_closest_point(nav, device + offset)
		if layout.can_reach_device(candidate, device):
			return candidate
		var price := candidate.distance_to(device) + absf(candidate.y - device.y)
		if price < cost:
			best = candidate
			cost = price
	return best


func _assign(side: int, target: Vector3, now: int) -> void:
	var previous := assigned
	var nearest := INF
	assigned = null
	_last_try = now
	for bot: BotController in squads[side]:
		if bot.actor.hp <= 0:
			continue
		var distance := bot.actor.position.distance_to(target)
		if bot == previous:
			distance += Tuning.MAP_LIMIT
		if distance >= nearest:
			continue
		var path := NavigationServer3D.map_get_path(bot.actor.get_world_3d().navigation_map,
			bot.actor.position, target, true)
		if not path.is_empty() and path[-1].distance_squared_to(target) < 1.0:
			nearest = distance
			assigned = bot
	if previous and assigned and previous != assigned:
		handoffs += 1
	_last_advance = now
	_best_distance = INF
	_position_team(side)


func _overwatch(site: int) -> Vector3:
	var id := layout.active_sites[site]
	if id == layout.source.zones[site]:
		return layout.terraces[site].center()
	return GUARDS[id][3]


func _position_team(side: int) -> void:
	var row := 0
	var support := 0
	for bot: BotController in squads[side]:
		if bot.actor.hp <= 0:
			continue
		if public_site >= 0 and bot == assigned:
			bot.assign_device(layout, public_device, _approach, _jumps)
			row += 1
			continue
		if bot.radio:
			_tactical_order(bot, row, support)
			if bot != assigned:
				support += 1
			row += 1
			continue
		var site := public_site
		if site < 0:
			if side == Tuning.CT:
				site = row % 2
			elif bot == assigned:
				site = chosen
			else:
				# Send one or two helpers to the other site, always leaving
				# the first helper with the selected courier.
				var other := support == 1 or (support == 3 and _spread)
				site = 1 - chosen if other else chosen
				support += 1
		var center := layout.zone_center(site)
		var id := layout.active_sites[site]
		var guard: Vector3
		var watch := Vector3.INF
		if side == Tuning.CT and public_site < 0:
			# Defend both outer lanes and both inner passages regardless
			# of the hidden target. A fifth defender covers the high ground.
			if row < 2:
				guard = GUARDS[id][0]
			elif row < 4:
				guard = GUARDS[id][1] if id != layout.source.zones[site] else layout.center("N" if site == 0 else "S")
			else:
				guard = _overwatch(site)
			watch = guard + Vector3(-11, 0, 0)
		elif id != layout.source.zones[site]:
			guard = GUARDS[id][row % 4]
		elif row == site:
			guard = _overwatch(site)
		else:
			var offset: Vector2 = POSTS[row % POSTS.size()]
			guard = center + Vector3(offset.x, 0, offset.y if site == 0 else -offset.y)
		bot.assign_post(center, guard, Tuning.PLANT_RADIUS, bot == assigned, watch)
		row += 1


func _tactical_order(bot: BotController, row: int, support: int) -> void:
	var attacking := bot.actor.team == Tuning.T
	var inactive := public_site < 0
	var site := public_site
	var slot := support
	var route := Vector3.INF
	if inactive:
		if attacking:
			# Three escorts arrive by two different routes. A fourth
			# teammate draws attention on the opposite lane if available.
			site = chosen if bot == assigned or support < 3 else 1 - chosen
			if support == 2 and bot != assigned and not bot.post.is_finite():
				if bot.brain.level >= Tuning.EXPERT:
					route = COVERED[layout.active_sites[site]]
				elif layout.active_sites[site] == layout.source.zones[site]:
					route = layout.center("L" if site == 0 else "D")
				else:
					route = layout.center("NX" if site == 0 else "SX")
		else:
			# The CT opening is identical regardless of the hidden T plan.
			site = row % 2
			slot = row / 2
			# Leave the first pair on their sites. With a human teammate
			# Authority still dispatches a fourth bot as a mobile reserve.
			if row == 4 or (row == 3 and squads[Tuning.CT].size() == 4 and bot.brain.level == Tuning.AUTHORITY):
				reserve = bot
				var mid := layout.center("M")
				bot.assign_post(mid, mid + Vector3(7, 0, 0), 0, false, mid)
				return
	var center := layout.zone_center(site)
	var watch := center + Vector3(13 if attacking else -13, 0, 0)
	var id := layout.active_sites[site]
	var guard := _overwatch(site)
	if bot == assigned:
		guard = PLANT[id]
	elif slot > 0:
		var point := (slot + 1) % 4 if attacking else (slot - 1) % 4
		guard = GUARDS[id][point]
		if point == 1:
			watch = center + Vector3(0, 0, 11 if site == 0 else -11)
	if inactive and not attacking and slot == 1 and bot.brain.level >= Tuning.EXPERT:
		route = SCREEN[id]
		guard = WINDOWS[id][0]
		watch = WINDOWS[id][1]
	if not inactive and bot.brain.level == Tuning.AUTHORITY and slot == 0:
		# Anchor on the public device itself instead of the site centre.
		# The second guard still covers the entrance to the lane.
		watch = public_device
	bot.assign_post(center, guard, Tuning.PLANT_RADIUS, bot == assigned, watch, route)


func _reinforce(now: int) -> void:
	if now < _rotate_after:
		return
	if reserve.actor.hp <= 0:
		# With at least three defenders, both sites can still keep one guard.
		# Retain the strongest tier's rotation after a reserve casualty.
		if reserve.brain.level != Tuning.AUTHORITY:
			reserve = null
			return
		var alive: Array[BotController] = []
		for teammate: BotController in squads[Tuning.CT]:
			if teammate.actor.hp > 0:
				alive.append(teammate)
		reserve = null
		if alive.size() < 3:
			return
		for i in alive.size():
			for j in i:
				if alive[i].objective == alive[j].objective:
					reserve = alive[i]
					_reinforcing = -1
					break
			if reserve:
				break
		if not reserve:
			return
	var signal_point := reserve.radio.read(now)
	if not signal_point.is_finite():
		return
	for site in 2:
		var center := layout.zone_center(site)
		var reach := 18.0 + 2.0 * (reserve.brain.level - Tuning.HARD)
		if site != _reinforcing and center.distance_squared_to(signal_point) < reach * reach:
			var id := layout.active_sites[site]
			var post: Vector3 = GUARDS[id][1]
			if reserve.brain.level == Tuning.AUTHORITY:
				# Cut off the reported side without duplicating the first
				# guard's eastern post. Reports have already aged on the radio.
				post = GUARDS[id][2 if signal_point.x < center.x else 1]
			reserve.assign_post(center, post, Tuning.PLANT_RADIUS, false, signal_point)
			_reinforcing = site
			_rotate_after = now + Tuning.HZ * (7 - reserve.brain.level)
			rotations += 1
			return
