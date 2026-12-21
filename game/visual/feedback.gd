class_name MatchFeedback
extends Node3D

# Presentation has no access to AI memory and never changes simulation state.
const WIND := preload("res://assets/audio/wind.res")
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
const HANDLING := [
	null, preload("res://assets/audio/equip.res"), preload("res://assets/audio/mag_out.res"),
	preload("res://assets/audio/mag_in.res"), preload("res://assets/audio/rack.res"),
	preload("res://assets/audio/empty.res"), preload("res://assets/audio/swing.res")
]
const IMPACT := preload("res://assets/audio/impact.res")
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
const EXPIRE := preload("res://assets/audio/expire.res")
const TRAIL_TIME := 0.036

var layout: MarketLayout
var impacts := SurfaceImpacts.new()
var _wind := AudioStreamPlayer.new()
var _world: Array[AudioStreamPlayer3D] = []
var _local: Array[AudioStreamPlayer] = []
var _trails: Array[MeshInstance3D] = []
var _remaining := PackedFloat32Array()
var _colors: Array[StandardMaterial3D] = []
var _sound_path := PhysicsRayQueryParameters3D.new()
var _local_index := 0
var _world_index := 0
var _trail_index := 0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_sound_path.collision_mask = Tuning.WORLD
	add_child(impacts)
	add_child(_wind)
	_wind.stream = WIND
	_wind.volume_db = -18
	_wind.play()
	for i in 8:
		var local := AudioStreamPlayer.new()
		add_child(local)
		_local.append(local)
	for i in 20:
		var emitter := AudioStreamPlayer3D.new()
		emitter.unit_size = 3.4
		emitter.max_db = -6.0
		add_child(emitter)
		_world.append(emitter)
	for tint: Color in [Color("f7d9a1"), Color("eab883")]:
		var material := StandardMaterial3D.new()
		material.albedo_color = tint
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_colors.append(material)
	# Ten actors, with at most one active streak per actor at a time.
	var shard := CylinderMesh.new()
	shard.radial_segments = 5
	shard.rings = 0
	shard.height = 1.0
	shard.top_radius = 0.005
	shard.bottom_radius = 0.002
	for i in 10:
		var streak := MeshInstance3D.new()
		streak.mesh = shard
		streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		streak.visible = false
		add_child(streak)
		_trails.append(streak)
		_remaining.append(0.0)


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
	var cell := Vector2i(floori(actor.position.x), floori(actor.position.z))
	var loose := layout != null and actor.position.y < 0.1 and Rect2i(Vector2i.ZERO,
		FOOTING.get_size()).has_point(cell) and FOOTING.get_bitv(cell)
	# Offset the takes by foot and runner. Audio never consumes the shot RNG.
	var take := (tick / 13 + floori(actor.step_cycle) + actor.actor_id) % 3
	return STEPS[int(loose)][take]


func movement(actor: SaltActor, listener: SaltActor, fired: bool, tick: int) -> void:
	var pitch := 1.0 + 0.012 * ((tick + actor.actor_id) % 7 - 3)
	var gear := actor.weapon
	var shot := fired and gear.kind != Weapons.Kind.KNIFE
	var here := actor == listener
	if shot:
		var report: AudioStream = REPORTS[gear.kind][gear.ammo % 3]
		if here:
			cue(report, -4.0, pitch)
		else:
			_at(report, actor.eye(), listener, Tuning.HEARING, -8.0, pitch)
	if here and gear.cue != Loadout.Cue.NONE:
		cue(HANDLING[gear.cue], -9.0, 1.12 if gear.kind == Weapons.Kind.PISTOL else 1.0)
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
		level: float, pitch: float) -> void:
	if point.distance_squared_to(listener.position) > distance * distance:
		return
	var emitter := _world[_world_index]
	_world_index = (_world_index + 1) % _world.size()
	emitter.stream = sample
	emitter.position = point
	# At most one world-only ray per audible event. A wall damps the
	# transient without changing the AI hearing rules or adding more voices.
	_sound_path.from = listener.eye()
	_sound_path.to = point
	var blocked := not get_world_3d().direct_space_state.intersect_ray(_sound_path).is_empty()
	emitter.attenuation_filter_cutoff_hz = 1700.0 if blocked else 7500.0
	emitter.attenuation_filter_db = -26.0 if blocked else -11.0
	emitter.volume_db = level - (7.0 if blocked else 0.0)
	emitter.max_distance = distance
	emitter.pitch_scale = pitch
	emitter.play()


func contact(shot: Dictionary, listener: SaltActor, tick: int) -> void:
	var source: SaltActor = shot.source
	var blade := source.weapon.kind == Weapons.Kind.KNIFE
	var pitch := 0.92 + float(tick % 7) * 0.026
	if shot.target:
		if blade:
			_at(STRIKE, shot.point, listener, 9.0, -6.0, pitch)
		return
	if shot.normal.is_zero_approx():
		return
	_at(IMPACT, shot.point + shot.normal * 0.02, listener, 13.0, -11.0, pitch)
	if source == listener or listener.position.distance_squared_to(shot.point) <= 44 * 44:
		impacts.strike(shot.point, shot.normal, not blade)



func streak(start: Vector3, end: Vector3, side: int) -> void:
	var segment := end - start
	var length := segment.length()
	if length < 0.075:
		return
	var index := _trail_index
	_trail_index = (index + 1) % _trails.size()
	var trail := _trails[index]
	var axes := Basis(Quaternion(Vector3.UP, segment / length))
	length = minf(length * 0.77, 6.5)
	start = end - axes.y * length
	trail.transform = Transform3D(axes.scaled_local(Vector3(1, length, 1)), start.lerp(end, 0.5))
	trail.material_override = _colors[side]
	_remaining[index] = TRAIL_TIME
	trail.visible = true


func _process(delta: float) -> void:
	for i in _remaining.size():
		if _remaining[i] <= 0.0:
			continue
		_remaining[i] -= minf(delta, 0.016) if _remaining[i] >= TRAIL_TIME - 0.0001 else delta
		var trail := _trails[i]
		if _remaining[i] <= 0.0:
			trail.visible = false
		else:
			var width := _remaining[i] / TRAIL_TIME
			trail.scale = Vector3(width, trail.scale.y, width)


# Only personal progress and public round events are audible.
func objective(rules: DemolitionRules, previous: int, now: int, side: int) -> void:
	if rules.reason != DemolitionRules.Reason.NONE:
		match rules.reason:
			DemolitionRules.Reason.DISARMED: cue(REST)
			DemolitionRules.Reason.EXPIRED: cue(EXPIRE)
			_: cue(VICTORY if rules.winner == side else DEFEAT)
		return
	if rules.site != previous:
		cue(AWAKEN)
		return
	var held := rules.progress[0]
	if held > 0 and (held == 1 or held % Tuning.HZ == 0):
		cue(HOLD, -10.0, 0.84 + 0.44 * held / rules.duration())
	var left := rules.deadline - now
	if rules.site >= 0 and left <= 10 * Tuning.HZ and left % Tuning.HZ == 0:
		cue(COUNTDOWN, -12.0, 1.18 if left <= 3 * Tuning.HZ else 1.0)


func _exit_tree() -> void:
	_stop_playback()


func _stop_playback() -> void:
	_wind.stop()
	for emitter in _world:
		emitter.stop()
	for voice in _local:
		voice.stop()


func finish(winner: int, side: int) -> void:
	_stop_playback()
	cue(DRAW if winner < 0 else (VICTORY if winner == side else DEFEAT))
