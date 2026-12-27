class_name Stride
extends RefCounted

# One unit between opposite heel strikes. Both audio and visible characters
# use the same clock, including when there is no rendered player model.
const START := 0.25
const RUN := 1.375
const SPRINT := 1.67
const WALK := 0.78
const LOW := 0.64


# Keep the phase linear so reversing a partial crouch retraces the same
# samples, even after repeated taps. Smooth only the resulting pose.
const STANCE_TICKS := 10


static func stance_at(step: int) -> float:
	return smoothstep(0.0, float(STANCE_TICKS), float(step))


static func advance_stance(step: int, crouched: bool) -> int:
	return clampi(step + (1 if crouched else -1), 0, STANCE_TICKS)


static func length_at(speed: float, crouched: bool) -> float:
	if crouched:
		return LOW
	if speed < Tuning.WALK_SPEED:
		return lerpf(0.42, WALK, speed / Tuning.WALK_SPEED)
	if speed > Tuning.SPEED:
		return lerpf(RUN, SPRINT, clampf(inverse_lerp(Tuning.SPEED, Tuning.SPRINT_SPEED, speed), 0.0, 1.0))
	var running := inverse_lerp(Tuning.WALK_SPEED, Tuning.SPEED, speed)
	return lerpf(WALK, RUN, minf(running, 1.0))
