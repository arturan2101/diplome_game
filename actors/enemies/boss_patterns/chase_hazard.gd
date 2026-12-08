class_name ChaseHazard
extends BossHazard
## One pillar of a ChasePattern (stage 55): after its warning it moves towards the nearest
## target each frame and hurts what it touches, until chase_time is over.

const SEEK_RADIUS: float = 600.0


func _chase() -> ChasePattern:
	return pattern as ChasePattern


func is_finished() -> bool:
	return -time_to_strike() > _chase().chase_time


## It could be anywhere it can crawl to in the time: a safe guess for the bots.
func threatens(point: Vector2, margin: float, from_time: float, to_time: float) -> bool:
	var strike: float = time_to_strike()
	if to_time < strike or from_time > strike + _chase().chase_time:
		return false
	var crawl: float = _chase().speed * maxf(to_time - maxf(strike, 0.0), 0.0)
	return point.distance_to(global_position) <= _chase().radius + margin + crawl


func _update(delta: float) -> void:
	if time_to_strike() > 0.0:
		return
	var nearest: Hurtbox = null
	for hurtbox: Hurtbox in _hurtboxes_in_circle(global_position, SEEK_RADIUS):
		if nearest == null or hurtbox.global_position.distance_to(global_position) < nearest.global_position.distance_to(global_position):
			nearest = hurtbox
	if nearest != null:
		global_position = global_position.move_toward(nearest.global_position, _chase().speed * delta)
	for hurtbox: Hurtbox in _hurtboxes_in_circle(global_position, _chase().radius):
		_hit(hurtbox, (hurtbox.global_position - global_position).normalized())


func _draw() -> void:
	if age < start_delay:
		return
	var chase: ChasePattern = _chase()
	var since: float = -time_to_strike()
	if since < 0.0:
		var t: float = 1.0 - time_to_strike() / maxf(pattern.warn_time, 0.001)
		if pattern.warn_texture != null:
			var size: float = float(pattern.warn_texture.get_height())
			draw_texture_rect_region(pattern.warn_texture, Rect2(-size * 0.5, -size * 0.5, size, size),
					Rect2(BossHazard.frame_at(age, pattern.warn_fps, pattern.warn_frames) * size, 0.0, size, size),
					Color(1.0, 1.0, 1.0, lerpf(0.4, 1.0, t)))
			return
		draw_circle(Vector2.ZERO, chase.radius * t, Color(pattern.warn_color, pattern.warn_color.a * t))
		draw_arc(Vector2.ZERO, chase.radius, 0.0, TAU, 20, Color(pattern.warn_color, lerpf(0.4, 1.0, t)), 1.5)
		return
	var fade: float = clampf((chase.chase_time - since) / 0.3, 0.0, 1.0)
	if chase.pillar_texture == null:
		draw_circle(Vector2.ZERO, chase.radius, Color(pattern.strike_color, fade))
		draw_rect(Rect2(-chase.radius * 0.6, -chase.radius * 3.0, chase.radius * 1.2, chase.radius * 3.0), Color(pattern.strike_color, 0.6 * fade))
		return
	var width: float = float(chase.pillar_texture.get_width()) / maxi(chase.pillar_frames, 1)
	var height: float = float(chase.pillar_texture.get_height())
	draw_texture_rect_region(chase.pillar_texture, Rect2(-width * 0.5, -chase.foot_row, width, height),
			Rect2(BossHazard.frame_at(since, chase.strike_fps if chase.strike_fps > 0.0 else 10.0, chase.pillar_frames) * width, 0.0, width, height),
			Color(1.0, 1.0, 1.0, fade))
