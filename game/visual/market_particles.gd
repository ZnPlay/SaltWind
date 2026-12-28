class_name MarketParticles
extends MultiMeshInstance3D

# One shared quad and one draw per effect. The GPU derives position from
# stable seeds and the game clock. No per-grain nodes or physics queries.
const WIND := preload("res://game/visual/wind_dust.gdshader")
const BLAST := preload("res://game/visual/detonation.gdshader")
const NOISE := preload("res://game/visual/wind_noise.tres")
const DUST_COUNT := [0, 144, 288]
const BLAST_COUNT := [16, 36, 64]
var _surface := ShaderMaterial.new()
var _elapsed := 0.0
var _burst: bool


func _init(burst: bool, quality: int) -> void:
	_burst = burst
	name = "Detonation" if burst else "WindblownSand"
	_surface.shader = BLAST if burst else WIND
	_surface.set_shader_parameter("turbulence", NOISE)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.material = _surface
	multimesh = MultiMesh.new()
	multimesh.mesh = quad
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	apply_quality(quality)
	custom_aabb = AABB(Vector3.ONE * -12.0, Vector3.ONE * 24.0)
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	set_process(not burst)
	visible = not burst


func apply_quality(quality: int) -> void:
	var count: int = (BLAST_COUNT if _burst else DUST_COUNT)[quality]
	if multimesh.instance_count == count:
		return
	multimesh.instance_count = count
	var rng := RandomNumberGenerator.new()
	rng.seed = 7128
	for i in count:
		multimesh.set_instance_transform(i, Transform3D.IDENTITY)
		multimesh.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))


func _process(delta: float) -> void:
	_elapsed += delta
	_surface.set_shader_parameter("elapsed", _elapsed)


func detonate(point: Vector3) -> void:
	global_position = point
	_elapsed = 0.0
	_surface.set_shader_parameter("elapsed", _elapsed)
	show()
	set_process(true)


func clear() -> void:
	hide()
	set_process(false)
