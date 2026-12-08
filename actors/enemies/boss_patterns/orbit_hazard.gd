class_name OrbitHazard
extends BossHazard
## The swing of an OrbitPattern (stage 55): the head's place at any moment follows from
## the start angle, the turn direction and the widening radius.

const SAMPLE_STEP: float = 0.05

var start_angle: float = 0.0
var turn: float = 1.0


func _orbit() -> OrbitPattern:
	return pattern as OrbitPattern


## The head's place (local) since seconds after the strike.
func head_at(since: float) -> Vector2:
	var orbit: OrbitPattern = _orbit()
	var t: float = clampf(since / maxf(orbit.spin_time, 0.001), 0.0, 1.0)
	var radius: float = lerpf(orbit.radius_from, orbit.radius_to, t)
	return Vector2.from_angle(start_angle + turn * TAU * orbit.turns_per_second * maxf(since, 0.0)) * radius


func is_finished() -> bool:
	return -time_to_strike() > _orbit().spin_time


func threatens(point: Vector2, margin: float, from_time: float, to_time: float) -> bool:
	var strike: float = time_to_strike()
	var local: Vector2 = point - global_position
	var t: float = maxf(from_time, strike)
	while t <= minf(to_time, strike + _orbit().spin_time):
		if head_at(t - strike).distance_to(local) <= _orbit().head_radius + margin:
			return true
		t += SAMPLE_STEP
	return false


func _update(_delta: float) -> void:
	var since: float = -time_to_strike()
	if since < 0.0 or since > _orbit().spin_time:
		return
	var head: Vector2 = to_global(head_at(since))
	for hurtbox: Hurtbox in _hurtboxes_in_circle(head, _orbit().head_radius):
		_hit(hurtbox, (hurtbox.global_position - global_position).normalized())


func _draw() -> void:
	if age < start_delay:
		return
	var orbit: OrbitPattern = _orbit()
	var since: float = -time_to_strike()
	if since < 0.0:
		# Where the swing will reach: its first and last circles.
		var t: float = 1.0 - time_to_strike() / maxf(pattern.warn_time, 0.001)
		var color: Color = Color(pattern.warn_color, lerpf(0.35, 0.9, t))
		draw_arc(Vector2.ZERO, orbit.radius_from, 0.0, TAU, 32, color, 1.5)
		draw_arc(Vector2.ZERO, orbit.radius_to, 0.0, TAU, 48, Color(color, color.a * 0.5), 1.0)
		return
	var head: Vector2 = head_at(since)
	draw_set_transform(Vector2.ZERO, head.angle())
	_draw_band(orbit.chain_texture, 1, 0, 0.0, head.length(), orbit.chain_half_width * 2.0, pattern.strike_color, 1.0)
	draw_set_transform(Vector2.ZERO)
	if orbit.head_texture != null:
		var size: float = float(orbit.head_texture.get_height())
		var frame: int = BossHazard.frame_at(since, 12.0, orbit.head_frames)
		draw_set_transform(head, head.angle() + PI * 0.5 * turn)
		draw_texture_rect_region(orbit.head_texture, Rect2(-size * 0.5, -size * 0.5, size, size), Rect2(frame * size, 0.0, size, size))
		draw_set_transform(Vector2.ZERO)
	else:
		draw_circle(head, orbit.head_radius, pattern.strike_color)
