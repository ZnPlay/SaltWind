class_name MatchFeedback
extends Node3D

# Presentation has no access to AI memory and never changes simulation state.
const WIND := preload("res://assets/audio/wind.res")
const STEP := preload("res://assets/audio/step.res")
const PULSE := preload("res://assets/audio/pulse.res")
const HIT := preload("res://assets/audio/hit.res")
const CREDIT := preload("res://assets/audio/credit.res")
const HURT := preload("res://assets/audio/hurt.res")
const OUT := preload("res://assets/audio/out.res")
const CHARGE := preload("res://assets/audio/charge.res")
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
const TRAIL_TIME := 0.064

var _wind := AudioStreamPlayer.new()
var _world: Array[AudioStreamPlayer3D] = []
var _local: Array[AudioStreamPlayer] = []
var _trails: Array[MeshInstance3D] = []
var _remaining := PackedFloat32Array()
var _colors: Array[StandardMaterial3D] = []
var _local_index := 0
var _world_index := 0
var _trail_index := 0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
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
	for tint: Color in [Color("c2dbea"), Color("ecc694")]:
		var material := StandardMaterial3D.new()
		material.albedo_color = tint
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_colors.append(material)
	# Ten actors, with at most one active streak per actor at a time.
	var shard := CylinderMesh.new()
	shard.radial_segments = 5
	shard.rings = 0
	shard.height = 1.0
	shard.top_radius = 0.009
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


func movement(actor: SaltActor, listener: SaltActor, fired: bool, tick: int) -> void:
	var pitch := 1.0 + 0.016 * ((tick + actor.actor_id) % 7 - 3)
	if actor == listener:
		if actor.stepped:
			cue(STEP, -11.0, pitch)
		if fired:
			cue(PULSE, -8.0, pitch)
		if actor.weapon.cue == Loadout.Cue.EJECT:
			cue(CHARGE, -6.0)
		return
	if not fired and not actor.stepped:
		return
	var distance := Tuning.HEARING if fired else Tuning.HEARING * 0.52
	if actor.position.distance_squared_to(listener.position) > distance * distance:
		return
	var emitter := _world[_world_index]
	_world_index = (_world_index + 1) % _world.size()
	emitter.stream = PULSE if fired else STEP
	emitter.position = actor.eye() if fired else actor.position
	emitter.volume_db = -9.0 if fired else -11.0
	emitter.max_distance = distance
	emitter.pitch_scale = pitch
	emitter.play()


func streak(start: Vector3, end: Vector3, side: int) -> void:
	var segment := end - start
	var length := segment.length()
	if length < 0.075:
		return
	var index := _trail_index
	_trail_index = (index + 1) % _trails.size()
	var trail := _trails[index]
	var axes := Basis(Quaternion(Vector3.UP, segment / length))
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
