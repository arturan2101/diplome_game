class_name PullHazard
extends BossHazard
## The song of a PullPattern (stage 55): from the strike on, drags the targets within
## radius towards its centre for pull_time; then bursts round the centre once.

var _burst_done: bool = false


func _pull() -> PullPattern:
	return pattern as PullPattern


## Seconds from now until the burst at the end.
func time_to_burst() -> float:
	return time_to_strike() + _pull().pull_time


func is_finished() -> bool:
	return time_to_burst() < -0.4


## Only the burst at the end hurts.
func threatens(point: Vector2, margin: float, from_time: float, to_time: float) -> bool:
	var burst: float = time_to_burst()
	return from_time <= burst and to_time >= burst \
			and point.distance_to(global_position) <= _pull().burst_radius + margin


func _update(_delta: float) -> void:
	var strike: float = time_to_strike()
	if strike > 0.0:
		return
	if time_to_burst() > 0.0:
		for hurtbox: Hurtbox in _hurtboxes_in_circle(global_position, _pull().radius):
			var player: Player = hurtbox.get_parent() as Player
			if player != null:
				player.drift((global_position - player.global_position).normalized() * _pull().pull_speed, 0.1)
		return
	if not _burst_done:
		_burst_done = true
		for hurtbox: Hurtbox in _hurtboxes_in_circle(global_position, _pull().burst_radius):
			_hit(hurtbox, (hurtbox.global_position - global_position).normalized())


func _draw() -> void:
	if age < start_delay:
		return
	var color: Color = pattern.warn_color if time_to_strike() > 0.0 else pattern.strike_color
	var burst: float = time_to_burst()
	if burst < 0.0:
		# The burst: a ring flung out from the centre.
		var t: float = clampf(-burst / 0.4, 0.0, 1.0)
		draw_arc(Vector2.ZERO, _pull().burst_radius * (0.4 + 0.6 * t), 0.0, TAU, 32, Color(color, 1.0 - t), 3.0)
		return
	# Rings closing in on the centre, faster while it pulls; the burst's reach marked.
	var speed: float = 0.6 if time_to_strike() > 0.0 else 1.4
	var song: PullPattern = _pull()
	for i in 3:
		var phase: float = fposmod(1.0 - age * speed - i / 3.0, 1.0)
		var alpha: float = 0.25 + 0.5 * (1.0 - phase)
		draw_arc(Vector2.ZERO, song.radius * phase, 0.0, TAU, 48, Color(color, alpha * 0.6), 1.0)
		if song.ring_texture == null:
			continue
		# Little rings of notes at their own size ride the circle in to her.
		var size: float = float(song.ring_texture.get_height())
		var notes: int = maxi(roundi(song.radius * phase / 24.0), 3)
		for n in notes:
			var at: Vector2 = Vector2.from_angle(TAU * n / notes + age * 0.4 + i) * song.radius * phase
			draw_texture_rect_region(song.ring_texture, Rect2(at - Vector2.ONE * size * 0.5, Vector2.ONE * size),
					Rect2(BossHazard.frame_at(age + n * 0.1, 8.0, song.ring_frames) * size, 0.0, size, size),
					Color(1.0, 1.0, 1.0, alpha))
	draw_arc(Vector2.ZERO, _pull().burst_radius, 0.0, TAU, 32, Color(color, 0.6), 1.0)
