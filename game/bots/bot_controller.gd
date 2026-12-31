class_name BotController
extends RefCounted

var actor: SaltActor
var navigator: SaltNavigator
var brain: BotBrain
var cmd := ActorCommand.new()
var patrol: PackedVector3Array
var lost_paths := 0
var initial_goal := Vector3.INF
var _last_chase := Vector3.INF
var post := Vector3.INF
var objective := Vector3.INF
var radius_squared := 0.0
var operator := false
var _rescue: HostageRules
var _device_layout: MarketLayout
var _retake: RetakeRoute
var radio: SquadRadio
var via := Vector3.INF
var watch := Vector3.INF
var lane := 0
var _sweep := PackedVector3Array()
var _next_sweep := 0


func _init(body: SaltActor, goals: PackedVector3Array, random_seed: int,
		difficulty: int = Tuning.MEDIUM) -> void:
	actor = body
	patrol = goals
	brain = BotBrain.new(random_seed, difficulty)
	navigator = SaltNavigator.new(actor)
	reset()


func reset() -> void:
	navigator.stop()
	initial_goal = Vector3.INF
	cmd.clear()
	cmd.yaw = actor.yaw
	cmd.pitch = 0.0
	brain.clear()
	post = Vector3.INF
	objective = Vector3.INF
	operator = false
	_device_layout = null
	_rescue = null
	_retake = null
	via = Vector3.INF
	watch = Vector3.INF
	_last_chase = Vector3.INF


func eliminated() -> void:
	reset()
	brain.state = BotBrain.State.OUT


# Tactical squads use mid, both sites and two distinct flanks.
# Demolition replaces these orders with round assignments.
func join_squad(channel: SquadRadio, layout: MarketLayout, deathmatch := true) -> void:
	radio = channel
	lane = actor.actor_id % 5
	if not deathmatch:
		return
	if lane == 0:
		var flank := -5.0 if actor.team == Tuning.T else 5.0
		initial_goal = layout.center("M") + Vector3(flank, 0, 0)
	elif lane < 3:
		initial_goal = layout.zone_center(lane - 1)
	else:
		initial_goal = layout.terraces[lane - 1].center() if actor.team == Tuning.T else layout.center("N" if lane == 3 else "S")
	if brain.level < Tuning.EXPERT:
		return
	# Deathmatch wings cross a building before taking an outdoor angle.
	# When no enemy has been seen, alternate streets with interior patrols.
	# Objective directors override these patrols for round-based modes.
	var west := actor.team == Tuning.T
	var north := lane in [1, 3]
	if lane == 0:
		_sweep = PackedVector3Array([layout.center("N"), layout.center("W"), layout.center("S"), layout.center("E")])
		return
	var near := layout.building_at(Vector3(21 if west else 90, 0, 33 if north else 46))
	var far := layout.building_at(Vector3(90 if west else 21, 0, 33 if north else 46))
	if not near or not far:
		return
	if lane >= 3:
		initial_goal = near.room(false)
	var left := layout.center("L" if north else "D")
	var right := layout.center("N" if north else "S")
	_sweep = PackedVector3Array([left if west else right, far.room(false), right if west else left, near.room(false)])
	if lane < 3:
		_next_sweep = 1


func assign_post(center: Vector3, guard: Vector3, radius: float, execute: bool,
		watch_point := Vector3.INF, route := Vector3.INF) -> void:
	objective = center
	radius_squared = radius * radius
	operator = execute
	_device_layout = null
	_rescue = null
	_retake = null
	post = center if execute and not radio and actor.team == Tuning.T else guard
	watch = watch_point
	via = route
	initial_goal = Vector3.INF
	navigator.intend(via if via.is_finite() else post)


func assign_rescue(rescue: HostageRules) -> void:
	assign_post(rescue.captive, rescue.captive, Tuning.RESCUE_RADIUS, true)
	_rescue = rescue


func assign_device(layout: MarketLayout, device: Vector3, approach: Vector3, jumps := PackedVector3Array()) -> void:
	assign_post(device, approach, Tuning.DISARM_RADIUS, true)
	_device_layout = layout
	if not jumps.is_empty():
		_retake = RetakeRoute.new(jumps)


func sample(tick: int) -> ActorCommand:
	cmd.clear()
	brain.advance(tick)
	if post.is_finite():
		_objective_step(tick)
		if cmd.interact or cmd.slot >= 0:
			return cmd
	elif brain.state == BotBrain.State.ENGAGE:
		_engage(tick)
	else:
		_roam(tick)
	var gear := actor.weapon
	if not operator and gear.slot == Weapons.Slot.BLADE and gear.magazines[gear.primary] > 0:
		cmd.slot = Weapons.Slot.PRIMARY
		return cmd
	if radio and not operator and not gear.busy():
		# A sidearm only helps if there are rounds left and a confirmed
		# close contact. Return to the primary once clear of immediate fire.
		if (gear.slot == Weapons.Slot.PRIMARY and gear.ammo == 0 and gear.magazines[Weapons.Kind.PISTOL] > 0
				and brain.state == BotBrain.State.ENGAGE and actor.eye().distance_squared_to(brain.last_point) < 144):
			cmd.slot = Weapons.Slot.SIDEARM
			return cmd
		if (gear.slot == Weapons.Slot.SIDEARM and not brain.visible and tick - brain.last_seen > 36
				and gear.reserves[gear.primary] > 0):
			cmd.slot = Weapons.Slot.PRIMARY
			return cmd
	if gear.kind != Weapons.Kind.KNIFE and gear.ammo == 0 and gear.reserve == 0:
		cmd.slot = gear.slot + 1
	elif gear.reserve > 0 and (gear.ammo == 0 or (gear.ammo < mini(8, Weapons.CAPACITY[gear.kind]) and not brain.visible)):
		cmd.reload_weapon = true
	if radio and not operator and (cmd.reload_weapon or gear.reload_left > 0):
		cmd.crouch = post.is_finite() and actor.position.distance_squared_to(post) < 3.24
	return cmd


func _objective_step(tick: int) -> void:
	var distance := actor.position.distance_squared_to(post)
	if via.is_finite() and (navigator.finished or actor.position.distance_squared_to(via) < 1.44):
		via = Vector3.INF
		navigator.intend(post)
	# Retake the actual panel, even when the closest reachable position
	# is just outside the site. Planters prefer cover further inside.
	var ready := false
	if operator:
		if _rescue:
			ready = _rescue.can_secure(actor)
		elif _device_layout:
			ready = actor.is_on_floor() and _device_layout.can_reach_device(actor.position, objective)
		else:
			var offset := actor.position - objective
			offset.y = 0.0
			var preferred := 0.68 if radio else 3.5 * 3.5
			ready = offset.length_squared() <= radius_squared and (
				distance < preferred or navigator.finished or navigator.stalled > 30)
	if ready:
		brain.state = BotBrain.State.INTERACT
		if not navigator.finished:
			navigator.stop()
		cmd.crouch = true
		cmd.interact = not actor.weapon.busy()
		return
	if _retake and _retake.advance(actor, navigator, cmd, objective):
		return
	if _device_layout and navigator.finished and distance <= 1.44:
		# The one-metre navigation inset omits narrow gaps between crates.
		# Walk the last stretch using the same body collision and reach check
		# as a player. Never grant interaction just for reaching the path end.
		var step := objective - actor.position
		var to_edge := post - actor.position
		if distance > 0.04 and to_edge.dot(objective - post) > 0.0:
			step = to_edge
		step.y = 0.0
		cmd.walk = true
		cmd.move = step.normalized()
		cmd.yaw = rotate_toward(cmd.yaw, atan2(-step.x, -step.z), Tuning.TURN_PER_TICK)
		return
	if navigator.failed:
		lost_paths += 1
		brain.state = BotBrain.State.REPLAN
		print("PATH_REPLAN tick=", tick, " actor=", actor.actor_id, " at=", actor.position, " goal=", navigator.goal)
		if _rescue or actor.carrying_hostage:
			navigator.intend(post)
		else:
			navigator.intend(brain.pick_goal(actor.position, patrol, navigator.goal))
	if brain.state == BotBrain.State.ENGAGE and not operator and not actor.carrying_hostage:
		_engage(tick)
		return
	if navigator.finished and (distance > 1.44 or operator):
		navigator.intend(post)
	if brain.state == BotBrain.State.ENGAGE:
		_engage(tick, true)
		cmd.move = navigator.next_direction()
		return
	cmd.move = navigator.next_direction()
	var look := cmd.move
	var shared := radio.read(tick) if radio else Vector3.INF
	var toward := brain.attention(tick)
	if cmd.move.is_zero_approx():
		if toward.is_finite():
			look = toward - actor.position
		elif shared.is_finite():
			look = shared - actor.position
		elif watch.is_finite():
			var arc := 0.34 * sin(tick * 0.026 + lane * 1.45)
			look = (watch - actor.position).rotated(Vector3.UP, arc)
			cmd.focus = true
		else:
			var aim := (1.0 if actor.team == Tuning.CT else -1.0) * PI * 0.5
			aim += 1.55 * sin(tick * 0.017 + actor.actor_id * 2.0)
			look = Vector3.FORWARD.rotated(Vector3.UP, aim)
	elif brain.level >= Tuning.EXPERT and toward.is_finite() and toward.distance_squared_to(actor.position) < 400:
		look = toward - actor.position
	elif shared.is_finite() and shared.distance_squared_to(actor.position) < 256:
		look = shared - actor.position
		cmd.focus = true
	elif brain.level == Tuning.AUTHORITY and distance < 49 and watch.is_finite() and not operator:
		look = watch - actor.position
		cmd.focus = true
	elif brain.level >= Tuning.EXPERT and distance > 22 * 22 and not actor.carrying_hostage:
		cmd.sprint = true
	_face_order(look, toward if toward.is_finite() else shared, tick)


func _face_order(look: Vector3, attention: Vector3, tick: int) -> void:
	var pitch := 0.0
	if brain.level >= Tuning.EXPERT and attention.is_finite():
		var cue := attention - actor.eye()
		if attention == brain.heard:
			cue.y += 1.2
		if cue.length_squared() < 400.0 and cue.length_squared() > 0.49:
			look = cue
			cmd.focus = true
			cmd.sprint = false
			# Approach a recent sound quietly. Operators keep moving at full
			# pace so a flank cannot delay an interaction indefinitely.
			if brain.level == Tuning.AUTHORITY and not operator and not actor.carrying_hostage:
				cmd.walk = attention == brain.heard and tick - brain.heard_tick < Tuning.HZ and cue.length_squared() < 81
			pitch = asin(clampf(cue.normalized().y, -1.0, 1.0))
	if absf(look.x) + absf(look.z) > 0.0001:
		cmd.yaw = rotate_toward(cmd.yaw, atan2(-look.x, -look.z), Tuning.TURN_PER_TICK)
	cmd.pitch = move_toward(cmd.pitch, pitch, Tuning.TURN_PER_TICK)


func _roam(tick: int) -> void:
	if navigator.failed:
		brain.state = BotBrain.State.REPLAN
		lost_paths += 1
		print("PATH_REPLAN tick=", tick, " actor=", actor.actor_id, " at=", actor.position, " goal=", navigator.goal)
		navigator.intend(brain.pick_goal(actor.position, patrol, navigator.goal))
		brain.state = BotBrain.State.ROAM
	if BotPerception.scheduled(actor.actor_id, tick):
		var chase := brain.attention(tick)
		if radio and not chase.is_finite() and not brain.visible:
			var signal_point := radio.read(tick)
			if signal_point.is_finite():
				chase = _approach(signal_point)
		if chase.is_finite():
			# Heard positions already refer to feet. Visual snapshots use the
			# torso, so project them near the correct deck before pathfinding.
			if chase == brain.last_point:
				chase.y = maxf(0.0, chase.y - 1.2)
			if chase.distance_squared_to(_last_chase) > 4.0 and chase.distance_squared_to(actor.position) > 4.0:
				var map := actor.get_world_3d().navigation_map
				navigator.intend(NavigationServer3D.map_get_closest_point(map, chase))
				_last_chase = chase
		elif not brain.visible:
			_last_chase = Vector3.INF
		if navigator.finished:
			var dest := initial_goal
			if not dest.is_finite():
				if not _sweep.is_empty() and brain.rng.randf() < (0.86 if brain.level == Tuning.AUTHORITY else 0.62):
					dest = _sweep[_next_sweep]
					_next_sweep = (_next_sweep + 1) % _sweep.size()
				else:
					dest = brain.pick_goal(actor.position, patrol)
			navigator.intend(dest)
			initial_goal = Vector3.INF
			brain.state = BotBrain.State.ROAM
	cmd.move = navigator.next_direction()
	var attention := brain.attention(tick)
	if not attention.is_finite() and radio:
		attention = radio.read(tick)
	if brain.level >= Tuning.EXPERT and not navigator.finished and not attention.is_finite():
		cmd.sprint = actor.position.distance_squared_to(navigator.goal) > 18 * 18
	_face_order(cmd.move, attention, tick)


func _approach(report: Vector3) -> Vector3:
	var dest := report
	dest.y = maxf(0, dest.y - 1.2)
	if lane >= 3:
		# The outside pair approach opposite sides of a reported position
		# rather than sending all five players down the same sightline.
		var line := (dest - actor.position).cross(Vector3.UP).normalized()
		dest += line * (4.0 if lane == 3 else -4.0)
	return dest


func _engage(tick: int, keep_path := false) -> void:
	if not keep_path and not navigator.finished:
		navigator.stop()
	var to_contact := brain.aim_point(tick) - actor.eye()
	var correction := actor.weapon.recoil * float(Tuning.RECOIL_CONTROL[brain.level])
	var desired_yaw := atan2(-to_contact.x, -to_contact.z) + brain.error.x - correction.x
	var desired_pitch := asin(clampf(to_contact.normalized().y, -1, 1)) + brain.error.y - correction.y
	cmd.yaw = rotate_toward(cmd.yaw, desired_yaw, Tuning.TURN_PER_TICK)
	cmd.pitch = move_toward(cmd.pitch, desired_pitch, Tuning.TURN_PER_TICK)
	var aligned := absf(angle_difference(cmd.yaw, desired_yaw)) < 0.015 and absf(cmd.pitch - desired_pitch) < 0.015
	var blade := actor.weapon.kind == Weapons.Kind.KNIFE
	cmd.focus = not blade
	cmd.fire = aligned and (to_contact.length() <= Weapons.REACH if blade else actor.weapon.ammo > 0)
	var tactical := brain.level >= Tuning.HARD and not blade
	var far := to_contact.length_squared() >= 9.0 * 9.0
	if tactical and far:
		# Keep the sight raised between bursts. A first sighting still has
		# to pass the same response gate as a close-range engagement.
		var settle := 3 if brain.level == Tuning.AUTHORITY else 5
		if brain.level >= Tuning.EXPERT and actor.weapon.kind == Weapons.Kind.SNIPER:
			# Allow the optic to settle before spending a single bolt-action
			# round at a distance. A pre-aimed guard is already steady.
			settle = 0 if actor.weapon.spread < 0.24 else 14
		cmd.fire = cmd.fire and tick >= brain.resume_fire and tick >= brain.response_at + settle
	cmd.trigger = cmd.fire and actor.weapon.cooldown <= 1
	if tick >= brain.change_side_at:
		brain.circle_sign = 1.0 if brain.rng.randi() % 2 == 0 else -1.0
		brain.change_side_at = tick + brain.rng.randi_range(26, 65)
	var horizontal := Vector3(to_contact.x, 0, to_contact.z)
	if blade:
		cmd.move = horizontal.normalized()
		return
	if tactical and far and not keep_path:
		# A short lateral step while the rifle settles. Brake for the next burst.
		if tick + 4 < brain.resume_fire or actor.weapon.reload_left > 0:
			cmd.move = horizontal.normalized().cross(Vector3.UP) * brain.circle_sign * 0.90
		else:
			cmd.walk = true
			# At range Authority brakes completely to remove movement spread.
			# Keep a standing sightline when the target is behind low cover.
			if brain.level < Tuning.AUTHORITY:
				cmd.move = horizontal.normalized().cross(Vector3.UP) * brain.circle_sign * 0.13
		return
	if brain.level == Tuning.AUTHORITY and not keep_path:
		cmd.walk = actor.weapon.cooldown <= 3
		cmd.move = horizontal.normalized().cross(Vector3.UP) * brain.circle_sign * (0.12 if cmd.walk else 0.79)
		return
	var approach := clampf((horizontal.length() - 5.0) / 9.0, -0.48, 1.0)
	cmd.move = horizontal.normalized() * approach + horizontal.normalized().cross(Vector3.UP) * brain.circle_sign * 0.35
