class_name SprayHazard
extends BossHazard
## The fan of a SprayPattern (stage 55), along +x (local): its outline cut by walls, shown,
## then hurting for active_time.

const RAYS: int = 9

## The fan's corners (local): the boss, then the end of each ray.
var fan: PackedVector2Array = PackedVector2Array()
var _held: bool = false


func _spray() -> SprayPattern:
	return pattern as SprayPattern


## Each ray as far as the walls let it.
func shape_fan(level: Level) -> void:
	var spray: SprayPattern = _spray()
	var half: float = deg_to_rad(spray.half_angle_degrees)
	fan = PackedVector2Array([Vector2.ZERO])
	for i in RAYS:
		var angle: float = -half + 2.0 * half * i / (RAYS - 1)
		var length: float = BossHazard.reach_on(level, global_position, global_rotation + angle, spray.radius)
		fan.append(Vector2.from_angle(angle) * maxf(length, 8.0))
	_held = true
	_pose(StringName(pattern.cast_animation), spray.dug_frame)


func is_finished() -> bool:
	return time_to_strike() < -maxf(_show_time(), _spray().active_time) - 0.05


## Seconds the flung sand shows: every piece of it through its frames.
func _show_time() -> float:
	var spray: SprayPattern = _spray()
	var segments: int = ceili(spray.radius / maxf(spray.spray_art_length, 1.0))
	return (spray.spray_frames + segments - 1) / maxf(spray.spray_fps, 1.0)


func covers(point: Vector2, margin: float) -> bool:
	var local: Vector2 = to_local(point)
	if Geometry2D.is_point_in_polygon(local, fan):
		return true
	if margin <= 0.0 or local.length() < 0.001:
		return false
	# A body at the edge: its side nearest the fan's middle.
	return Geometry2D.is_point_in_polygon(local - Vector2(0.0, signf(local.y)) * margin, fan)


func threatens(point: Vector2, margin: float, from_time: float, to_time: float) -> bool:
	var strike: float = time_to_strike()
	return to_time >= strike and from_time <= strike + _spray().active_time and covers(point, margin)


func _update(_delta: float) -> void:
	var since: float = -time_to_strike()
	if since < 0.0:
		return
	if _held:
		_held = false
		_release_pose()
	if since > _spray().active_time:
		return
	for hurtbox: Hurtbox in _hurtboxes_in_circle(global_position, _spray().radius):
		if covers(hurtbox.global_position, 4.0):
			_hit(hurtbox, (hurtbox.global_position - global_position).normalized())


func _draw() -> void:
	var spray: SprayPattern = _spray()
	var since: float = -time_to_strike()
	if since < 0.0:
		var t: float = clampf(1.0 - time_to_strike() / maxf(pattern.warn_time, 0.001), 0.0, 1.0)
		draw_colored_polygon(fan, Color(pattern.warn_color, pattern.warn_color.a * lerpf(0.5, 1.0, t)))
		var outline: PackedVector2Array = fan.duplicate()
		outline.append(Vector2.ZERO)
		draw_polyline(outline, Color(pattern.warn_color, lerpf(0.5, 1.0, t)), 1.0)
		return
	var segments: int = ceili(spray.radius / maxf(spray.spray_art_length, 1.0))
	if since > maxf(_show_time(), spray.active_time):
		return
	if spray.spray_texture != null:
		# The art at its own size, tiled out along three rays of the fan, each farther piece
		# a frame behind the one before (the sand flies out).
		var size: float = float(spray.spray_texture.get_height())
		var half: float = deg_to_rad(spray.half_angle_degrees)
		for ray: float in [-half * 0.55, 0.0, half * 0.55]:
			var length: float = _ray_length(ray)
			for k in segments:
				var frame: int = int(since * spray.spray_fps) - k
				if frame < 0 or frame >= spray.spray_frames or (k + 1) * spray.spray_art_length > length + 4.0:
					continue
				draw_set_transform(Vector2.from_angle(ray) * k * spray.spray_art_length, ray)
				draw_texture_rect_region(spray.spray_texture, Rect2(-spray.spray_origin, Vector2.ONE * size),
						Rect2(frame * size, 0.0, size, size))
		draw_set_transform(Vector2.ZERO)
		return
	# No art: grains flying out along the fan.
	var t2: float = clampf(since / maxf(spray.active_time, 0.001), 0.0, 1.0)
	for i in 24:
		var angle: float = deg_to_rad(spray.half_angle_degrees) * (fmod(i * 0.618, 1.0) * 2.0 - 1.0)
		var distance: float = spray.radius * t2 * (0.5 + 0.5 * fmod(i * 0.37, 1.0))
		draw_rect(Rect2(Vector2.from_angle(angle) * distance - Vector2.ONE, Vector2(2.0, 2.0)), spray.sand_color)


## How far the fan reaches along an angle (local), from its nearest ray.
func _ray_length(angle: float) -> float:
	var best: float = 0.0
	var best_gap: float = INF
	for i in range(1, fan.size()):
		var gap: float = absf(angle_difference(fan[i].angle(), angle))
		if gap < best_gap:
			best_gap = gap
			best = fan[i].length()
	return best
