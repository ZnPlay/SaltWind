class_name RifleBolt
extends RefCounted

# Both perspectives sample the same action directly. A skipped render frame
# or a change of view cannot put the hand one stage behind the handle.
var hand := 0.0
var lift := 0.0
var pull := 0.0
var cant := 0.0


func sample(tick: int, reload_t: float) -> void:
	if tick >= 0:
		hand = smoothstep(5, Weapons.BOLT_LIFT, tick) - smoothstep(47, Weapons.BOLT_END, tick)
		lift = smoothstep(Weapons.BOLT_LIFT, 19, tick) - smoothstep(41, 47, tick)
		pull = smoothstep(19, 26, tick) - smoothstep(Weapons.BOLT_CLOSE, 41, tick)
		cant = smoothstep(3, 16, tick) - smoothstep(44, Weapons.BOLT_END, tick)
	elif reload_t > 0.0:
		hand = smoothstep(0.692, 0.748, reload_t) - smoothstep(0.882, 0.966, reload_t)
		lift = smoothstep(0.748, 0.77, reload_t) - smoothstep(0.851, 0.882, reload_t)
		pull = smoothstep(0.77, 0.81, reload_t) - smoothstep(0.81, 0.851, reload_t)
		cant = 0.0
	else:
		hand = 0.0
		lift = 0.0
		pull = 0.0
		cant = 0.0


func motion(pivot: Vector3) -> Transform3D:
	var turn := Basis(Vector3.BACK, 0.57 * lift)
	return Transform3D(turn, pivot - turn * pivot + Vector3.BACK * (pull * 0.054))
