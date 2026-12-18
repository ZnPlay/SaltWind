class_name Stride
extends RefCounted

# One unit between opposite heel strikes. Both audio and visible characters
# use the same clock, including when there is no rendered player model.
const START := 0.25
const RUN := 1.375
const WALK := 0.78
const LOW := 0.64


static func length_at(speed: float, crouched: bool) -> float:
	if crouched:
		return LOW
	if speed < Tuning.WALK_SPEED:
		return lerpf(0.42, WALK, speed / Tuning.WALK_SPEED)
	var running := inverse_lerp(Tuning.WALK_SPEED, Tuning.SPEED, speed)
	return lerpf(WALK, RUN, minf(running, 1.0))
