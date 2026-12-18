extends SceneTree

# A single, offline photograph of the game's meshes. No stage or second camera
# is instantiated in the shipped menu. The game uses only the finished JPEG.
const DEST := "res://assets/ui/whitewell.jpg"


func _initialize() -> void:
	if (
		DisplayServer.get_name() == "headless"
		or RenderingServer.get_current_rendering_method() != "forward_plus"
	):
		printerr("Use the editor build with --rendering-method forward_plus --resolution 2560x1440")
		quit(2)
		return
	_render.call_deferred()


func _render() -> void:
	var market: MarketMap = preload("res://game/maps/whitewell.tscn").instantiate()
	root.add_child(market)
	market.apply_quality(Preferences.Quality.HIGH)
	var lighting := WorldLight.new()
	root.add_child(lighting)
	lighting.build(Preferences.Quality.HIGH)
	var env := (lighting.get_child(0) as WorldEnvironment).environment
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.93
	env.adjustment_brightness = 1.018
	env.adjustment_contrast = 1.095
	var focus := CameraAttributesPractical.new()
	focus.dof_blur_far_enabled = true
	focus.dof_blur_far_distance = 1.95
	focus.dof_blur_far_transition = 12.0
	focus.dof_blur_amount = 0.089
	var lens := Camera3D.new()
	lens.attributes = focus
	lens.fov = 47
	root.add_child(lens)
	lens.current = true
	var lead := RunnerModel.new()
	var scout := RunnerModel.new()
	root.add_child(lead)
	root.add_child(scout)
	lead.build(Tuning.CT, Preferences.Quality.HIGH)
	scout.build(Tuning.CT, Preferences.Quality.HIGH)
	var fill := OmniLight3D.new()
	fill.light_color = Color("fee3c8")
	fill.light_energy = 0.86
	fill.omni_range = 3.6
	root.add_child(fill)
	var yaw := 0.17
	var origin := Vector3(65.0, 0.001, 20.11)
	lens.position = origin + Vector3.UP * 1.258
	lens.rotation = Vector3(0.093, yaw, 0)
	var b := Basis(Vector3.UP, yaw)
	fill.position = origin + b * Vector3(-0.25, 2.25, -0.3)
	lead.position = origin + b * Vector3(0.558, 0, -1.234)
	lead.respawn(yaw + 2.14)
	lead.pose(0, false, yaw + 2.14, 0, false, 0.012, 0, false, Vector3.ZERO, Weapons.Kind.RIFLE, 0, true)
	lead.reset_physics_interpolation()
	scout.position = origin + b * Vector3(-1.02, 0, -5.16)
	scout.respawn(yaw - 0.32)
	var travel := Vector3(0, 0, -0.088).rotated(Vector3.UP, yaw - 0.32)
	for i in 5:
		scout.pose(travel.length(), false, yaw - 0.32, 0, false, -0.076, 0, false,
			travel, Weapons.Kind.RIFLE, -1, true)
	scout.reset_physics_interpolation()
	for i in 5:
		await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	frame.resize(1920, 1080, Image.INTERPOLATE_LANCZOS)
	var status := frame.save_jpg(DEST, 0.947)
	print("COVER ", DEST, " ", error_string(status))
	quit(0 if status == OK else 1)
