class_name LeapHazard
extends BossHazard
## The leaps of a LeapPattern (stage 55): one at a time, its landing ring shown; the
## boss squats, then flies the last fly_time of the warning (its picture lifted in an
## arc) and lands at the strike.

var from: Vector2 = Vector2.ZERO
var spot: Vector2 = Vector2.ZERO
var leap_start: float = 0.0
var leap_warn: float = 0.0
var leaps_done: int = 0
var _done: bool = false
var _done_age: float = 0.0
## The boss's picture and where it sits when not in the air.
var _visual: Node2D = null
var _visual_rest: Vector2 = Vector2.ZERO


func _leap() -> LeapPattern:
	return pattern as LeapPattern


func aim(start_from: Vector2, target: Vector2, start: float, warn: float) -> void:
	var leap: LeapPattern = _leap()
	from = start_from
	var offset: Vector2 = target - start_from
	spot = _floor_spot(start_from + offset.limit_length(leap.max_leap))
	leap_start = start
	leap_warn = warn
	# Each landing sounds at its own spot (not the base's one sound where it took off).
	_strike_played = true
	_pose(StringName(pattern.cast_animation), leap.squash_frame)


func time_to_strike() -> float:
	return leap_start + leap_warn - age


func is_finished() -> bool:
	return _done and age - _done_age > 0.1


func threatens(point: Vector2, margin: float, from_time: float, to_time: float) -> bool:
	if _done:
		return false
	var strike: float = time_to_strike()
	return from_time <= strike and to_time >= strike and point.distance_to(spot) <= _leap().land_radius + margin


func _update(_delta: float) -> void:
	if _done:
		return
	var leap: LeapPattern = _leap()
	var left: float = time_to_strike()
	if left > leap.fly_time:
		return
	if left > 0.0:
		var t: float = 1.0 - left / maxf(leap.fly_time, 0.001)
		_move_caster(from.lerp(spot, t))
		_lift(leap.arc_height * 4.0 * t * (1.0 - t))
		return
	_lift(0.0)
	_move_caster(spot)
	_release_pose()
	Sound.play_at(pattern.strike_sound, spot)
	for hurtbox: Hurtbox in _hurtboxes_in_circle(spot, leap.land_radius):
		_hit(hurtbox, (hurtbox.global_position - spot).normalized())
	var ring: StripSprite = StripSprite.spawn(get_parent(), spot, leap.ring_texture, leap.ring_frames, leap.ring_fps)
	if ring != null:
		ring.scale = Vector2.ONE * leap.land_radius / maxf(leap.ring_art_radius, 1.0)
	leaps_done += 1
	if leaps_done >= maxi(leap.leaps, 1):
		_done = true
		_done_age = age
		return
	aim(spot, _target_position(spot), age, leap.next_warn_time)


## Lifts the boss's picture (not its body) off the floor by height pixels.
func _lift(height: float) -> void:
	var enemy: Enemy = caster as Enemy if is_instance_valid(caster) else null
	if enemy == null or not enemy.visual is Node2D:
		return
	if _visual == null:
		_visual = enemy.visual as Node2D
		_visual_rest = _visual.position
	_visual.position = _visual_rest + Vector2(0.0, -height)


func _exit_tree() -> void:
	super()
	if is_instance_valid(_visual):
		_visual.position = _visual_rest


func _draw() -> void:
	if _done:
		return
	var t: float = clampf(1.0 - time_to_strike() / maxf(leap_warn, 0.001), 0.0, 1.0)
	var at: Vector2 = to_local(spot)
	var radius: float = _leap().land_radius
	draw_circle(at, radius, Color(pattern.warn_color, pattern.warn_color.a * t))
	draw_arc(at, radius, 0.0, TAU, 32, Color(pattern.warn_color, lerpf(0.4, 1.0, t)), 1.5)
