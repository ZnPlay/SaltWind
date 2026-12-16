class_name WorldLight
extends Node3D

var sun: DirectionalLight3D


func build(quality: int) -> void:
	var env := Environment.new()
	var compat := RenderingServer.get_current_rendering_method() == "gl_compatibility"
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("296fba")
	sky_material.sky_horizon_color = Color("dce5df")
	sky_material.sky_curve = 0.20
	sky_material.sky_energy_multiplier = 0.95
	sky_material.ground_horizon_color = Color("f3dbc0")
	sky_material.ground_bottom_color = Color("d89660")
	sky_material.sun_angle_max = 9.0
	sky_material.sun_curve = 0.16
	sky.sky_material = sky_material
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c4def7")
	env.ambient_light_energy = 0.35 if compat else 0.45
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.tonemap_exposure = 0.88
	env.fog_enabled = true
	env.fog_light_color = Color("ffdbab")
	env.fog_density = 0.0028
	env.fog_sky_affect = 0.08
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-54, -36, 0)
	sun.light_color = Color("ffe6bc")
	sun.light_energy = 0.53 if compat else 0.95
	sun.light_angular_distance = 0.0
	sun.shadow_enabled = true
	sun.shadow_bias = 0.16
	sun.shadow_normal_bias = 2.1
	add_child(sun)
	apply_quality(quality)


func apply_quality(quality: int) -> void:
	sun.directional_shadow_mode = (DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if quality
		else DirectionalLight3D.SHADOW_ORTHOGONAL)
	sun.directional_shadow_max_distance = 48 if quality else 29
	sun.directional_shadow_blend_splits = quality > 0
	RenderingServer.directional_shadow_atlas_set_size(2048 if quality else 1024, false)
	get_viewport().msaa_3d = Viewport.MSAA_2X if quality else Viewport.MSAA_DISABLED
