extends SceneTree

# Isolate tracking from navigation. Actual 60 Hz movement and sensor, weapon
# state and ray queries. Compare both the current hurt volumes and a fixed
# 0.44 m-wide strip at the plane of the target, independent of edition.
const DT := 1.0 / Tuning.HZ
var shooter := SaltActor.new()
var mark := SaltActor.new()
var roster: Array[SaltActor] = [shooter, mark]

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var yard := PracticeYard.new()
	root.add_child(yard)
	for i in 2:
		roster[i].configure(i, i, "Trial", false)
		yard.add_child(roster[i])
	await physics_frame
	var args := OS.get_cmdline_user_args()
	var out := FileAccess.open(args[0], FileAccess.WRITE)
	out.store_line("level,distance,strafe,seed,first,tick100,shots,strip,hits,head,damage")
	for level in 4:
		for distance in [8, 16, 28]:
			for moving in 2:
				for trial in int(args[1]):
					var row := await scenario(level, distance, moving, 70131 + trial)
					out.store_csv_line(row)
				out.flush()
		print("DONE level=", level)
	out.close()
	yard.queue_free()
	await process_frame
	quit()

func scenario(level: int, distance: int, moving: int, sample_seed: int) -> PackedStringArray:
	shooter.spawn(Vector3(13, 0.002, 14), 0.0)
	shooter.weapon.reset(sample_seed)
	mark.spawn(Vector3(13, 0.002, 14 - distance), PI)
	var runner := ActorCommand.new()
	runner.yaw = PI
	var ai := BotController.new(shooter, PackedVector3Array(), sample_seed, level)
	await physics_frame
	var first := 0
	var lethal := 0
	var shots := 0
	var strip := 0
	var hits := 0
	var crown := 0
	var damage := 0
	for tick in range(1, 181):
		await physics_frame
		if moving:
			runner.move = Vector3.RIGHT * (1 if ((tick + 16) / 36) % 2 == 0 else -1)
		mark.simulate(runner, DT)
		if BotPerception.scheduled(shooter.actor_id, tick):
			var seen := BotPerception.observe(shooter, roster, tick, level >= Tuning.HARD)
			ai.brain.perceive(seen, Vector3.INF, tick)
		ai.brain.advance(tick)
		ai.cmd.clear()
		if ai.brain.state == BotBrain.State.ENGAGE:
			ai._engage(tick)
		ai.cmd.move = Vector3.ZERO
		if shooter.simulate(ai.cmd, DT):
			ai.brain.fired(shooter.weapon.kind, tick)
			var ray := shooter.weapon.shot_direction
			var h := shooter.trace(ray)
			var p := shooter.eye() + ray * (distance / -ray.z) - mark.position
			if absf(p.x) < 0.22 and p.y > 0.0 and p.y < 1.78:
				strip += 1
			shots += 1
			if not first:
				first = tick
			if h.target == mark:
				damage += h.damage
				hits += 1
				if h.get("headshot", false):
					crown += 1
				if not lethal and damage >= 100:
					lethal = tick
	ai.navigator.agent.queue_free()
	return PackedStringArray([level, distance, moving, sample_seed, first, lethal, shots, strip, hits, crown, damage])
