extends SceneTree

# Slower companion to tests/gloves.gd. Check every reload tick and the
# alternate slide path of an empty pistol using the real posed triangles.
const Gloves = preload("res://tests/gloves.gd")
const DT := 1.0 / Tuning.HZ


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var actor := SaltActor.new()
	actor.configure(0, Tuning.CT, "", false)
	root.add_child(actor)
	actor.spawn(Vector3.ZERO, 0.0)
	var view := FieldView.new()
	root.add_child(view)
	view.build(Tuning.CT)
	var check := Gloves.new()
	var samples := 0
	var failures := 0
	for tier in 3:
		view.apply_quality(tier)
		for kind: int in [Weapons.Kind.RIFLE, Weapons.Kind.SNIPER, Weapons.Kind.PISTOL]:
			for empty: bool in ([false, true] if kind == Weapons.Kind.PISTOL else [false]):
				actor.weapon.reset(42)
				actor.weapon.kind = kind as Weapons.Kind
				actor.weapon.magazines[kind] = 0 if empty else 1
				var hits := PackedInt32Array()
				for tick in Weapons.RELOAD[kind]:
					actor.weapon.reload_left = Weapons.RELOAD[kind] - tick
					view.update_view(actor, 0.0, DT)
					var left := check._posed_faces(view.support)
					var right := check._posed_faces(view.primary)
					if not check._separate(left, right) or not check._separate(right, left):
						hits.append(tick)
					samples += 1
				failures += hits.size()
				print("tier=", tier, " weapon=", Weapons.CODES[kind], " empty=", empty, " overlap=", hits)
	print("RELOAD SAMPLES ", samples, " OVERLAPS ", failures)
	view.free()
	actor.free()
	quit(0 if failures == 0 else 1)
