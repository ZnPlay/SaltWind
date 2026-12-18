extends SceneTree

# Rendered lifetime check. End the match by advancing its clock, then use
# the normal Results -> Replay signal. Do not count these as complete games.
const REPLAYS := 40
var main: Node


func _initialize() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Use an editor with an active renderer.")
		quit(2)
		return
	_check.call_deferred()


func _check() -> void:
	main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	main.prefs.data.mode = Tuning.TDM
	main.prefs.data.primary = Weapons.Kind.RIFLE
	main.prefs.data.quality = 0
	main.prefs.data.auto_scale = true
	main.prefs.data.difficulty = Tuning.MEDIUM
	main.start_match(Tuning.T, false, 42001)
	var previous: WeakRef
	var expected_nodes := {}
	for i in REPLAYS + 1:
		var game: MatchController = main.arena
		game.seed_value = 42001
		for step in 900:
			await physics_frame
			if game.phase != MatchController.Phase.LOADING:
				break
		if game.phase != MatchController.Phase.READY or game.actors.size() != 10 or game.bots.size() != 9:
			_fail("Failed to load the full team roster.")
			return
		if previous and previous.get_ref() != null:
			_fail("Previous arena is still alive.")
			return
		game.ready_left = 1
		await physics_frame
		if game.phase != MatchController.Phase.PLAYING:
			_fail("Failed to start the next match.")
			return
		game.tick = Tuning.GAME_TICKS - 1
		await physics_frame
		for frame in 12:
			await RenderingServer.frame_post_draw
		if not main.results or game.phase != MatchController.Phase.RESULTS or paused:
			_fail("Missing match result.")
			return
		if game.ended.get_connections().size() != 1 or main.results.replay.get_connections().size() != 1:
			_fail("An event was connected more or less than once.")
			return
		var tier := i % 3
		if not expected_nodes.has(tier):
			expected_nodes[tier] = get_node_count()
		if game.market._extras.size() != tier or not _meshes(tier):
			_fail("Unexpected active street or character detail.")
			return
		var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		if get_node_count() != expected_nodes[tier] or orphans != 0:
			_fail("Node or orphan count changed between results.")
			return
		_snapshot(i)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		previous = weakref(game)
		await process_frame
		if i < REPLAYS:
			# Exercise all three quality profiles and both primary weapons through the material
			# loader. The old map, normal maps and lightmap should be released.
			main.prefs.data.quality = (i + 1) % 3
			main.prefs.data.primary = (i + 1) % 2
			main.results.replay.emit()
	main.show_menu()
	for frame in 12:
		await RenderingServer.frame_post_draw
	if previous.get_ref() != null or main.arena or main.results or not main.menu or not _meshes(-1):
		_fail("Final session did not return to the menu.")
		return
	_snapshot(-1)
	print("All replays finished and released their previous arenas.")
	await process_frame
	main._quit(0)


# The hand meshes and both uniforms should be cached at exactly one quality
# level during play, and at no level when the player returns to the menu.
func _meshes(quality: int) -> bool:
	for name in ["ct_operator", "t_operator", "left", "right"]:
		for tier in 3:
			var path := "res://assets/kit/%s_%d.res" % [name, tier]
			if ResourceLoader.has_cached(path) != (tier == quality):
				printerr("Unexpected cache entry for ", path, " at quality ", quality)
				return false
	return true


func _snapshot(replays: int) -> void:
	var values := {
		"replays": replays, "nodes": get_node_count(),
		"street_layers": main.arena.market._extras.size() if replays >= 0 else 0,
		"primary": main.arena.player.weapon.primary if replays >= 0 else -1,
		"quality": main.prefs.data.quality if replays >= 0 else -1,
		"lightmap_cached": ResourceLoader.has_cached(MarketMap.BAKED_LIGHT),
		"wall_normal_cached": ResourceLoader.has_cached("res://assets/materials/lime_normal.jpg"),
		"street_normal_cached": ResourceLoader.has_cached("res://assets/materials/sett_normal.jpg"),
		"orphans": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		"objects": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		"resources": int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),
		"static_bytes": OS.get_static_memory_usage(),
		"video_bytes": int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)),
		"texture_bytes": int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)),
		"buffer_bytes": int(Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED)),
	}
	print("SNAP ", JSON.stringify(values))


func _fail(message: String) -> void:
	printerr("FAILED: ", message)
	main._quit(1)
