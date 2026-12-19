extends SceneTree

# CPU diagnostic for one set of arms. Each call advances one scripted input
# and the real update_view. No render, physics step, frame cap or FPS claim.
const DT := 1.0 / 60.0
const LOOPS := 64
var view := FieldView.new()
var actor := SaltActor.new()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	actor.configure(0, Tuning.CT, "", false)
	root.add_child(actor)
	actor.spawn(Vector3.ZERO, 0.0)
	root.add_child(view)
	view.build(Tuning.CT)
	for tier in 3:
		view.apply_quality(tier)
		for scenario: String in ["hold", "move", "magazine", "pistol", "bolt", "scope", "knife", "device"]:
			var gear := actor.weapon
			gear.reset(42)
			match scenario:
				"bolt", "scope":
					gear.kind = Weapons.Kind.SNIPER
				"pistol":
					gear.kind = Weapons.Kind.PISTOL
				"knife":
					gear.kind = Weapons.Kind.KNIFE
				_:
					gear.kind = Weapons.Kind.RIFLE
			gear.draw_left = 0
			actor.velocity = Vector3.FORWARD * Tuning.SPEED if scenario == "move" else Vector3.ZERO
			view.update_view(actor, 0.0, DT)
			_cycle(scenario, gear, 2)
			var start := Time.get_ticks_usec()
			var calls := _cycle(scenario, gear, LOOPS)
			var elapsed := Time.get_ticks_usec() - start
			var valid := view.primary.visible == (scenario != "scope") and view.terminal.visible == (scenario == "device")
			if not valid or calls <= 0 or elapsed <= 0:
				push_error("Invalid pose sample " + scenario)
				quit(1)
				return
			print("VIEW_COST ", JSON.stringify({
				"version": ProjectSettings.get_setting("application/config/version"),
				"tier": tier, "scenario": scenario, "calls": calls, "elapsed_us": elapsed,
			}))
	view.free()
	actor.free()
	quit(0)


func _cycle(scenario: String, gear: Loadout, repeats: int) -> int:
	var size := 180
	var aim := 1.0 if scenario == "scope" else 0.0
	if scenario in ["magazine", "pistol"]:
		size = Weapons.RELOAD[gear.kind]
	elif scenario in ["knife", "bolt"]:
		size = Weapons.INTERVAL[gear.kind]
	for loop in repeats:
		for i in size:
			var progress := 0.0
			match scenario:
				"move":
					actor.step_cycle = fposmod(i / 15.0, 2.0)
				"magazine", "pistol":
					gear.reload_left = size - i
				"bolt", "knife":
					gear.delays[gear.kind] = size - i
				"device":
					progress = (i + 1) / float(size)
			view.update_view(actor, aim, DT, progress)
	return repeats * size
