class_name WallHazard
extends BossHazard
## One rolling wall of a WallPattern (stage 55): local +x is the way it rolls, the wall
## runs along local y from wall to wall of the room (measured where it rises), with gaps.
## First it shows where it rises and its gaps; then it rolls travel pixels at speed and
## hurts whatever it passes outside the gaps, pushing it along.

## The wall's ends along local y, and the gaps: [from, to] pairs, sorted.
var low: float = -160.0
var high: float = 160.0
var gap_spans: Array[Vector2] = []
var travel: float = 320.0


static func make(from_pattern: WallPattern, host: Node, origin: Vector2, angle: float, hit: int, by: Node,
		id: StringName, mask: int, delay: float, rng: RandomNumberGenerator) -> WallHazard:
	var wall: WallHazard = WallHazard.new()
	wall.setup(from_pattern, hit, by, id, mask, delay)
	wall.rotation = angle
	BossHazard.place(wall, host, origin)
	const FAR: float = 400.0
	# It rises behind the boss, half its travel back or against the room's wall.
	var back: float = maxf(wall._reach(origin, angle + PI, from_pattern.travel * 0.5) - from_pattern.half_depth, 0.0)
	var start: Vector2 = origin - Vector2.from_angle(angle) * back
	wall.global_position = start
	var side: float = angle + PI * 0.5
	wall.high = maxf(wall._reach(start, side, FAR), 16.0)
	wall.low = -maxf(wall._reach(start, side + PI, FAR), 16.0)
	wall.travel = minf(from_pattern.travel, maxf(wall._reach(start, angle, FAR), 16.0))
	wall._place_gaps(from_pattern, rng)
	return wall


## The gaps at random, apart from each other and inside the wall.
func _place_gaps(from_pattern: WallPattern, rng: RandomNumberGenerator) -> void:
	var width: float = from_pattern.gap_width
	var count: int = maxi(from_pattern.gaps, 0)
	var room: float = high - low - width * count
	if count == 0 or room <= 0.0:
		return
	# Splits the wall's spare length at random among the solid parts.
	var cuts: Array[float] = []
	for i in count:
		cuts.append(rng.randf() * room)
	cuts.sort()
	for i in count:
		var from: float = low + cuts[i] + width * i
		gap_spans.append(Vector2(from, from + width))


func _wall() -> WallPattern:
	return pattern as WallPattern


## How far it has rolled (0 until the strike).
func rolled_at(time_from_now: float) -> float:
	var since: float = time_from_now - time_to_strike()
	return clampf(since * _wall().speed, 0.0, travel)


func is_finished() -> bool:
	return -time_to_strike() > travel / maxf(_wall().speed, 1.0)


func in_gap(y: float, margin: float) -> bool:
	for gap: Vector2 in gap_spans:
		if y - margin >= gap.x and y + margin <= gap.y:
			return true
	return false


func threatens(point: Vector2, margin: float, from_time: float, to_time: float) -> bool:
	if to_time < time_to_strike() or from_time > time_to_strike() + travel / maxf(_wall().speed, 1.0):
		return false
	var local: Vector2 = (point - global_position).rotated(-rotation)
	if local.y < low - margin or local.y > high + margin or in_gap(local.y, margin):
		return false
	var depth: float = _wall().half_depth + margin
	return local.x >= rolled_at(from_time) - depth and local.x <= rolled_at(to_time) + depth


func _update(_delta: float) -> void:
	if time_to_strike() > 0.0:
		return
	var x: float = rolled_at(0.0)
	var along: Vector2 = Vector2.from_angle(rotation)
	var side: float = rotation + PI * 0.5
	for part: Vector2 in _solid_parts():
		var from: Vector2 = global_position + along * x + Vector2.from_angle(side) * part.x
		for hurtbox: Hurtbox in _hurtboxes_in_band(from, side, part.y - part.x, _wall().half_depth):
			_hit(hurtbox, along)


## The solid stretches of the wall along local y, [from, to] pairs.
func _solid_parts() -> Array[Vector2]:
	var parts: Array[Vector2] = []
	var from: float = low
	for gap: Vector2 in gap_spans:
		if gap.x > from:
			parts.append(Vector2(from, gap.x))
		from = gap.y
	if high > from:
		parts.append(Vector2(from, high))
	return parts


## A stretch of the wall at x from local y from to y to: the strip's square frames
## stacked down it (the art is drawn rolling right, seamless top to bottom), the last
## one cut to fit; without art a band in color.
func _draw_column(texture: Texture2D, frames: int, frame: int, x: float, from: float, to: float, depth: float,
		color: Color, alpha: float) -> void:
	if texture == null:
		draw_rect(Rect2(x - depth, from, depth * 2.0, to - from), Color(color, color.a * alpha))
		return
	var size: float = float(texture.get_height())
	var source_x: float = float(posmod(frame, maxi(frames, 1))) * size
	var y: float = from
	while y < to:
		var piece: float = minf(size, to - y)
		draw_texture_rect_region(texture, Rect2(x - size * 0.5, y, size, piece), Rect2(source_x, 0.0, size, piece),
				Color(1.0, 1.0, 1.0, alpha))
		y += piece


func _draw() -> void:
	if age < start_delay:
		return
	var strike: float = time_to_strike()
	var warning: bool = strike > 0.0
	var x: float = 0.0 if warning else rolled_at(0.0)
	var texture: Texture2D = pattern.warn_texture if warning else pattern.strike_texture
	var frames: int = pattern.warn_frames if warning else pattern.strike_frames
	var fps: float = pattern.warn_fps if warning else pattern.strike_fps
	var frame: int = BossHazard.frame_at(age, fps, frames)
	var t: float = 1.0 - strike / maxf(pattern.warn_time, 0.001)
	var alpha: float = lerpf(0.45, 1.0, t) if warning else 1.0
	var depth: float = _wall().half_depth
	var color: Color = pattern.warn_color if warning else pattern.strike_color
	for part: Vector2 in _solid_parts():
		_draw_column(texture, frames, frame, x, part.x, part.y, depth, color, alpha)
	if warning:
		# Arrows along the way it will roll, in the gaps' colour, so the side reads at once.
		for part: Vector2 in _solid_parts():
			var mid: float = (part.x + part.y) * 0.5
			draw_line(Vector2(depth + 2.0, mid), Vector2(depth + 14.0, mid), Color(color, alpha), 2.0)
			draw_line(Vector2(depth + 14.0, mid), Vector2(depth + 9.0, mid - 4.0), Color(color, alpha), 2.0)
			draw_line(Vector2(depth + 14.0, mid), Vector2(depth + 9.0, mid + 4.0), Color(color, alpha), 2.0)
