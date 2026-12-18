extends "res://tests/suite.gd"

const FROM := Vector3(26, 0.002, 40)
const AT := Vector3(33, 0.002, 40)
const DT := 1.0 / Tuning.HZ


func run() -> bool:
	await _stance_changes()
	var main := (load("res://game/main.tscn") as PackedScene).instantiate()
	tree.root.add_child(main)
	main.prefs.data.mode = Tuning.TDM
	main.start_match(Tuning.CT, false, seed_value)
	await frames(8)
	var game: MatchController = main.arena
	var player := game.player
	var foe := game.actors[5]
	var friend := game.actors[1]
	var stats := game.rules
	player.spawn(FROM, -PI / 2)
	foe.spawn(AT, PI / 2)
	await frames(2)
	for quality in 3:
		game.apply_quality(quality)
		var crown := player.trace(player.eye().direction_to(foe.zones.head.global_position))
		var torso := player.trace(player.eye().direction_to(AT + Vector3.UP * 1.19))
		var air := player.trace(player.eye().direction_to(AT + Vector3(0, 1.65, 0.25)))
		check(crown.target == foe and crown.headshot and crown.damage == 100,
			"Consistent head shape at quality %d" % quality)
		check(torso.target == foe and not torso.headshot and torso.damage == 25,
			"Torso at quality %d" % quality)
		check(air.target != foe, "No hidden movement-capsule hit beside helmet %d" % quality)
	var crouch := ActorCommand.new()
	crouch.crouch = true
	crouch.yaw = PI / 2
	for i in 10:
		await tree.physics_frame
		foe.simulate(crouch, DT)
	check(player.trace(Vector3.RIGHT).target != foe, "Crouch removes standing head")
	player.position.y += 1.68
	await frames(2)
	var down := player.trace(player.eye().direction_to(foe.zones.head.global_position))
	check(down.target == foe and down.headshot, "Angled headshot at crouched target below")
	player.spawn(FROM, -PI / 2)
	foe.spawn(AT + Vector3.UP * 1.68, PI / 2)
	await frames(2)
	var up := player.trace(player.eye().direction_to(foe.zones.head.global_position))
	check(up.target == foe and up.headshot, "Elevated target at full height")
	foe.spawn(AT, PI / 2, true)
	await frames(2)
	game.emit_attack(player, Vector3.RIGHT)
	game.resolve_attacks()
	check(foe.hp == 100 and game.hit_ticks == 0 and stats.head_hits[0] == 0, "Spawn protection prevents head hits")
	foe.protection = 0
	friend.spawn((AT + FROM) * 0.5, PI / 2)
	await frames(2)
	game.emit_attack(player, Vector3.RIGHT)
	game.resolve_attacks()
	check(friend.hp == 100 and foe.hp == 100 and stats.hits[0] == 0, "Ally screens a headshot")
	friend.spawn(game.market.layout.starts[Tuning.CT][1], PI / 2)
	await frames(2)
	player.weapon.draw(Weapons.Slot.SIDEARM)
	game.emit_attack(player, Vector3.RIGHT)
	game.resolve_attacks()
	check(foe.hp == 32 and game.last_hit_was_head and not game.last_hit_was_out
		and stats.head_hits[0] == 1 and stats.headshots[0] == 0, "Nonlethal pistol head hit, no elimination")
	game.emit_attack(player, player.eye().direction_to(AT + Vector3.UP * 1.2))
	game.resolve_attacks()
	check(stats.eliminations[0] == 1 and stats.headshots[0] == 0 and not game.feed[-1].headshot
		and not game.headshot_credit, "Final body hit stays a regular elimination")
	foe.spawn(AT, PI / 2)
	player.weapon.draw(Weapons.Slot.PRIMARY)
	await frames(2)
	game.emit_attack(player, Vector3.RIGHT)
	game.emit_attack(player, Vector3.RIGHT)
	game.resolve_attacks()
	check(foe.hp == 0 and player.trace(Vector3.RIGHT).target != foe and stats.hits[0] == 3
		and stats.eliminations[0] == 2 and stats.headshots[0] == 1 and stats.head_hits[0] == 2,
		"Two queued hits on one life count one lethal event, removed immediately")
	check(game.headshot_credit and game.feed[-1].headshot and game.last_hit_was_out, "Headshot feedback and feed")
	foe.spawn(FROM + Vector3.RIGHT, PI / 2)
	player.weapon.draw(Weapons.Slot.BLADE)
	await frames(2)
	var knife := player.trace(Vector3.RIGHT)
	check(knife.target == foe and knife.damage == 55 and not knife.headshot, "Blade cannot receive head bonus")
	foe.weapon.primary = Weapons.Kind.SNIPER
	foe.spawn(AT, PI / 2)
	await frames(2)
	check(foe.trace(Vector3.LEFT).damage == 200, "SR-5 head damage")
	game.emit_attack(foe, Vector3.LEFT)
	game.resolve_attacks()
	check(player.hp == 0 and game.headshot_out and stats.headshots[5] == 1, "AI uses identical headshot rules")
	game.player.spawn(Vector3(48, 0.002, 40), -PI / 2)
	foe.spawn(Vector3(60, 0.002, 40), PI / 2)
	await frames(2)
	check(foe.trace(Vector3.LEFT).target == null, "The stone well stops the shot")
	main.queue_free()
	await tree.process_frame
	return true


func _stance_changes() -> void:
	var yard := PracticeYard.new()
	tree.root.add_child(yard)
	var observer := SaltActor.new()
	var target := SaltActor.new()
	observer.configure(0, Tuning.CT, "Observer", false)
	target.configure(5, Tuning.T, "Target", true)
	yard.add_child(observer)
	yard.add_child(target)
	observer.spawn(Vector3(13, 0.002, 14), 0)
	var mark := Vector3(13, 0.002, 4)
	var cmd := ActorCommand.new()
	cmd.yaw = PI
	for tier in 3:
		target.model.apply_quality(tier)
		target.spawn(mark, PI)
		var aligned := true
		var legal := true
		var previous := 0.0
		# Both full transitions, a reversal after two ticks, then respawn
		# while lowering. Trace directly at the animated joint on every tick.
		for i in 14:
			cmd.crouch = i < 4 or i in [8, 9, 12, 13]
			await tree.physics_frame
			target.simulate(cmd, DT)
			var head := target.model.get_bone_global_pose(OperatorRig.Joint.HEAD).origin
			var point := target.model.to_global(head)
			var ray := observer.trace(observer.eye().direction_to(point))
			var torso := target.global_position + Vector3.UP * (head.y - 0.4)
			var body := observer.trace(observer.eye().direction_to(torso))
			aligned = aligned and target.model.gait.drop == target.zones.stance \
				and point.distance_to(target.zones.head.global_position) < 0.09 \
				and ray.target == target and ray.headshot and body.target == target and not body.headshot
			var current := target.zones.stance
			legal = legal and absf(current - previous) <= 0.311 \
				and (current > previous if cmd.crouch else current < previous)
			previous = current
		check(legal and previous > 0.0 and previous < 1.0, "Continuous crouch and reversal %d" % tier)
		check(aligned, "Rays match the visible head and body throughout crouching %d" % tier)
		target.spawn(mark, PI)
		check(target.zones.stance == 0.0 and target.model.gait.drop == 0.0 and
			target.zones.head.position == HitZones.head_offset(false), "Respawn clears partial stance %d" % tier)
	yard.queue_free()
	await tree.process_frame
