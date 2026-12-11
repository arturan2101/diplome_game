class_name ChargeHazard
extends BossHazard
## The charges of a ChargePattern (stage 55): one leg at a time, its path shown, then the
## boss moved along it. Only the leg in play is known (the next one aims at the player
## when this one ends).

## The leg in play: from, angle and length (world), when its warning started (age) and
## how long it shows.
var leg_from: Vector2 = Vector2.ZERO
var leg_angle: float = 0.0
var leg_length: float = 0.0
var leg_start: float = 0.0
var leg_warn: float = 0.0
var legs_done: int = 0
var _done: bool = false
var _trail_next: float = 0.0


## Starts a leg from a point at a target, its warning from age start for warn seconds.
func aim(from: Vector2, target: Vector2, start: float, warn: float) -> void:
	var charge: ChargePattern = pattern as ChargePattern
	leg_from = from
	leg_angle = from.angle_to_point(target) if from.distance_to(target) > 1.0 else leg_angle
	leg_length = maxf(BossHazard.reach_on(_find_level(), from, leg_angle, charge.max_charge) - charge.body_radius, 0.0)
	leg_start = start
	leg_warn = warn
	_trail_next = 0.0
	_pose(StringName(pattern.cast_animation), charge.coiled_frame)


func time_to_strike() -> float:
	return leg_start + leg_warn - age


func is_finished() -> bool:
	return _done


## The point the boss's body is at, travel pixels along the leg.
func body_at(travel: float) -> Vector2:
	return leg_from + Vector2.from_angle(leg_angle) * clampf(travel, 0.0, leg_length)


func threatens(point: Vector2, margin: float, from_time: float, to_time: float) -> bool:
	if _done:
		return false
	var charge: ChargePattern = pattern as ChargePattern
	var strike: float = time_to_strike()
	var dash_end: float = strike + leg_length / maxf(charge.charge_speed, 1.0)
	if to_time < strike or from_time > dash_end:
		return false
	var local: Vector2 = (point - leg_from).rotated(-leg_angle)
	var reach: float = charge.body_radius + margin
	return local.x >= -reach and local.x <= leg_length + reach and absf(local.y) <= reach


func _update(_delta: float) -> void:
	if _done:
		return
	var charge: ChargePattern = pattern as ChargePattern
	var since: float = -time_to_strike()
	if since < 0.0:
		return
	var travel: float = since * charge.charge_speed
	var body: Vector2 = body_at(travel)
	_move_caster(body)
	_pose(StringName(pattern.cast_animation), charge.lunge_frame)
	for hurtbox: Hurtbox in _hurtboxes_in_circle(body, charge.body_radius):
		_hit(hurtbox, Vector2.from_angle(leg_angle))
	while _trail_next <= minf(travel, leg_length) and leg_length > 0.0:
		var effect: StripSprite = StripSprite.spawn(get_parent(), body_at(_trail_next), charge.trail_texture,
				charge.trail_frames, charge.trail_fps)
		if effect != null:
			effect.rotation = leg_angle
		_trail_next += charge.trail_step
	if travel < leg_length:
		return
	legs_done += 1
	if legs_done >= maxi(charge.charges, 1):
		_done = true
		_pose(StringName(pattern.cast_animation), charge.back_frame)
		return
	var end: Vector2 = body_at(leg_length)
	# The next charge turns back the way it came when nobody is there to aim at.
	aim(end, _target_position(end - Vector2.from_angle(leg_angle) * 32.0), age, charge.next_warn_time)


func _draw() -> void:
	if _done or time_to_strike() <= 0.0 or age < leg_start:
		return
	var charge: ChargePattern = pattern as ChargePattern
	var t: float = 1.0 - time_to_strike() / maxf(leg_warn, 0.001)
	draw_set_transform(to_local(leg_from), leg_angle)
	_draw_band(pattern.warn_texture, pattern.warn_frames, BossHazard.frame_at(age, pattern.warn_fps, pattern.warn_frames),
			0.0, leg_length + charge.body_radius, charge.body_radius * 2.0, pattern.warn_color, lerpf(0.45, 1.0, t))
	draw_set_transform(Vector2.ZERO)
