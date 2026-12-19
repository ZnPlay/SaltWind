extends RefCounted

# Only Low + Auto in live play. Count intervals instead of responding to a
# single shader compile, shot or menu transition. Never resize during a shot.
const PERIOD_US := 3_000_000
const RATIOS := [1.0, 0.9, 0.8]
var _window := Vector2i.ZERO
var _level := 0
var _last := 0
var _elapsed := 0
var _frames := 0
var _late := 0
var _pressure := 0


# Return zero when the viewport needs no change. Preferences already resets
# the ceiling on a window resize, including transitions to and from fullscreen.
func sample(window: Vector2i, now: int, can_resize: bool) -> float:
	var interval := now - _last
	_last = now
	if window != _window or interval > 500_000 or interval <= 0:
		if window != _window:
			_window = window
			_level = 0
		_pressure = 0
		_clear()
		return 0.0
	_elapsed += interval
	_frames += 1
	if interval > 40_000:
		_late += 1
	if _elapsed >= PERIOD_US:
		# Two sustained slow intervals to step down. Four intervals with
		# headroom before stepping up. A stable 30 Hz display holds steady.
		if _late * 5 >= _frames or _elapsed > _frames * 36_000:
			_pressure = mini(maxi(_pressure, 0) + 1, 2)
		elif _late * 50 <= _frames and _elapsed < _frames * 24_000:
			_pressure = maxi(mini(_pressure, 0) - 1, -4)
		else:
			_pressure = 0
		_clear()
	if not can_resize:
		return 0.0
	var change := 1 if _pressure == 2 else (-1 if _pressure == -4 else 0)
	if change == 0:
		return 0.0
	var previous := Preferences.fit_scale(window, Preferences.Quality.LOW, RATIOS[_level])
	_level = clampi(_level + change, 0, RATIOS.size() - 1)
	var next := Preferences.fit_scale(window, Preferences.Quality.LOW, RATIOS[_level])
	_pressure = 0
	_clear()
	return 0.0 if is_equal_approx(previous, next) else next


func _clear() -> void:
	_elapsed = 0
	_frames = 0
	_late = 0
