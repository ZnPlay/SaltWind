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
	env.adjustment_brightness = 1.094
	env.adjustment_contrast = 1.095
	var focus := CameraAttributesPractical.new()
	focus.dof_blur_far_enabled = true
	focus.dof_blur_far_distance = 1.95
	focus.dof_blur_far_transition = 12.0
	focus.dof_blur_amount = 0.089
	var lens := Camera3D.new()
	lens.attributes = focus
	lens.fov = 51
	root.add_child(lens)
	lens.current = true
	var yaw := 1.47
	var origin := Vector3(102.2, 0.001, 39.84)
	lens.position = origin + Vector3.UP * 1.284
	lens.rotation = Vector3(0.059, yaw, 0)
	var b := Basis(Vector3.UP, yaw)
	var lead := RunnerModel.new()
	root.add_child(lead)
	lead.build(Tuning.CT)
	lead.set_full_shadows(true)
	lead.position = origin + b * Vector3(0.592, 0, -1.106)
	lead.pose(0, false, yaw + 0.976, 0, false, -0.105)
	lead.reset_physics_interpolation()
	var scout := RunnerModel.new()
	root.add_child(scout)
	scout.build(Tuning.CT)
	scout.set_full_shadows(true)
	scout.position = origin + b * Vector3(-0.589, 0, -5.17)
	for i in 9:
		scout.pose(0.098, false, yaw - 0.62, 0, false, -0.076)
	scout.reset_physics_interpolation()
	for i in 5:
		await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	frame.resize(1920, 1080, Image.INTERPOLATE_LANCZOS)
	var status := frame.save_jpg(DEST, 0.947)
	print("COVER ", DEST, " ", error_string(status))
	quit(0 if status == OK else 1)
