class_name MatchFeedback
extends Node3D

# Presentation has no access to AI memory and never changes simulation state.
const WIND := preload("res://assets/audio/wind.res")
const AIR_WAKES := [
	preload("res://assets/audio/rifle_wake.res"),
	preload("res://assets/audio/sniper_wake.res"),
	preload("res://assets/audio/pistol_wake.res"),
]
const WAKE_DB := [-18.0, -16.0, -20.0]
const FOOTING := preload("res://game/maps/baked/footing.res")
const LAND := preload("res://assets/audio/land.res")
const STEPS := [
	[preload("res://assets/audio/step.res"), preload("res://assets/audio/step_b.res"), preload("res://assets/audio/step_c.res")],
	[preload("res://assets/audio/grit.res"), preload("res://assets/audio/grit_b.res"), preload("res://assets/audio/grit_c.res")],
]
const REPORTS := [
	[preload("res://assets/audio/rifle.res"), preload("res://assets/audio/rifle_b.res"), preload("res://assets/audio/rifle_c.res")],
	[preload("res://assets/audio/sniper.res"), preload("res://assets/audio/sniper_b.res"), preload("res://assets/audio/sniper_c.res")],
	[preload("res://assets/audio/pistol.res"), preload("res://assets/audio/pistol_b.res"), preload("res://assets/audio/pistol_c.res")],
]
const ROOM_REPORTS := [
	[preload("res://assets/audio/rifle_room.res"), preload("res://assets/audio/rifle_room_b.res"), preload("res://assets/audio/rifle_room_c.res")],
	[preload("res://assets/audio/sniper_room.res"), preload("res://assets/audio/sniper_room_b.res"), preload("res://assets/audio/sniper_room_c.res")],
	[preload("res://assets/audio/pistol_room.res"), preload("res://assets/audio/pistol_room_b.res"), preload("res://assets/audio/pistol_room_c.res")],
]
const DISTANT_REPORTS := [
	preload("res://assets/audio/rifle_far.res"),
	preload("res://assets/audio/sniper_far.res"),
	preload("res://assets/audio/pistol_far.res"),
]
const FLYBYS := [
	preload("res://assets/audio/flyby.res"),
	preload("res://assets/audio/flyby_b.res"),
	preload("res://assets/audio/flyby_c.res"),
]
const FLYBY_RADIUS := 3.0
const HANDLING := [
	null, preload("res://assets/audio/equip.res"), preload("res://assets/audio/mag_out.res"),
	preload("res://assets/audio/mag_in.res"), preload("res://assets/audio/rack.res"),
	preload("res://assets/audio/empty.res"), preload("res://assets/audio/swing.res"),
	preload("res://assets/audio/bolt_open.res"), preload("res://assets/audio/bolt_close.res"),
	preload("res://assets/audio/loaded.res")
]
enum Surface { STONE, WOOD, SAND, VEST, HELMET }
enum Sound { STANDARD, GUNSHOT, FLYBY }
const UNIT_SIZE := [3.4, 8.5, 1.55]
const CONTACTS := [
	[preload("res://assets/audio/impact.res"), preload("res://assets/audio/impact_b.res"), preload("res://assets/audio/impact_c.res")],
	[preload("res://assets/audio/timber.res"), preload("res://assets/audio/timber_b.res"), preload("res://assets/audio/timber_c.res")],
	[preload("res://assets/audio/sand.res"), preload("res://assets/audio/sand_b.res"), preload("res://assets/audio/sand_c.res")],
	[preload("res://assets/audio/body.res"), preload("res://assets/audio/body_b.res"), preload("res://assets/audio/body_c.res")],
	[preload("res://assets/audio/helmet.res"), preload("res://assets/audio/helmet_b.res"), preload("res://assets/audio/helmet_c.res")],
]
const STRIKE := preload("res://assets/audio/strike.res")
const HIT := preload("res://assets/audio/hit.res")
const CREDIT := preload("res://assets/audio/credit.res")
const HURT := preload("res://assets/audio/hurt.res")
const OUT := preload("res://assets/audio/out.res")
const READY := preload("res://assets/audio/ready.res")
const SPAWN := preload("res://assets/audio/spawn.res")
const VICTORY := preload("res://assets/audio/victory.res")
const DEFEAT := preload("res://assets/audio/defeat.res")
const DRAW := preload("res://assets/audio/draw.res")
const DIAL := preload("res://assets/audio/dial.res")
const HOLD := preload("res://assets/audio/hold.res")
const COUNTDOWN := preload("res://assets/audio/countdown.res")
const AWAKEN := preload("res://assets/audio/awaken.res")
const REST := preload("res://assets/audio/rest.res")
const DETONATION := preload("res://assets/audio/detonation.wav")
const TRAIL_TIME := 0.112

var layout: MarketLayout
var impacts := SurfaceImpacts.new()
var spray: BloodSpray
var _quality: int = Preferences.Quality.LOW
var _wind := AudioStreamPlayer.new()
var _wake := AudioStreamPlayer.new()
var _spatial_wakes: Array[AudioStreamPlayer3D] = []
var _device := AudioStreamPlayer.new()
var _returns: Array[AudioStreamPlayer] = []
var _arrival := PackedInt32Array()
var _next_return := 0
var _world: Array[AudioStreamPlayer3D] = []
var _local: Array[AudioStreamPlayer] = []
var _trails: Array[MeshInstance3D] = []
var _remaining := PackedFloat32Array()
var _ribbons: Array[ShaderMaterial] = []
var _sound_path := PhysicsRayQueryParameters3D.new()
var _local_index := 0
var _world_index := 0
var _next_flyby := 0
var _trail_index := 0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_sound_path.collision_mask = Tuning.WORLD
	add_child(impacts)
	add_child(_wind)
	add_child(_wake)
	add_child(_device)
	set_physics_process(false)
	for i in 4:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_returns.append(voice)
		_arrival.append(0)
	_wind.stream = WIND
	_wind.volume_db = -22
	_wind.play()
	for i in 8:
		var local := AudioStreamPlayer.new()
		add_child(local)
		_local.append(local)
	for i in 20:
		var emitter := AudioStreamPlayer3D.new()
		add_child(emitter)
		_world.append(emitter)
	# One unpitched wake per shooter. Replaying it extends a burst to five
	# seconds after the last shot without stacking tails or stealing footsteps.
	for i in 10:
		var wake := AudioStreamPlayer3D.new()
		add_child(wake)
		_spatial_wakes.append(wake)
	# Ten shooters. A tracer expires before the shortest firing interval.
	set_process(false)
	var ribbon := QuadMesh.new()
	ribbon.size = Vector2(0.04, 1.0)
	for i in 10:
		var streak := MeshInstance3D.new()
		var material := ShaderMaterial.new()
		material.shader = preload("res://game/visual/tracer.gdshader")
		streak.material_override = material
		_ribbons.append(material)
		streak.mesh = ribbon
		streak.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		streak.extra_cull_margin = 0.12
		streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		streak.visible = false
		add_child(streak)
		_trails.append(streak)
		_remaining.append(0.0)


func apply_quality(quality: int) -> void:
	if quality == _quality:
		return
	_quality = quality
	if spray:
		spray.free()
		spray = null
	if quality != Preferences.Quality.LOW:
		spray = BloodSpray.new(quality)
		add_child(spray)
		spray.clear()


func clear_impacts() -> void:
	_next_flyby = 0
	_stop_wakes()
	impacts.clear()
	if spray:
		spray.clear()


func cue(sample: AudioStream, level := -5.0, pitch := 1.0) -> void:
	var voice := _local[_local_index]
	_local_index = (_local_index + 1) % _local.size()
	voice.stream = sample
	voice.volume_db = level
	voice.pitch_scale = pitch
	voice.play()


func _step(actor: SaltActor, tick: int) -> AudioStream:
	if actor.landed:
		return LAND
	var loose := _loose(actor.position) and (not layout or not layout.building_at(actor.position))
	# Offset the takes by foot and runner. Audio never consumes the shot RNG.
	var take := (tick / 13 + floori(actor.step_cycle) + actor.actor_id) % 3
	return STEPS[int(loose)][take]


func movement(actor: SaltActor, listener: SaltActor, fired: bool, tick: int) -> void:
	var pitch := 1.0 + 0.012 * ((tick + actor.actor_id) % 7 - 3)
	var gear := actor.weapon
	var shot := fired and gear.kind != Weapons.Kind.KNIFE
	var here := actor == listener
	if shot:
		# Select one premixed voice. The room response follows the muzzle
		# even when the listener is outside a door or watching a teammate.
		var report: AudioStream
		if not here and actor.position.distance_squared_to(listener.position) >= 12.0 * 12.0:
			report = DISTANT_REPORTS[gear.kind]
		elif layout and layout.building_at(actor.position):
			report = ROOM_REPORTS[gear.kind][gear.ammo % 3]
		else:
			report = REPORTS[gear.kind][gear.ammo % 3]
		if here:
			cue(report, -4.0, pitch)
			_wake.stream = AIR_WAKES[gear.kind]
			_wake.volume_db = WAKE_DB[gear.kind]
			_wake.play()
		else:
			_at(report, actor.eye(), listener, Tuning.HEARING, -6.0, pitch, Sound.GUNSHOT, actor)
	if here and gear.cue != Loadout.Cue.NONE:
		var gain := -5.0 if gear.cue == Loadout.Cue.LOADED else -8.0
		cue(HANDLING[gear.cue], gain, 1.12 if gear.kind == Weapons.Kind.PISTOL else 1.0)
	elif not here and gear.cue == Loadout.Cue.SLASH:
		_at(HANDLING[gear.cue], actor.eye(), listener, 8.0, -9.0, pitch)
	if actor.landed or actor.stepped:
		var level := -9.5 if actor.landed else (-12.0 if actor.sprinting else -15.0)
		if here:
			cue(_step(actor, tick), level, pitch)
		elif not shot:
			var reach := Tuning.HEARING * (0.70 if actor.sprinting or actor.landed else 0.52)
			_at(_step(actor, tick), actor.position + Vector3.UP * 0.18, listener, reach, level, pitch)


func _at(sample: AudioStream, point: Vector3, listener: SaltActor, distance: float,
		level: float, pitch: float, kind := Sound.STANDARD, shooter: SaltActor = null) -> bool:
	var ear := listener.eye()
	if point.distance_squared_to(ear) > distance * distance:
		return false
	# One world-only ray per audible event. A wall damps gunfire but
	# completely masks an air crack on its far side.
	_sound_path.from = ear
	_sound_path.to = point
	var blocked := not get_world_3d().direct_space_state.intersect_ray(_sound_path).is_empty()
	if blocked and kind == Sound.FLYBY:
		return false
	var emitter := _world[_world_index]
	_world_index = (_world_index + 1) % _world.size()
	emitter.stream = sample
	emitter.position = point
	# A shared voice may have just played a quiet footstep or a near miss.
	emitter.unit_size = UNIT_SIZE[kind]
	emitter.max_db = -6.0
	emitter.attenuation_filter_cutoff_hz = 1700.0 if blocked else 7500.0
	emitter.attenuation_filter_db = -26.0 if blocked else -11.0
	emitter.volume_db = level - (7.0 if blocked else 0.0)
	emitter.max_distance = distance
	emitter.pitch_scale = pitch
	emitter.play()
	if shooter and not blocked:
		# A near miss relocates this shooter's wake to the actual pass.
		var wake := _spatial_wakes[shooter.actor_id]
		wake.stream = AIR_WAKES[shooter.weapon.kind]
		wake.position = point
		wake.unit_size = emitter.unit_size
		wake.max_distance = distance
		wake.max_db = -17.0 if kind == Sound.FLYBY else -22.0
		wake.volume_db = -19.0 if kind == Sound.FLYBY else -25.0
		wake.play()
	return true


func _loose(point: Vector3) -> bool:
	var cell := Vector2i(floori(point.x), floori(point.z)) - MarketLayout.ORIGIN
	return layout != null and point.y < 0.1 and Rect2i(Vector2i.ZERO, FOOTING.get_size()).has_point(cell) \
		and FOOTING.get_bitv(cell)


func _surface(point: Vector3, normal: Vector3) -> Surface:
	if normal.y > 0.9 and _loose(point):
		return Surface.SAND
	if layout:
		# Probe just inside the struck face, including the far edge of a cover rect.
		var inside := point - normal * 0.01
		var cell := Vector2i(floori(inside.x), floori(inside.z))
		for feature in layout.cover:
			if inside.y < feature.base or inside.y > feature.base + feature.height or not feature.rect.has_point(cell):
				continue
			if feature.salt and normal.y < 0.9:
				return Surface.STONE
			return Surface.WOOD if feature.fabric or not feature.masonry else Surface.STONE
	return Surface.STONE


func flyby(shot: Dictionary, listener: SaltActor, tick: int) -> void:
	if tick < _next_flyby or shot.source == listener or shot.target == listener or listener.hp <= 0:
		return
	var ear := listener.eye()
	var origin: Vector3 = shot.origin
	var end: Vector3 = shot.point
	var closest := Geometry3D.get_closest_point_to_segment(ear, origin, end)
	var distance := closest.distance_to(ear)
	# Only the actual swept segment can pass the ear. A shot that hits
	# cover first, ends short or travels away from us has no flyby.
	if distance >= FLYBY_RADIUS or closest.distance_squared_to(origin) < 2.0 * 2.0 \
			or closest.distance_squared_to(end) < 0.4 * 0.4:
		return
	var source: SaltActor = shot.source
	var take := (source.actor_id + source.weapon.ammo) % FLYBYS.size()
	var pitch := 1.06 - 0.06 * distance
	if _at(FLYBYS[take], closest, listener, FLYBY_RADIUS, -5.5, pitch, Sound.FLYBY, source):
		# Bound a volley to one pass per 83 ms. The next AR shot remains audible.
		_next_flyby = tick + 5


func contact(shot: Dictionary, listener: SaltActor, tick: int) -> void:
	var source: SaltActor = shot.source
	var blade := source.weapon.kind == Weapons.Kind.KNIFE
	var pitch := 0.94 + float(tick % 7) * 0.02
	var distance := listener.eye().distance_to(shot.point)
	var civilian: bool = shot.get("hostage", false)
	if not shot.target and not civilian:
		if shot.normal.is_zero_approx():
			return
		if source == listener or distance <= 44.0:
			impacts.strike(shot.point, shot.normal, not blade)
	elif shot.target and spray and shot.target.team != listener.team and (source == listener or distance <= 32.0):
		# Only confirmed damage reaches this branch. Walls, friendly actors
		# and protected spawns never reveal a hit.
		spray.splash(shot.point, shot.normal, tick)
	if blade:
		_at(STRIKE, shot.point, listener, 9.0, -6.0, pitch)
		return
	if source != listener and distance > 18.0:
		return
	var surface: Surface
	if civilian:
		surface = Surface.VEST
	elif shot.target:
		surface = Surface.HELMET if shot.headshot else Surface.VEST
	else:
		surface = _surface(shot.point, shot.normal)
	var sound: AudioStream = CONTACTS[surface][(source.weapon.ammo + source.actor_id) % 3]
	if source == listener:
		# Return the player's own impact after the crack. The path has already
		# been traced. Only sound travels back, never delay damage or scoring.
		var i := _next_return
		_next_return = (i + 1) % _returns.size()
		_returns[i].stream = sound
		_returns[i].pitch_scale = pitch
		_returns[i].volume_db = (-3.0 if shot.target or civilian else -4.5) - minf(distance * 0.16, 12.0)
		_arrival[i] = clampi(2 + roundi(distance * Tuning.HZ / 343.0), 3, 11)
		set_physics_process(true)
	else:
		_at(sound, shot.point + shot.normal * 0.02, listener, 18.0, -5.0, pitch)


func _physics_process(_delta: float) -> void:
	var pending := false
	for i in _arrival.size():
		if _arrival[i] > 0:
			_arrival[i] -= 1
			if _arrival[i] == 0:
				_returns[i].play()
			else:
				pending = true
	if not pending:
		set_physics_process(false)


func streak(start: Vector3, end: Vector3) -> void:
	var segment := end - start
	var length := segment.length()
	if length < 0.075:
		return
	var index := _trail_index
	_trail_index = (index + 1) % _trails.size()
	var trail := _trails[index]
	var axes := Basis(Quaternion(Vector3.UP, segment / length))
	trail.transform = Transform3D(axes.scaled_local(Vector3(1, length, 1)), start.lerp(end, 0.5))
	_ribbons[index].set_shader_parameter("age", 0.0)
	_remaining[index] = TRAIL_TIME
	trail.visible = true
	set_process(true)


func _process(delta: float) -> void:
	var active := false
	for i in _remaining.size():
		if _remaining[i] <= 0.0:
			continue
		# Show a fresh tracer at least once on slow frames.
		_remaining[i] -= minf(delta, 0.016) if _remaining[i] >= TRAIL_TIME - 0.0001 else delta
		if _remaining[i] <= 0.0:
			_trails[i].hide()
		else:
			_ribbons[i].set_shader_parameter("age", 1.0 - _remaining[i] / TRAIL_TIME)
			active = true
	if not active:
		set_process(false)


func _signal_device(sample: AudioStream, gain: float, pitch := 1.0) -> void:
	_device.stream = sample
	_device.pitch_scale = pitch
	_device.volume_db = gain
	_device.play()


# Only personal progress and public round events are audible. The device plays
# on its own voice, so a volley cannot steal the countdown or defusal signal.
func objective(rules: DemolitionRules, previous: int, now: int, side: int) -> void:
	if rules.reason != DemolitionRules.Reason.NONE:
		_device.stop()
		if rules.detonated():
			_signal_device(DETONATION, -2.5)
		elif rules.reason == DemolitionRules.Reason.DISARMED:
			_signal_device(REST, -4.5)
		else:
			cue(VICTORY if rules.winner == side else DEFEAT)
		return
	var held := rules.progress[0]
	if held > 0 and (held == 1 or held % Tuning.HZ == 0):
		cue(HOLD, -10.0, 0.84 + 0.44 * held / rules.duration())
	var left := rules.deadline - now
	if rules.site < 0 or left <= 0:
		return
	if rules.site != previous:
		cue(AWAKEN, -7.0)
	var urgent := left <= 3 * Tuning.HZ
	var fast := left <= 10 * Tuning.HZ
	var interval := DemolitionRules.pulse_interval(left)
	if left % interval == 0:
		_signal_device(COUNTDOWN, -7.0 if fast else -9.0, 1.26 if urgent else (1.12 if fast else 1.0))


func _exit_tree() -> void:
	_stop_wakes()
	_stop_playback()


func _stop_wakes() -> void:
	_wake.stop()
	for wake in _spatial_wakes:
		wake.stop()


func _stop_playback() -> void:
	_wind.stop()
	_device.stop()
	_arrival.fill(0)
	set_physics_process(false)
	for voice in _returns:
		voice.stop()
	for emitter in _world:
		emitter.stop()
	for voice in _local:
		voice.stop()


func finish(winner: int, side: int) -> void:
	clear_impacts()
	_stop_playback()
	cue(DRAW if winner < 0 else (VICTORY if winner == side else DEFEAT))
