class_name MatchController
extends Node3D

signal load_failed(reason: String)
signal ended(serial: int)

const MARKET := preload("res://game/maps/whitewell.tscn")
const OfficeScale = preload("res://game/visual/office_scale.gd")
enum Phase { LOADING, READY, PLAYING, ROUND_END, RESULTS }

var practice := false
var benchmarking := false
var benchmark_status := "效能測試"
var market: MarketMap
var bots: Array[BotController] = []
var sounds: Array[Dictionary] = []
var seed_value := 42001
var loading_ticks := 0
var rules: MatchRules
var tdm: DeathmatchRules
var rounds: RoundRules
var demolition: DemolitionRules
var hostage: HostageRules
var rescue: RescueDirector
var _rescue_view: RescueView
var _hostage_zones: HostageZones
var _last_carrier := RoundRules.NONE
var director: ObjectiveDirector
var round_left := 0
var blast_position := Vector3.INF
var _blast: MarketParticles
var _dust: MarketParticles
var watching := -1
var _beacons: Array[ZoneBeacon] = []
var _site_intents := PackedInt32Array()
var _spawn_slots := PackedInt32Array()
var _controllers: Array[BotController] = []
var _radios := [SquadRadio.new(), SquadRadio.new()]
# Test-only player adapter uses exactly the movement and perception path of a teammate.
var automated_player := false
var allies_enabled := true
var levels := PackedInt32Array([Tuning.MEDIUM, Tuning.MEDIUM])
var spawns: SpawnSelector
var feed: Array[Dictionary] = []
var last_out := ""
var last_credit := ""
var credit_ticks := 0
var recovery_count := 0
var _emitters: Array[SaltActor] = []
var _directions := PackedVector3Array()
var phase := Phase.LOADING
var match_id: int
var tick := 0
var ready_left := Tuning.READY_TICKS
var team: int
var actors: Array[SaltActor] = []
var drops := FieldDrops.new()
var selected_primary := Weapons.Kind.RIFLE
var player: SaltActor
var controls: PlayerController
var prefs: Preferences
var camera: Camera3D
var equipment: FieldView
var light: WorldLight
var feedback: MatchFeedback
var hit_ticks := 0
var hurt_ticks := 0
var hurt_yaw := 0.0
var last_hit_was_out := false
var last_hit_was_head := false
var headshot_credit := false
var headshot_out := false
var show_scores := false
var pilot: Callable
var simulation_only := false
var _pending: Array[Dictionary] = []
var _office_scale: OfficeScale
var _shot_frame := preload("res://game/match/shot_frame.gd").new()


func setup(settings: Preferences, side: int, serial: int) -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	match_id = serial
	prefs = settings
	team = side
	allies_enabled = benchmarking or prefs.data.allies
	levels.fill(int(prefs.data.difficulty))
	controls = PlayerController.new(prefs)
	if not benchmarking:
		selected_primary = prefs.data.primary as Weapons.Kind
	simulation_only = DisplayServer.get_name() == "headless"


func _ready() -> void:
	if not simulation_only and not practice:
		# Present the loading screen before GPU resources and shaders are initialized.
		await RenderingServer.frame_post_draw
		_load_arena.call_deferred()
	else:
		_load_arena()


func _load_arena() -> void:
	if not is_inside_tree():
		return
	_setup_view()
	if practice:
		add_child(PracticeYard.new())
		player = _add_actor(team, "玩家", Vector3(0, 0.02, 8), 0.0)
		controls.reset(player.yaw)
		_add_actor(1 - team, "練習機", Vector3(0, 0.02, -4), PI)
		_add_actor(1 - team, "練習機", Vector3(-6, 0.02, -6), PI)
		phase = Phase.READY
		return
	market = MARKET.instantiate()
	add_child(market)
	market.apply_quality(prefs.data.quality)
	_configure_dust(prefs.data.quality)
	if feedback:
		feedback.layout = market.layout
	if not market.valid:
		load_failed.emit.call_deferred("地圖資料無法載入，請重新建置地圖。")


func _begin() -> void:
	var layout := market.layout
	var teams := PackedInt32Array()
	for side: int in [team, 1 - team]:
		for slot in 1 if side == team and not allies_enabled else 5:
			teams.append(side)
			_spawn_slots.append(slot)
	# Draw the room before placing either squad, including a solo T player.
	if prefs.data.mode == Tuning.HOSTAGE:
		hostage = HostageRules.new(match_id, teams, layout, seed_value)
	var initial := [layout.center("W" if team == Tuning.CT else "E"), layout.center("A"),
		layout.center("B"), layout.goals[2], layout.goals[5]]
	for id in teams.size():
		var side := teams[id]
		var slot := _spawn_slots[id]
		var title: String = "玩家" if id == 0 else Tuning.NAMES[side][slot]
		var actor := _add_actor(side, title, _start_point(side, slot), _start_yaw(side), slot == 4)
		if id == 0:
			player = actor
			if benchmarking:
				player.spawn(layout.center("W"), -PI * 0.5)
			controls.reset(player.yaw)
			continue
		var bot := BotController.new(actor, layout.goals, seed_value + id * 7919, levels[side])
		bot.initial_goal = initial[slot] if slot > 0 else layout.center("E" if team == Tuning.CT else "W")
		bots.append(bot)
	if automated_player:
		_controllers.append(BotController.new(player, layout.goals, seed_value, levels[team]))
	_controllers.append_array(bots)
	for bot in _controllers:
		if bot.brain.level >= Tuning.HARD:
			bot.join_squad(_radios[bot.actor.team], layout, prefs.data.mode == Tuning.TDM)
	if prefs.data.mode == Tuning.DEMOLITION:
		if benchmarking:
			demolition = preload("res://game/match/benchmark_demolition.gd").new(match_id, teams)
		else:
			demolition = DemolitionRules.new(match_id, teams)
		rounds = demolition
		rules = rounds
		_site_intents.resize(actors.size())
		director = ObjectiveDirector.new(layout, _controllers, seed_value)
		if not simulation_only:
			_blast = MarketParticles.new(true, prefs.data.quality)
			add_child(_blast)
			for index in 2:
				var beacon := ZoneBeacon.new()
				beacon.build(market.get_node("Zones").get_child(index), index, layout, prefs.data.quality)
				_beacons.append(beacon)
		_start_sites()
	elif hostage:
		rounds = hostage
		rules = rounds
		_site_intents.resize(actors.size())
		rescue = RescueDirector.new(layout, hostage, _controllers)
		_hostage_zones = HostageZones.new()
		market.add_child(_hostage_zones)
		if not simulation_only:
			_rescue_view = RescueView.new()
			market.add_child(_rescue_view)
			_rescue_view.build(hostage.extraction)
		_start_rescue()
	else:
		tdm = DeathmatchRules.new(match_id, teams)
		rules = tdm
	spawns = SpawnSelector.new(market, seed_value)
	phase = Phase.READY


func _start_point(side: int, slot: int) -> Vector3:
	if hostage and side == Tuning.T:
		return hostage.shelter.guard_start(hostage.captive, slot)
	return market.layout.starts[side][slot]


func _start_yaw(side: int) -> float:
	if hostage and side == Tuning.T:
		var entry := hostage.shelter.guard_direction()
		return atan2(-entry.x, -entry.z)
	return PI * 0.5 if side == Tuning.CT else -PI * 0.5


func _add_actor(side: int, title: String, at: Vector3, facing: float, sniper := false) -> SaltActor:
	var actor := SaltActor.new()
	actor.shot_seed = seed_value
	if actors.is_empty():
		actor.weapon.primary = selected_primary
	elif sniper:
		actor.weapon.primary = Weapons.Kind.SNIPER
	actor.configure(actors.size(), side, title, not actors.is_empty() and not simulation_only, prefs.data.quality)
	add_child(actor)
	actor.spawn(at, facing)
	if actor.model:
		actor.model.batch_skin = true
	actors.append(actor)
	return actor


func apply_quality(quality: int) -> void:
	_configure_scale(quality)
	if light:
		light.apply_quality(quality)
	if market:
		market.apply_quality(quality)
		_configure_dust(quality)
	if _blast:
		_blast.apply_quality(quality)
	if equipment:
		equipment.apply_quality(quality)
	if feedback:
		feedback.apply_quality(quality)
	for beacon in _beacons:
		beacon.apply_quality(quality)
	for actor in actors:
		if actor.model:
			actor.model.apply_quality(quality)


func _configure_dust(quality: int) -> void:
	if not camera:
		return
	if quality == Preferences.Quality.LOW:
		if _dust:
			_dust.free()
			_dust = null
	elif _dust:
		_dust.apply_quality(quality)
	else:
		_dust = MarketParticles.new(false, quality)
		camera.add_child(_dust)


func _configure_scale(quality: int) -> void:
	_office_scale = null
	if not simulation_only and not benchmarking and not prefs.transient:
		prefs.apply_scale(get_viewport())
		if quality == Preferences.Quality.LOW and prefs.data.auto_scale:
			_office_scale = OfficeScale.new()


func _setup_view() -> void:
	if simulation_only:
		return
	_configure_scale(prefs.data.quality)
	light = WorldLight.new()
	add_child(light)
	light.build(prefs.data.quality)
	camera = Camera3D.new()
	camera.near = 0.023
	camera.far = 185
	camera.fov = Tuning.FOV
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(camera)
	camera.current = true
	equipment = FieldView.new()
	camera.add_child(equipment)
	equipment.build(team, prefs.data.quality)
	feedback = MatchFeedback.new()
	add_child(feedback)
	feedback.apply_quality(prefs.data.quality)


func clear_input() -> void:
	drops.cancel()
	if hostage:
		hostage.progress[0] = 0
	controls.reset(controls.command.yaw, controls.command.pitch)
	show_scores = false
	if player:
		player.weapon.cancel_aim()
		player.reset_lean()
		_shot_frame.tick = -1
	if camera and player:
		camera.fov = Tuning.FOV
		if player.hp > 0:
			camera.rotation.z = 0.0
			camera.global_position = player.rendered_eye()
		equipment.update_view(player, 0.0, 0.0, 0.0, false, choosing_primary())
	Preferences.release_inputs()


func choosing_primary() -> bool:
	return not (automated_player or benchmarking or practice) and (phase == Phase.READY \
		or (phase == Phase.PLAYING and tdm != null and tdm.pending.has(0)))


func handle(event: InputEvent) -> void:
	if choosing_primary() and event.is_pressed() and not event.is_echo():
		for option in [Weapons.Kind.RIFLE, Weapons.Kind.SNIPER]:
			if event.is_action_pressed("sw_" + Weapons.SLOT_KEYS[option]):
				selected_primary = option
				if phase == Phase.READY and player.weapon.primary != option:
					player.weapon.primary = selected_primary
					player.weapon.reset(player.shot_seed + player.life * 7919)
					controls.weapon = selected_primary
				if feedback:
					feedback.cue(MatchFeedback.DIAL, -9.0)
				return
	if rounds and player.hp == 0 and phase == Phase.PLAYING and event is InputEventKey:
		if event.pressed and not event.echo:
			if event.keycode == KEY_LEFT:
				switch_view(-1)
			elif event.keycode == KEY_RIGHT:
				switch_view(1)
	elif phase in [Phase.READY, Phase.PLAYING] and player.hp > 0:
		controls.handle(event, phase == Phase.PLAYING)


func _process(delta: float) -> void:
	if phase == Phase.LOADING or phase == Phase.RESULTS:
		return
	show_scores = Input.is_action_pressed("sw_scores")
	controls.weapon = player.weapon.kind
	controls.selected_slot = player.weapon.slot
	if player.hp <= 0 or not player.weapon.can_aim() or phase != Phase.PLAYING:
		controls.command.focus = false
	var opening := controls.aim < 0.40
	controls.advance_view(delta, player.weapon.lowering_scope())
	if feedback and opening and controls.aim >= 0.40:
		feedback.cue(MatchFeedback.DIAL, -10.0)
	if not camera:
		return
	if phase == Phase.ROUND_END and blast_position.is_finite():
		_present_runners()
		return
	if rounds and player.hp == 0:
		_spectator_camera()
		_present_runners()
		return
	camera.global_position = player.rendered_eye()
	if phase == Phase.PLAYING and player.hp > 0 and not automated_player:
		var moving_worker := _hostage_zones if hostage and hostage.carrier >= 0 else null
		_shot_frame.capture(actors, camera.global_position, tick, moving_worker)
	camera.rotation = Vector3(clampf(controls.command.pitch + player.weapon.recoil.y,
		-Tuning.PITCH_LIMIT, Tuning.PITCH_LIMIT), controls.command.yaw + player.weapon.recoil.x,
		-player.rendered_lean() * HitZones.LEAN_ROLL)
	# Keep the scope housing out of the way as the eye approaches the optic.
	var zoom := controls.aim * controls.aim if player.weapon.kind == Weapons.Kind.SNIPER else controls.aim
	camera.fov = lerpf(Tuning.FOV, Weapons.FOV[player.weapon.kind], zoom)
	_present_runners()
	equipment.visible = player.hp > 0
	var progress := float(demolition.progress[0]) / demolition.duration() if demolition else 0.0
	var securing := hostage != null and hostage.progress[0] > 0
	equipment.update_view(player, controls.aim, delta, progress, drops.progress > 0 or securing, choosing_primary())
	if _office_scale and phase == Phase.PLAYING:
		var can_resize := controls.aim == 0.0 and not controls.command.focus and not controls.command.fire \
			and not controls.command.interact and not player.weapon.busy() and player.weapon.cooldown == 0 and progress == 0.0
		var ratio := _office_scale.sample(get_window().size, Time.get_ticks_usec(), can_resize)
		if ratio > 0.0:
			get_viewport().scaling_3d_scale = ratio


func _present_runners() -> void:
	var view := camera.global_transform
	if _dust:
		_dust.visible = market.layout.building_at(view.origin) == null
	var half_view := Vector2.INF
	if prefs.data.quality == Preferences.Quality.LOW:
		# One projection for the entire squad. Includes zoom and aspect ratio.
		var projection := camera.get_camera_projection()
		half_view = Vector2(1.0 / absf(projection.x.x), 1.0 / absf(projection.y.y))
	for actor in actors:
		if actor.model:
			actor.model.present(view, half_view)


func _physics_process(delta: float) -> void:
	if phase == Phase.LOADING:
		if not market:
			return
		loading_ticks += 1
		if market.navigation_ready():
			_begin()
		elif loading_ticks == Tuning.HZ * 10:
			load_failed.emit.call_deferred("導航未能就緒，請確認地圖完整。")
		return
	if phase == Phase.ROUND_END:
		round_left -= 1
		if round_left == 0:
			if rounds.match_over():
				_finish()
			else:
				_next_round()
		return
	if phase == Phase.READY:
		ready_left -= 1
		if ready_left == 0:
			phase = Phase.PLAYING
			if feedback:
				feedback.cue(MatchFeedback.READY)
		return
	if phase != Phase.PLAYING:
		return
	tick += 1
	if not drops.piles.is_empty():
		drops.expire(tick)
	if tdm and not tdm.pending.is_empty():
		_respawn()
	if not feed.is_empty() and tick >= feed[0].expires:
		feed.pop_front()
	credit_ticks = maxi(0, credit_ticks - 1)
	hit_ticks = maxi(0, hit_ticks - 1)
	hurt_ticks = maxi(0, hurt_ticks - 1)
	while not sounds.is_empty() and tick - sounds[0].tick > Tuning.THINK_EVERY:
		sounds.pop_front()
	if rounds:
		_site_intents.fill(RoundRules.NONE)
	var input_cmd: ActorCommand
	if player.hp > 0 and not automated_player:
		input_cmd = pilot.call(self) if pilot.is_valid() else controls.sample()
		_move(player, input_cmd, delta)
	for bot in _controllers:
		if bot.actor.hp <= 0:
			continue
		if BotPerception.scheduled(bot.actor.actor_id, tick):
			bot.brain.perceive(BotPerception.observe(bot.actor, actors, tick, bot.brain.level >= Tuning.HARD),
				BotPerception.listen(bot.actor, sounds, tick, bot.brain.level), tick)
			if bot.radio:
				bot.radio.report(bot.brain, tick)
		var cmd := bot.sample(tick)
		if hostage and cmd.fire and bot.actor.weapon.cooldown <= 1 and BotPerception.hostage_in_line(bot.actor, cmd):
			cmd.fire = false
			cmd.trigger = false
		if _move(bot.actor, cmd, delta):
			bot.brain.fired(bot.actor.weapon.kind, tick)
	for i in _emitters.size():
		emit_attack(_emitters[i], _directions[i])
	_emitters.clear()
	_directions.clear()
	resolve_attacks()
	if rounds:
		_resolve_objective()
	elif tdm and not benchmarking and tdm.finish_tick(tick):
		_finish()
		return
	if input_cmd and phase == Phase.PLAYING and drops.advance(player, input_cmd, tick):
		controls.weapon = player.weapon.kind
		controls.selected_slot = player.weapon.slot
		if feedback:
			feedback.cue(MatchFeedback.HANDLING[Loadout.Cue.DRAW if drops.duration == FieldDrops.SWAP_TICKS else Loadout.Cue.INSERT])
	for actor in actors:
		actor.protection = maxi(actor.protection - 1, 0)


func _move(actor: SaltActor, cmd: ActorCommand, delta: float) -> bool:
	var fired := actor.simulate(cmd, delta, actor != player or automated_player)
	if _hostage_zones and actor.carrying_hostage:
		_hostage_zones.follow(actor)
	if actor == player:
		controls.weapon = actor.weapon.kind
		controls.selected_slot = actor.weapon.slot
		if not actor.weapon.can_aim():
			controls.command.focus = false
	if rounds and cmd.interact and not cmd.loot and not actor.weapon.busy() \
			and not (fired or cmd.fire or cmd.trigger or cmd.reload_weapon or cmd.jump or cmd.slot >= 0) \
			and cmd.move.is_zero_approx() and actor.is_on_floor():
		if demolition:
			var zone := demolition.interaction_zone(market.layout, actor.position)
			if demolition.eligible(actor.team, zone):
				_site_intents[actor.actor_id] = zone
				if actor == player:
					controls.command.focus = false
					actor.weapon.cancel_aim()
		elif actor.team == Tuning.CT:
			# Rescue reach is validated once after all movement and damage.
			_site_intents[actor.actor_id] = 0
	if market and not _inside_or_recover(actor):
		actor.eliminate()
		_record_exit(actor, null)
		return false
	if fired and rules:
		rules.pulses[actor.actor_id] += 1
	if fired or actor.stepped or actor.landed:
		var gunshot := fired and actor.weapon.kind != Weapons.Kind.KNIFE
		var volume := 1.0 if gunshot else (0.70 if actor.sprinting or actor.landed else 0.52)
		sounds.append({"tick": tick, "point": actor.position, "team": actor.team, "radius": Tuning.HEARING * volume})
	if feedback and (fired or actor.stepped or actor.landed or actor.weapon.cue != Loadout.Cue.NONE):
		feedback.movement(actor, view_actor(), fired, tick)
	if fired:
		# A local shot samples the displayed positions before the bots move.
		# Damage still resolves together, so they can shoot back this tick.
		if actor == player and not automated_player and _shot_frame.applies(player, tick):
			_queue_contact(player, _shot_frame.trace(player, actors, actor.weapon.shot_direction))
		else:
			_emitters.append(actor)
			_directions.append(actor.weapon.shot_direction)
	return fired


# Calculate all contacts first. Disabling a defeated collider cannot change another
# actor's already committed attack in the same tick.
func emit_attack(source: SaltActor, direction: Vector3) -> void:
	_queue_contact(source, source.trace(direction))


func _queue_contact(source: SaltActor, contact: Dictionary) -> void:
	contact.source = source
	_pending.append(contact)
	if feedback and not contact.target and not contact.get("hostage", false):
		feedback.contact(contact, view_actor(), tick)
	if source == player and equipment:
		equipment.kick = 1.0
	if feedback and source.weapon.kind != Weapons.Kind.KNIFE:
		var start := equipment.emitter.global_position if source == player else source.model.hand.global_position
		feedback.streak(start, contact.point)
		feedback.flyby(contact, view_actor(), tick)


func resolve_attacks() -> void:
	for shot in _pending:
		var target: SaltActor = shot.target
		var source: SaltActor = shot.source
		if shot.get("hostage", false):
			if hostage.take_hit(match_id, rounds.round_id, tick, source.actor_id, shot.damage) and feedback:
				feedback.contact(shot, view_actor(), tick)
			continue
		# Keep the scripted camera alive. In single-life modes also keep
		# all nine bots in play instead of sending them to spectate.
		if benchmarking and target and (target == player or rounds) and target.hp <= shot.damage:
			target.hp = Tuning.HP
			# A single headshot can exceed max HP. Only the timed camera
			# run suppresses lethal damage to its persistent participants.
			shot.damage = mini(shot.damage, Tuning.HP - 1)
		if target and target.take_hit(source, shot.damage):
			if feedback:
				feedback.contact(shot, view_actor(), tick)
			if rules:
				rules.hits[source.actor_id] += 1
				if shot.headshot:
					rules.head_hits[source.actor_id] += 1
				if target.hp == 0:
					_record_exit(target, source, shot.headshot)
			if target == player:
				hurt_ticks = 20
				var to_attacker := source.position - player.position
				hurt_yaw = atan2(-to_attacker.x, -to_attacker.z)
				if feedback:
					feedback.cue(MatchFeedback.OUT if target.hp == 0 else MatchFeedback.HURT)
			if source == player:
				hit_ticks = 11
				last_hit_was_out = target.hp == 0
				last_hit_was_head = shot.headshot
				if feedback:
					feedback.cue(MatchFeedback.CREDIT if last_hit_was_out else MatchFeedback.HIT,
						-14.0 if last_hit_was_out else -19.0, 1.12 if last_hit_was_head else 1.0)
	_pending.clear()


func _record_exit(target: SaltActor, source: SaltActor, headshot := false) -> void:
	var credit := source.actor_id if source else -1
	var id := target.actor_id
	if not rules.record_exit(match_id, rules.round_id, tick, id, target.life, credit, headshot):
		return
	if id > 0:
		if source and not automated_player:
			drops.leave(target, tick, not simulation_only)
		bots[id - 1].eliminated()
	else:
		if automated_player:
			_controllers[0].eliminated()
		last_out = source.callsign if source else "出界"
		headshot_out = headshot
		clear_input()
	if source == player:
		credit_ticks = Tuning.HZ + 15
		last_credit = target.callsign
		headshot_credit = headshot
	feed.append({"source": credit, "victim": id, "headshot": headshot, "expires": tick + 4 * Tuning.HZ})
	if feed.size() > 4:
		feed.pop_front()


func _respawn() -> void:
	var reserved := PackedVector3Array()
	for id: int in tdm.due(tick):
		var actor := actors[id]
		var where := spawns.choose(actor.team, actors, reserved)
		if not where.is_finite():
			tdm.pending[id] = tick + Tuning.THINK_EVERY
			continue
		reserved.append(where)
		tdm.pending.erase(id)
		if actor == player:
			actor.weapon.primary = selected_primary
		actor.spawn(where, spawns.facing_at(where), true)
		if actor == player:
			controls.reset(actor.yaw)
			if automated_player:
				_controllers[0].reset()
			clear_input()
			hit_ticks = 0
			hurt_ticks = 0
			if feedback:
				feedback.cue(MatchFeedback.SPAWN)
		else:
			bots[id - 1].reset()


func _inside_or_recover(actor: SaltActor) -> bool:
	var p := actor.position
	if p.is_finite() and p.y >= -0.12 and market.layout.walkable(floori(p.x), floori(p.z)) \
			and (p.y < 4.4 or (p.y < 5.9 and market.layout.building_at(p) != null)):
		if actor.is_on_floor():
			actor.last_safe = p
		return true
	recovery_count += 1
	var safe := actor.last_safe
	if (not market.layout.fits(safe, Tuning.RADIUS - 0.015)
			or not spawns.vacant(safe, actors, PackedVector3Array(), actor.actor_id)):
		return false
	actor.position = safe
	actor.velocity = Vector3.ZERO
	actor.reset_physics_interpolation()
	return true


func time_left() -> int:
	var deadline := rounds.deadline if rounds else Tuning.GAME_TICKS
	return maxi(0, ceili((deadline - tick) / float(Tuning.HZ)))


func clock_text() -> String:
	var seconds := time_left()
	return "%02d:%02d" % [seconds / 60, seconds % 60]


func _start_rescue() -> void:
	_last_carrier = RoundRules.NONE
	rescue.deploy(tick)
	_hostage_zones.place(hostage)
	if _rescue_view:
		_rescue_view.place(hostage)


func _resolve_objective() -> void:
	var ended_round := _resolve_rescue() if hostage else _resolve_demolition()
	if player.hp == 0:
		if watching_rescue():
			if watching != hostage.carrier:
				_set_watch(hostage.carrier)
		elif (watching < 0 and rounds.remaining[team] > 0) or (watching >= 0 and actors[watching].hp <= 0):
			switch_view(1)
	if ended_round and benchmarking:
		drops.clear()
		# Keep timed camera runs continuous even after repeated extractions.
		if hostage:
			hostage.score.fill(0)
		rounds.next_round()
		if hostage:
			_start_rescue()
		else:
			_start_sites()
		return
	if ended_round:
		phase = Phase.ROUND_END
		round_left = Tuning.ROUND_BREAK
		clear_input()
		if demolition and demolition.detonated():
			_detonate()
		return
	if demolition:
		director.update(demolition.site, tick, demolition.device_position)


func _resolve_rescue() -> bool:
	var ended_round := hostage.finish_tick(match_id, rounds.round_id, tick, _site_intents, actors)
	var changed := _last_carrier != hostage.carrier
	if hostage.progress[0] > 0 or (changed and hostage.carrier == 0):
		controls.command.focus = false
		player.weapon.cancel_aim()
	if ended_round:
		_hostage_zones.collision_layer = 0
		if hostage.carrier >= 0:
			actors[hostage.carrier].carrying_hostage = false
		if _rescue_view and hostage.hp == 0:
			_rescue_view.retire()
		if feedback:
			feedback.cue(MatchFeedback.VICTORY if hostage.winner == team else MatchFeedback.DEFEAT)
		return true
	if changed:
		if hostage.carrier >= 0:
			_hostage_zones.follow(actors[hostage.carrier])
		else:
			_hostage_zones.place(hostage)
		if feedback:
			feedback.cue(MatchFeedback.SPAWN if hostage.carrier >= 0 else MatchFeedback.OUT)
	elif feedback and hostage.progress[0] == 1:
		feedback.cue(MatchFeedback.HOLD)
	if _rescue_view:
		if hostage.carrier >= 0:
			_rescue_view.follow(actors[hostage.carrier], view_actor())
		elif changed:
			_rescue_view.place(hostage)
	_last_carrier = hostage.carrier
	rescue.update(tick, changed)
	return false


func _resolve_demolition() -> bool:
	var previous := demolition.site
	var ended_round := demolition.finish_tick(match_id, demolition.round_id, tick, _site_intents)
	if previous == DemolitionRules.NONE and demolition.site >= 0:
		# Only the winner of the completed hold places a device. Synthetic
		# benchmark activations have no carrier and use the site center.
		var carrier := demolition.activated_by
		demolition.device_position = actors[carrier].position if carrier >= 0 else market.layout.zone_center(demolition.site)
	if feedback:
		feedback.objective(demolition, previous, tick, team)
	for beacon in _beacons:
		beacon.refresh(demolition.site, tick, demolition.device_position, demolition.deadline - tick)
	return ended_round


func _detonate() -> void:
	blast_position = demolition.device_position
	market.get_node("Zones").hide()
	if not _blast:
		return
	_blast.detonate(blast_position)
	equipment.hide()
	# A fixed shot keeps the explosion visible even from the other wing.
	# Probe only once at round end. Avoid clipping through cover or walls.
	var focus := blast_position + Vector3.UP * 0.38
	var eye := focus + Vector3.UP * 6.0 + Vector3.BACK * 0.6
	for i in 8:
		var away := Vector3.BACK.rotated(Vector3.UP, TAU * (i + 0.5) / 8.0)
		var candidate := focus + away * 6.8 + Vector3.UP * 3.8
		var ray := PhysicsRayQueryParameters3D.create(focus, candidate, Tuning.WORLD)
		if get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			eye = candidate
			break
	camera.global_position = eye
	camera.look_at(focus + Vector3.UP * 0.78)
	camera.reset_physics_interpolation()


func _start_sites() -> void:
	# All consumers see the same public draw before the first bot order.
	blast_position = Vector3.INF
	if _blast:
		_blast.clear()
	market.get_node("Zones").show()
	var layout := market.layout
	layout.select_sites(seed_value, demolition.round_id)
	for index in 2:
		var marker := market.get_node("Zones").get_child(index) as Node3D
		marker.position = layout.zone_center(index)
		marker.reset_physics_interpolation()
		if not simulation_only:
			_beacons[index].reset_site()
	director.start(tick)


func _next_round() -> void:
	if not rounds.next_round():
		return
	_set_watch(-1)
	drops.clear()
	player.weapon.primary = selected_primary
	if feedback:
		feedback.clear_impacts()
	for actor in actors:
		actor.spawn(_start_point(actor.team, _spawn_slots[actor.actor_id]), _start_yaw(actor.team))
	for bot in _controllers:
		bot.reset()
	for radio in _radios:
		radio.clear()
	if hostage:
		_start_rescue()
	else:
		_start_sites()
	ready_left = Tuning.READY_TICKS
	phase = Phase.READY
	controls.reset(player.yaw)
	clear_input()
	feed.clear()
	sounds.clear()
	hit_ticks = 0
	hurt_ticks = 0
	credit_ticks = 0
	last_credit = ""
	last_out = ""
	headshot_out = false
	headshot_credit = false


func _finish() -> void:
	drops.clear()
	# Stop shader updates before the results panel enters idle rendering.
	if _dust:
		_dust.clear()
	if _blast:
		_blast.clear()
	phase = Phase.RESULTS
	clear_input()
	if feedback:
		feedback.finish(rules.winner, team)
	ended.emit(match_id)


func view_actor() -> SaltActor:
	return actors[watching] if watching >= 0 else player


func watching_rescue() -> bool:
	return hostage != null and team == Tuning.T and hostage.remaining[Tuning.T] == 0


func switch_view(direction: int) -> void:
	if player.hp > 0 or not rounds or watching_rescue():
		return
	var start := maxi(0, watching)
	for i in range(1, actors.size() + 1):
		var id := posmod(start + i * direction, actors.size())
		if actors[id].team == team and actors[id].hp > 0:
			_set_watch(id)
			return
	_set_watch(-1)


func _set_watch(id: int) -> void:
	if watching >= 0 and actors[watching].model:
		actors[watching].model.visible = true
	watching = id
	if id >= 0 and actors[id].model:
		actors[id].model.visible = false
	if _rescue_view and hostage.hp > 0 and hostage.carrier >= 0:
		_rescue_view.follow(actors[hostage.carrier], view_actor())


func _spectator_camera() -> void:
	equipment.visible = false
	camera.fov = Tuning.FOV
	if watching >= 0:
		var subject := actors[watching]
		camera.global_position = subject.rendered_eye()
		camera.rotation = Vector3(subject.pitch, subject.yaw, -subject.rendered_lean() * HitZones.LEAN_ROLL)
	elif watching_rescue():
		# The first guard slot has clear sight of the captive on either floor.
		camera.global_position = _start_point(team, 0) + Vector3.UP * Tuning.EYE
		camera.look_at(hostage.captive + Vector3.UP * 0.86)
	elif demolition and demolition.site >= 0:
		var point := demolition.device_position
		var inward := market.layout.zone_center(demolition.site) - point
		inward.y = 0.0
		if inward.length_squared() < 0.01:
			inward = Vector3.BACK
		camera.global_position = point + inward.normalized() * 2.2 + Vector3.UP * 5.3
		camera.look_at(point + Vector3.UP * 0.5)
