class_name ObjectiveDirector
extends RefCounted

# Only allied controllers and public phase/site data enter a team's assignments.
# The chosen T destination is never used by CT while both sites are inactive.
const RETRY := 8 * Tuning.HZ
# Local Z points towards mid. One guard for each site can take the high road.
const POSTS := [Vector2(-5.5, -2.3), Vector2(5.5, 2.7), Vector2(-5.4, 2.8),
	Vector2(5.6, -2.8), Vector2(0.0, 5.6)]
var layout: MarketLayout
var squads: Array[Array] = [[], []]
var chosen := 0
var _rng := RandomNumberGenerator.new()
var _paired_round := false
var _spread := true
var public_site := -2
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
	public_site = -2
	_last_try = now - Tuning.HZ
	update(-1, now)


func update(site: int, now: int) -> void:
	var side := Tuning.T if site < 0 else Tuning.CT
	var target := layout.zone_center(chosen if site < 0 else site)
	if public_site != site:
		public_site = site
		assigned = null
		_assign(side, target, now)
		_position_team(1 - side)
		return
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


func _position_team(side: int) -> void:
	var row := 0
	var support := 0
	for bot: BotController in squads[side]:
		if bot.actor.hp <= 0:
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
		var offset: Vector2 = POSTS[row % POSTS.size()]
		var center := layout.zone_center(site)
		var guard := center + Vector3(offset.x, 0, offset.y if site == 0 else -offset.y)
		if row == site:
			guard = layout.terraces[site].center()
		bot.assign_post(center, guard, layout.source.zone_radius, bot == assigned)
		row += 1
