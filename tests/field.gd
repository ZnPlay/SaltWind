extends "res://tests/suite.gd"

var main: Node
var game: MatchController


func run() -> bool:
	_legacy()
	main = (load("res://game/main.tscn") as PackedScene).instantiate()
	tree.root.add_child(main)
	await _rounds()
	await _field()
	await _interruptions()
	await _movement()
	main.show_menu()
	main.queue_free()
	await tree.process_frame
	return true


func _legacy() -> void:
	var prefs := Preferences.new()
	var path := "user://test-field-keys.json"
	for custom in [false, true]:
		var old: Dictionary = Preferences.DEFAULTS.duplicate(true)
		old.version = 3
		old.keys.erase("sprint")
		old.keys.erase("lean_left")
		old.keys.erase("lean_right")
		old.keys.erase("loot")
		old.keys.walk = KEY_SHIFT
		if custom:
			old.keys.use = KEY_F
			old.keys.charge = KEY_CTRL
			old.keys.forward = KEY_Q
			old.keys.crouch = KEY_E
			old.keys.jump = KEY_G
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(JSON.stringify(old))
		f.close()
		prefs.load_file(path)
		var keys: Dictionary = prefs.data.keys
		check(prefs.last_backup.is_empty() and prefs._valid(prefs.data), "Valid v3 migration %s" % custom)
		if custom:
			check(keys.use == KEY_F and keys.walk == KEY_SHIFT and keys.charge == KEY_CTRL
				and keys.loot != KEY_F and keys.sprint != KEY_SHIFT, "Keep bound F and Ctrl")
		else:
			check(keys.walk == KEY_CTRL and keys.sprint == KEY_SHIFT and keys.loot == KEY_F, "New defaults")
			continue
		check(keys.forward == KEY_Q and keys.crouch == KEY_E and keys.jump == KEY_G
			and keys.lean_left != KEY_Q and keys.lean_right != KEY_E, "Custom Q, E, G win on upgrade")
		keys.lean_left = KEY_Z
		keys.lean_right = -MOUSE_BUTTON_XBUTTON1
		check(prefs.save_file(path) == OK, "Save keyboard and mouse lean bindings")
		var disk: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		disk.erase("lean_hold")
		f = FileAccess.open(path, FileAccess.WRITE)
		f.store_string(JSON.stringify(disk))
		f.close()
		prefs.load_file(path)
		check(disk.keys.size() == 17 and prefs.data.keys == keys and prefs.last_backup.is_empty() and not prefs.data.lean_hold,
			"Existing custom bindings survive the switch to toggle lean")
		prefs.apply(tree.root, false)
		var controls := PlayerController.new(prefs)
		var mouse := InputEventMouseButton.new()
		mouse.button_index = MOUSE_BUTTON_XBUTTON1
		mouse.pressed = true
		controls.handle(mouse, true)
		mouse.pressed = false
		controls.handle(mouse, true)
		check(controls.sample().lean == 1, "Rebound mouse button toggles lean on press only")
		var key := InputEventKey.new()
		key.physical_keycode = KEY_Z
		key.pressed = true
		controls.handle(key, true)
		check(controls.sample().lean == -1, "Rebound physical key switches sides")
	DirAccess.remove_absolute(path)


func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	game.handle(event)


func _start(mode: int, side: int) -> void:
	main.prefs.data.mode = mode
	main.prefs.data.primary = Weapons.Kind.RIFLE
	main.start_match(side, false, seed_value)
	game = main.arena
	await frames(8)
	# Keep bot inventories, hit zones and respawns intact while freezing AI.
	game._controllers.clear()
	check(game.phase == MatchController.Phase.READY and game.choosing_primary(), "Loadout window on spawn %d" % mode)
	for team in 2:
		var count := 0
		for bot in game.bots:
			if bot.actor.team == team and bot.actor.weapon.primary == Weapons.Kind.SNIPER:
				count += 1
		check(count == 1, "One sniper on team %d" % team)


func _kill(id: int, by: int) -> void:
	var pawn := game.actors[id]
	pawn.eliminate()
	game._record_exit(pawn, game.actors[by])


func _rounds() -> void:
	await _start(Tuning.DEMOLITION, Tuning.T)
	_key(KEY_2)
	check(game.player.weapon.kind == Weapons.Kind.SNIPER and game.controls.queued_slot == -1,
		"Ready selection never changes the active slot to sidearm")
	game.ready_left = 1
	await frames(5)
	# A hold cannot keep a pile alive or finish on its last tick.
	var field := game.drops
	field.leave(game.actors[9], game.tick, true)
	var drop := field.piles[0]
	check(drop.expires == game.tick + 3600, "Demolition drops last exactly one active minute")
	field.expire(drop.expires - 1)
	check(field.piles.size() == 1, "One tick before expiry the weapon remains")
	field.target = drop
	field.progress = FieldDrops.SWAP_TICKS - 1
	drop.expires = game.tick + 1
	Input.action_press("sw_loot")
	await frames(1)
	check(field.piles.is_empty() and field.target == null and field.progress == 0
		and not field._released and game.player.weapon.kind == Weapons.Kind.SNIPER,
		"Expiry cancels a held pickup on its last tick")
	Input.action_release("sw_loot")
	for id in range(5, 10):
		_kill(id, 0)
	await frames(1)
	check(game.phase == MatchController.Phase.ROUND_END and game.drops.piles.size() == 5, "Five distinct enemy drops")
	check(not game.blast_position.is_finite() and game.market.get_node("Zones").visible
		and game.demolition.winner == Tuning.T and game.demolition.activations == 0,
		"Eliminating CT before a plant never cuts to a blast")
	game.round_left = 1
	await frames(1)
	check(not game.blast_position.is_finite() and game.market.get_node("Zones").visible, "No blast carried into the next round")
	check(game.drops.piles.is_empty() and game.choosing_primary() and game.player.weapon.kind == Weapons.Kind.SNIPER,
		"Fresh round keeps choice and clears old piles")
	_key(KEY_1)
	check(game.player.weapon.kind == Weapons.Kind.RIFLE, "Reselect in second demolition round")
	game.ready_left = 1
	await frames(3)
	_key(KEY_2)
	await frames(1)
	check(game.player.weapon.kind == Weapons.Kind.PISTOL and not game.choosing_primary(), "Live hotkeys still switch slots")
	game.player.position = game.market.layout.zone_center(0)
	await frames(Weapons.DRAW[Weapons.Kind.PISTOL])
	Input.action_press("sw_use")
	await frames(Tuning.ACTIVATE)
	Input.action_release("sw_use")
	check(game.demolition.activated_by == 0, "Second round has a live plant")
	for id in range(5, 10):
		_kill(id, 0)
	await frames(1)
	check(game.phase == MatchController.Phase.ROUND_END and game.demolition.winner == Tuning.T
		and game.demolition.deadline > game.tick and not game.blast_position.is_finite()
		and game.market.get_node("Zones").visible, "Post-plant CT elimination does not detonate early")


func _field() -> void:
	await _start(Tuning.TDM, Tuning.CT)
	game.ready_left = 1
	await frames(6)
	var player := game.player
	var gear := player.weapon
	var field := game.drops
	var ally := game.actors[4]
	ally.position = player.position + Vector3.LEFT * 1.25
	ally.weapon.magazines[1] = 2
	ally.weapon.reserves[1] = 7
	gear.magazines[0] = 11
	gear.reserves[0] = 35
	_kill(4, 6)
	game._record_exit(ally, game.actors[6])
	check(field.piles.size() == 1, "Duplicate exit ignored")
	Input.action_press("sw_loot")
	await frames(61)
	check(field.progress == 61 and field.target.loaded == 2, "Hold F to scavenge a teammate")
	Input.action_release("sw_loot")
	await frames(1)
	check(field.progress == 0 and gear.kind == 0, "Release cancels progress")
	Input.action_press("sw_loot")
	await frames(9)
	main.pause_game()
	check(field.progress == 0, "Pause cancels pickup")
	main.resume_game()
	Input.action_press("sw_loot")
	await frames(179)
	check(field.progress == 179 and gear.kind == 0 and ally.hp > 0, "No swap at 179 ticks despite respawn")
	await frames(1)
	check(gear.primary == 1 and gear.kind == 1 and gear.ammo == 2 and gear.reserve == 7
		and gear.draw_left == Weapons.DRAW[1], "Swap at exactly three seconds with original ammo")
	check(field.piles[0].primary == 0 and field.piles[0].loaded == 11 and field.piles[0].spare == 35,
		"Old gun stays in the world with its actual rounds")
	await frames(186)
	check(gear.kind == 1 and field.progress == 0, "One transaction per hold")
	Input.action_release("sw_loot")
	field.clear()
	await frames(1)
	var enemy := game.actors[9]
	enemy.position = player.position + Vector3.LEFT * 1.35
	enemy.weapon.magazines[1] = 3
	enemy.weapon.reserves[1] = 6
	_kill(9, 0)
	Input.action_press("sw_loot")
	await frames(75)
	Input.action_press("sw_right")
	await frames(1)
	Input.action_release("sw_right")
	check(field.progress == 0 and gear.reserve == 7, "Moving resets the timer")
	await frames(299)
	check(field.progress == 299 and gear.reserve == 7, "No refill at 299 ticks")
	await frames(1)
	check(gear.reserve == 15 and gear.ammo == 2 and field.piles[0].loaded == 1 and field.piles[0].spare == 0,
		"At five seconds only transfer what fits, never reload the magazine")
	Input.action_release("sw_loot")
	await frames(1)
	Input.action_press("sw_loot")
	await frames(3)
	check(field.progress == 0, "Full reserve leaves the pile intact")
	Input.action_release("sw_loot")
	_key(KEY_2)
	await frames(17)
	gear.reserves[2] = 0
	Input.action_press("sw_loot")
	await frames(300)
	check(gear.kind == 2 and gear.reserve == 48 and field.piles[0].pistol_rounds == 12,
		"Sidearm takes only matching pistol rounds")
	Input.action_release("sw_loot")
	_kill(0, 5)
	check(game.choosing_primary() and field.piles.size() == 1, "No farming a player's own death")
	_key(KEY_2)
	await frames(Tuning.RESPAWN)
	check(player.hp > 0 and gear.kind == 1 and gear.ammo == 5 and gear.reserve == 15, "TDM respawn uses new selection")
	check(not game.choosing_primary(), "No loadout change after respawn")


func _interruptions() -> void:
	await _start(Tuning.TDM, Tuning.CT)
	game.ready_left = 1
	await frames(6)
	var field := game.drops
	var player := game.player
	var enemy := game.actors[9]
	enemy.position = player.position + Vector3.LEFT * 1.22
	enemy.weapon.magazines[Weapons.Kind.SNIPER] = 0
	enemy.weapon.reserves[Weapons.Kind.SNIPER] = 4
	_kill(9, 1)
	var empty := field.piles[0]
	Input.action_press("sw_loot")
	await frames(60)
	Input.action_press("sw_use")
	await frames(1)
	check(field.progress == 0, "Objective and equipment cannot advance together")
	Input.action_release("sw_use")
	await frames(85)
	_key(KEY_3)
	await frames(1)
	check(field.progress == 0, "Changing weapon cancels scavenging")
	Input.action_release("sw_loot")
	await frames(Weapons.DRAW[Weapons.Kind.KNIFE] + 1)
	Input.action_press("sw_loot")
	await frames(FieldDrops.SWAP_TICKS)
	var gear := player.weapon
	check(gear.kind == Weapons.Kind.SNIPER and gear.slot == Weapons.Slot.PRIMARY
		and gear.ammo == 0 and gear.reserve == 4, "Enemy drop keeps an empty magazine even from a knife")
	check(empty.expires == game.tick + FieldDrops.KEEP_TICKS, "The replacement weapon has its own lifetime")
	check(empty.primary == Weapons.Kind.RIFLE and empty.loaded == Weapons.CAPACITY[0],
		"Knife does not replace the old primary on the ground")
	Input.action_release("sw_loot")
	await frames(Weapons.DRAW[Weapons.Kind.SNIPER] + 1)
	Input.action_press("sw_loot")
	await frames(FieldDrops.SWAP_TICKS - 1)
	check(field.progress == FieldDrops.SWAP_TICKS - 1, "Second swap one tick short")
	game._pending.append({"source": game.actors[6], "target": player, "damage": Tuning.HP, "headshot": false})
	await frames(1)
	check(player.hp == 0 and field.progress == 0 and gear.primary == Weapons.Kind.SNIPER
		and empty.primary == Weapons.Kind.RIFLE, "Lethal hit on the last tick cancels the swap")
	Input.action_release("sw_loot")
	empty.expires = game.tick + 1
	await frames(1)
	check(field.piles.is_empty() and player.hp == 0, "Drops expire while waiting to respawn")


func _movement() -> void:
	main.start_match(Tuning.CT, true, seed_value)
	game = main.arena
	game.ready_left = 1
	await frames(6)
	var player := game.player
	var field := game.drops
	var other := game.actors[1]
	player.spawn(Vector3(-6, 0.02, 0.82), 0)
	other.spawn(Vector3(-6, 0.02, -0.82), PI)
	await frames(6)
	field.leave(other, 0, true)
	check(field.piles.size() == 1 and field.piles[0].model.mesh != null, "Ground equipment uses a shared gun mesh")
	var cmd := ActorCommand.new()
	cmd.loot = true
	field.advance(player, cmd, 1)
	check(field.target == null, "No scavenging through a wall")
	player.spawn(Vector3(0, 0.02, 14), 0)
	await frames(6)
	field.advance(player, cmd, 2)
	check(field.target == null, "No pickup at a distance")
	for i in FieldDrops.LIMIT + 5:
		field.leave(other, i, false)
	check(field.piles.size() == FieldDrops.LIMIT, "Bounded pile count")
	field.expire(FieldDrops.KEEP_TICKS + 100)
	check(field.piles.is_empty(), "Old deathmatch piles expire")
	Input.action_press("sw_forward")
	Input.action_press("sw_sprint")
	await frames(16)
	check(player.sprinting and is_equal_approx(player.velocity.length(), Tuning.SPRINT_SPEED), "Sprint reaches target pace")
	Input.action_press("sw_crouch")
	await frames(1)
	check(not player.sprinting and player.crouched, "Crouch interrupts sprint")
	Input.action_release("sw_crouch")
	await frames(12)
	game.controls.command.focus = true
	await frames(1)
	check(not player.sprinting and game.controls.command.focus, "Sight takes priority")
	game.controls.command.focus = false
	await frames(15)
	game.controls.queued_shot = true
	await frames(1)
	check(not player.sprinting and player.weapon.ammo == 29, "Immediate shot out of sprint")
	Input.action_release("sw_forward")
	Input.action_press("sw_back")
	await frames(24)
	check(not player.sprinting and is_equal_approx(player.velocity.length(), Tuning.SPEED), "No backward sprint")
	Preferences.release_inputs()
