class_name SpitHazard
extends BossHazard
## One glob of a SpitPattern (stage 55): it flies from the boss to its spot through the
## warning (the spot darkening under it), splashes at the strike and leaves its puddle.

var from: Vector2 = Vector2.ZERO
var puddle: ZoneData = null
var _landed: bool = false


func _spit() -> SpitPattern:
	return pattern as SpitPattern


func is_finished() -> bool:
	return _landed


func threatens(point: Vector2, margin: float, from_time: float, to_time: float) -> bool:
	var strike: float = time_to_strike()
	if to_time < strike or _landed:
		return false
	var reach: float = _spit().splash_radius
	if puddle != null:
		# The puddle burns on after the splash.
		reach = maxf(reach, SpellData.float_at(puddle.radius, 1))
	return point.distance_to(global_position) <= reach + margin


func _update(_delta: float) -> void:
	if _landed or time_to_strike() > 0.0:
		return
	_landed = true
	for hurtbox: Hurtbox in _hurtboxes_in_circle(global_position, _spit().splash_radius):
		_hit(hurtbox, (hurtbox.global_position - global_position).normalized())
	if puddle != null and get_parent() != null:
		SpellZone.spawn(get_parent(), global_position, puddle, 1, caster if is_instance_valid(caster) else null,
				source_id, target_mask, 1)


func _draw() -> void:
	if age < start_delay or _landed:
		return
	var spit: SpitPattern = _spit()
	var t: float = clampf((age - start_delay) / maxf(pattern.warn_time, 0.001), 0.0, 1.0)
	var radius: float = spit.splash_radius
	draw_circle(Vector2.ZERO, radius, Color(pattern.warn_color, pattern.warn_color.a * t))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 20, Color(pattern.warn_color, lerpf(0.4, 1.0, t)), 1.0)
	var at: Vector2 = to_local(from).lerp(Vector2.ZERO, t) + Vector2(0.0, -spit.arc_height * 4.0 * t * (1.0 - t))
	if spit.glob_texture == null:
		draw_circle(at, 4.0, pattern.strike_color)
		return
	var angle: float = (to_local(from).direction_to(Vector2.ZERO)).angle()
	draw_set_transform(at, angle)
	_draw_strip(spit.glob_texture, spit.glob_frames, BossHazard.frame_at(age, spit.glob_fps, spit.glob_frames), Vector2.ZERO)
	draw_set_transform(Vector2.ZERO)
