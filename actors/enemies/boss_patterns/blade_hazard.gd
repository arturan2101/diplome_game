class_name BladeHazard
extends BossHazard
## One ghost blade of a BladePattern (stage 55): its path along +x (local) shows, then
## the blade flies it at blade_speed and stops at a wall or at the first target it hits.

const BURST_SHOW: float = 0.3

## How far it can fly (to the wall).
var length: float = 0.0
## The first blade holds the boss's cocked pose until the volley flies.
var leads: bool = false
## Where it stopped (local x), or -1 while flying.
var _stopped_at: float = -1.0
var _stopped_age: float = 0.0


func _blade() -> BladePattern:
	return pattern as BladePattern


func hold_pose() -> void:
	_pose(StringName(pattern.cast_animation), _blade().cocked_frame)


## Local x of the blade now.
func travel() -> float:
	return clampf(-time_to_strike() * _blade().blade_speed, 0.0, length)


func is_finished() -> bool:
	return _stopped_at >= 0.0 and age - _stopped_age > BURST_SHOW


func threatens(point: Vector2, margin: float, from_time: float, to_time: float) -> bool:
	if _stopped_at >= 0.0:
		return false
	var local: Vector2 = to_local(point)
	var reach: float = _blade().blade_radius + margin
	if absf(local.y) > reach or local.x < travel() - reach or local.x > length + reach:
		return false
	var when: float = time_to_strike() + maxf(local.x, 0.0) / maxf(_blade().blade_speed, 1.0)
	return when >= from_time - reach / maxf(_blade().blade_speed, 1.0) and when <= to_time


func _update(_delta: float) -> void:
	if _stopped_at >= 0.0 or time_to_strike() > 0.0:
		return
	if leads:
		leads = false
		_release_pose()
	var x: float = travel()
	var at: Vector2 = to_global(Vector2(x, 0.0))
	for hurtbox: Hurtbox in _hurtboxes_in_circle(at, _blade().blade_radius):
		if _hit(hurtbox, Vector2.from_angle(global_rotation)):
			_stop(x)
			return
	if x >= length:
		_stop(x)


func _stop(x: float) -> void:
	_stopped_at = x
	_stopped_age = age


func _draw() -> void:
	if age < start_delay:
		return
	var blade: BladePattern = _blade()
	if _stopped_at >= 0.0:
		var frame: int = mini(int((age - _stopped_age) / BURST_SHOW * blade.hit_frames), blade.hit_frames - 1)
		_draw_strip(blade.hit_texture, blade.hit_frames, frame, Vector2(_stopped_at, 0.0))
		return
	if time_to_strike() > 0.0:
		var t: float = 1.0 - time_to_strike() / maxf(pattern.warn_time, 0.001)
		draw_line(Vector2.ZERO, Vector2(length, 0.0), Color(pattern.warn_color, pattern.warn_color.a * lerpf(0.5, 1.0, t)), 2.0)
		return
	var x: float = travel()
	if blade.blade_texture == null:
		draw_circle(Vector2(x, 0.0), blade.blade_radius, pattern.strike_color)
	else:
		_draw_strip(blade.blade_texture, blade.blade_frames, BossHazard.frame_at(age, blade.blade_fps, blade.blade_frames),
				Vector2(x, 0.0))
