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
	for i in Stride.STANCE_TICKS:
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
	game._shot_frame.capture(game.actors, player.eye(), game.tick)
	var wall := game._shot_frame.trace(player, game.actors, Vector3.RIGHT)
	check(wall.target == null and wall.point.distance_to(player.eye()) < 10.0, "Presented shot stops at the well")
	main.start_match(Tuning.CT, true, seed_value)
	await frames(2)
	await _displayed_shot(main.arena)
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
		var duration := Stride.STANCE_TICKS
		var heights := PackedFloat32Array([Tuning.EYE])
		for i in (2 * duration + 6):
			var reversal := i - 2 * duration
			cmd.crouch = i < duration or reversal in [0, 1, 4, 5]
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
			if i < duration:
				heights.append(target.eye_height)
			elif reversal < 0:
				legal = legal and is_equal_approx(target.eye_height, heights[2 * duration - i - 1])
			var shell := target.shape.shape as CapsuleShape3D
			legal = legal and is_equal_approx(shell.height, lerpf(Tuning.STAND, Tuning.CROUCH, current)) \
				and is_equal_approx(shell.height, 2.0 * target.shape.position.y) \
				and is_equal_approx(target.eye_height, lerpf(Tuning.EYE, Tuning.LOW_EYE, current)) \
				and absf(current - previous) <= 0.151 \
				and (current > previous if cmd.crouch else current < previous)
			previous = current
		check(legal and previous > 0.0 and previous < 1.0, "Continuous crouch and reversal %d" % tier)
		check(aligned, "Rays match the visible head and body throughout crouching %d" % tier)
		target.spawn(mark, PI)
		check(target.zones.stance == 0.0 and target.model.gait.drop == 0.0 and
			target.zones.head.position == HitZones.head_offset(false), "Respawn clears partial stance %d" % tier)
		cmd.crouch = false
		for direction in [-1, 1]:
			cmd.lean = direction
			cmd.crouch = direction > 0
			aligned = true
			for i in SaltActor.LEAN_TICKS * 2:
				await tree.physics_frame
				target.simulate(cmd, DT)
				var joint := target.model.get_bone_global_pose(OperatorRig.Joint.HEAD).origin
				var point := target.model.to_global(joint)
				var beam := observer.trace(observer.eye().direction_to(point))
				aligned = aligned and point.distance_to(target.zones.head.global_position) < 0.09 \
					and beam.target == target and beam.headshot
			var seen := BotPerception.observe(observer, [target], 1, true)
			var upright := target.global_position + HitZones.center(target.zones.stance).rotated(Vector3.UP, PI)
			var old := observer.trace(observer.eye().direction_to(upright))
			check(aligned and not old.headshot and seen.get("head") == target.zones.head.global_position,
				"Visible head, rays and bot contact follow lean %d at quality %d" % [direction, tier])
		cmd.lean = 0
		target.eliminate()
		check(target.lean == 0 and target.zones.body.rotation.z == 0.0, "Elimination clears lean %d" % tier)
	yard.queue_free()
	await tree.process_frame


func _displayed_shot(game: MatchController) -> void:
	game.set_physics_process(false)
	var player := game.player
	var foe := game.actors[1]
	var friend := game.actors[2]
	friend.team = player.team
	var start := Vector3(13, 0.002, 14)
	var end := Vector3(13, 0.002, 4)
	player.spawn(start, 0.0)
	foe.spawn(end, PI)
	friend.spawn(start.lerp(end, 0.5), PI)
	var cmd := ActorCommand.new()
	cmd.focus = true
	for step in 14:
		await tree.physics_frame
		player.simulate(cmd, DT)
	var origin := player.eye()
	var direction := origin.direction_to(foe.zones.head.global_position)
	var shown := game._shot_frame
	shown.capture(game.actors, origin, game.tick)
	check(shown.trace(player, game.actors, direction).target == friend, "Presented teammates still block shots")
	friend.spawn(start + Vector3.RIGHT * 5, PI)
	check(shown.trace(player, game.actors, direction).target == foe, "A respawn cannot restore an old blocker")
	check(shown.applies(player, game.tick + 1) and not shown.applies(player, game.tick + 2),
		"Displayed pose expires after the next physics step")
	player.weapon.draw(Weapons.Slot.BLADE)
	check(not shown.applies(player, game.tick + 1), "Knife contact always uses the live positions")
	player.spawn(start, 0.0)
	check(not shown.applies(player, game.tick + 1), "A fresh life cannot fire from an old eye position")
	for step in 14:
		await tree.physics_frame
		player.simulate(cmd, DT)
	shown.capture(game.actors, player.eye(), game.tick)
	game.tick += 1
	# Separate the observed and live poses deliberately. The scratch area
	# transform must be restored before enemies perform any ray queries.
	foe.position.x += 0.19
	foe.zones.force_update_transform()
	player.position.x -= 0.16
	player.zones.force_update_transform()
	var other := player.eye().direction_to(foe.zones.head.global_position)
	check(not player.trace(direction).headshot and player.trace(other).headshot, "Control rays distinguish the poses")
	cmd.face(direction)
	cmd.fire = true
	cmd.trigger = true
	var fired := game._move(player, cmd, DT)
	check(fired and game._emitters.is_empty() and game._pending.size() == 1 and game._pending[0].headshot
		and game._pending[0].target == foe and game._pending[0].origin.is_equal_approx(shown.eye),
		"Local fire uses the displayed eye and pose exactly once")
	check(foe.hp == 100 and player.trace(other).headshot and not player.trace(direction).headshot
		and PhysicsServer3D.area_get_transform(foe.zones.get_rid()).is_equal_approx(foe.zones.global_transform),
		"Live colliders restored before damage and bot response")
	game.emit_attack(foe, foe.eye().direction_to(player.zones.head.global_position))
	game.resolve_attacks()
	check(foe.hp == 0 and player.hp == 0 and game._pending.is_empty(), "Both lethal shots resolve in the same tick")
