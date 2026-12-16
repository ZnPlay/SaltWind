class_name MatchController
extends Node3D

signal load_failed(reason: String)
signal ended(serial: int)

const MARKET := preload("res://game/maps/whitewell.tscn")
enum Phase { LOADING, READY, PLAYING, RESULTS }

var practice := false
var benchmarking := false
var benchmark_status := "效能測試"
var market: MarketMap
var bots: Array[BotController] = []
var sounds: Array[Dictionary] = []
var seed_value := 42001
var loading_ticks := 0
var rules: DeathmatchRules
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
var player: SaltActor
var controls: PlayerController
var prefs: Preferences
var camera: Camera3D
var glove: PulseGlove
var light: WorldLight
var feedback: MatchFeedback
var hit_ticks := 0
var hurt_ticks := 0
var last_hit_was_out := false
var show_scores := false
var pilot: Callable
var simulation_only := false
var _pending: Array[Dictionary] = []


func setup(settings: Preferences, side: int, serial: int) -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	match_id = serial
	prefs = settings
	team = side
	controls = PlayerController.new(prefs)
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
	market.show_medium_detail(prefs.data.quality > 0)
	if not market.valid:
		load_failed.emit.call_deferred("地圖資料無法載入，請重新建置地圖。")


func _begin() -> void:
	var layout := market.layout
	var facing := PI * 0.5 if team == Tuning.CT else -PI * 0.5
	player = _add_actor(team, "玩家", layout.starts[team][0], facing)
	if benchmarking:
		player.spawn(layout.center("W"), -PI * 0.5)
	controls.reset(player.yaw)
	var teams := PackedInt32Array([team])
	var initial := [layout.center("W" if team == Tuning.CT else "E"), layout.center("A"),
		layout.center("B"), layout.goals[2], layout.goals[5]]
	for side in [team, 1 - team]:
		for i in 5:
			if side == team and i == 0:
				continue
			var at := layout.starts[side][i]
			var actor := _add_actor(side, Tuning.NAMES[side][i], at, facing if side == team else -facing)
			teams.append(side)
			var bot := BotController.new(actor, layout.goals, seed_value + actor.actor_id * 7919)
			bot.initial_goal = initial[i] if i > 0 else layout.center("E" if team == Tuning.CT else "W")
			bots.append(bot)
	rules = DeathmatchRules.new(match_id, teams)
	spawns = SpawnSelector.new(market, seed_value)
	phase = Phase.READY


func _add_actor(side: int, title: String, at: Vector3, facing: float) -> SaltActor:
	var actor := SaltActor.new()
	actor.configure(actors.size(), side, title, not actors.is_empty() and not simulation_only)
	add_child(actor)
	actor.spawn(at, facing)
	actors.append(actor)
	return actor


func _setup_view() -> void:
	if simulation_only:
		return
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
	glove = PulseGlove.new()
	camera.add_child(glove)
	glove.build(team)
	feedback = MatchFeedback.new()
	add_child(feedback)


func clear_input() -> void:
	controls.reset(controls.command.yaw, controls.command.pitch)
	show_scores = false
	Preferences.release_inputs()


func handle(event: InputEvent) -> void:
	if phase in [Phase.READY, Phase.PLAYING] and player.hp > 0:
		controls.handle(event, phase == Phase.PLAYING)


func _process(delta: float) -> void:
	if phase == Phase.LOADING or phase == Phase.RESULTS:
		return
	show_scores = Input.is_action_pressed("sw_scores")
	if not camera:
		return
	camera.global_position = player.get_global_transform_interpolated().origin + Vector3.UP * player.eye_height
	camera.rotation = Vector3(controls.command.pitch, controls.command.yaw, 0)
	var focused := controls.command.focus and player.hp > 0
	camera.fov = move_toward(camera.fov, Tuning.FOCUS_FOV if focused else Tuning.FOV, delta * 190.0)
	glove.visible = player.hp > 0
	glove.update_view(player, focused, delta)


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
	if rules and not rules.pending.is_empty():
		_respawn()
	if not feed.is_empty() and tick >= feed[0].expires:
		feed.pop_front()
	credit_ticks = maxi(0, credit_ticks - 1)
	hit_ticks = maxi(0, hit_ticks - 1)
	hurt_ticks = maxi(0, hurt_ticks - 1)
	while not sounds.is_empty() and tick - sounds[0].tick > Tuning.THINK_EVERY:
		sounds.pop_front()
	if player.hp > 0:
		var input_cmd: ActorCommand = pilot.call(self) if pilot.is_valid() else controls.sample()
		_move(player, input_cmd, delta)
	for bot in bots:
		if bot.actor.hp <= 0:
			continue
		if BotPerception.scheduled(bot.actor.actor_id, tick):
			bot.brain.perceive(BotPerception.observe(bot.actor, actors, tick),
				BotPerception.listen(bot.actor, sounds, tick), tick)
		if _move(bot.actor, bot.sample(tick), delta):
			bot.brain.new_error()
	for i in _emitters.size():
		emit_pulse(_emitters[i], _directions[i])
	_emitters.clear()
	_directions.clear()
	resolve_pulses()
	if rules and not benchmarking and rules.finish_tick(tick):
		phase = Phase.RESULTS
		clear_input()
		if feedback:
			feedback.finish(rules.winner, team)
		ended.emit(match_id)
		return
	for actor in actors:
		actor.protection = maxi(actor.protection - 1, 0)


func _move(actor: SaltActor, cmd: ActorCommand, delta: float) -> bool:
	var fired := actor.simulate(cmd, delta)
	if market and not _inside_or_recover(actor):
		actor.eliminate()
		_record_exit(actor, null)
		return false
	if fired:
		_emitters.append(actor)
		_directions.append(cmd.forward())
		if rules:
			rules.pulses[actor.actor_id] += 1
	if fired or actor.stepped:
		sounds.append({"tick": tick, "point": actor.position, "team": actor.team,
			"radius": Tuning.HEARING if fired else Tuning.HEARING * 0.52})
	if feedback and (fired or actor.stepped or actor.charging == Tuning.CHARGE):
		feedback.movement(actor, player, fired, tick)
	return fired


# Calculate all contacts first. Disabling a defeated collider cannot change another
# actor's already committed pulse in the same tick.
func emit_pulse(source: SaltActor, direction: Vector3) -> void:
	var pulse := source.pulse_ray(direction)
	pulse.source = source
	_pending.append(pulse)
	if source == player and glove:
		glove.kick = 1.0
	if feedback:
		var start := glove.crystal.global_position if source == player else source.model.hand.global_position
		feedback.streak(start, pulse.point, source.team)


func resolve_pulses() -> void:
	for shot in _pending:
		var target: SaltActor = shot.target
		var source: SaltActor = shot.source
		# The performance camera must keep moving even during a full match.
		if benchmarking and target == player and target.hp <= Tuning.PULSE_VALUE:
			target.hp = Tuning.HP
		if target and target.take_hit(source):
			if rules:
				rules.hits[source.actor_id] += 1
				if target.hp == 0:
					_record_exit(target, source)
			if target == player:
				hurt_ticks = 16
				if feedback:
					feedback.cue(MatchFeedback.OUT if target.hp == 0 else MatchFeedback.HURT)
			if source == player:
				hit_ticks = 11
				last_hit_was_out = target.hp == 0
				if feedback:
					feedback.cue(MatchFeedback.CREDIT if last_hit_was_out else MatchFeedback.HIT)
	_pending.clear()


func _record_exit(target: SaltActor, source: SaltActor) -> void:
	var credit := source.actor_id if source else -1
	var id := target.actor_id
	if not rules.record_exit(match_id, DeathmatchRules.ROUND_ID, tick, id, target.life, credit):
		return
	if id > 0:
		bots[id - 1].eliminated()
	else:
		last_out = source.callsign if source else "出界"
		clear_input()
	if source == player:
		credit_ticks = Tuning.HZ + 15
		last_credit = target.callsign
	feed.append({"source": credit, "victim": id, "expires": tick + 4 * Tuning.HZ})
	if feed.size() > 4:
		feed.pop_front()


func _respawn() -> void:
	var reserved := PackedVector3Array()
	for id: int in rules.due(tick):
		var actor := actors[id]
		var where := spawns.choose(actor.team, actors, reserved)
		if not where.is_finite():
			rules.pending[id] = tick + Tuning.THINK_EVERY
			continue
		reserved.append(where)
		rules.pending.erase(id)
		actor.spawn(where, spawns.facing_at(where), true)
		if actor == player:
			controls.reset(actor.yaw)
			clear_input()
			hit_ticks = 0
			hurt_ticks = 0
			if feedback:
				feedback.cue(MatchFeedback.SPAWN)
		else:
			bots[id - 1].reset()


func _inside_or_recover(actor: SaltActor) -> bool:
	var p := actor.position
	if p.is_finite() and p.y >= -0.12 and p.y < 3.5 and market.layout.walkable(floori(p.x), floori(p.z)):
		if actor.is_on_floor():
			actor.last_safe = Vector3(p.x, 0.0, p.z)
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
	return maxi(0, ceili((Tuning.GAME_TICKS - tick) / float(Tuning.HZ)))


func clock_text() -> String:
	var seconds := time_left()
	return "%02d:%02d" % [seconds / 60, seconds % 60]
