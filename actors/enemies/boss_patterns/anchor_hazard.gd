class_name AnchorHazard
extends BossHazard
## One throw of an AnchorPattern (stage 55): local +x points where it flies; it lands
## length pixels out. Moves its caster (the boss) along the chain while reeling in.

var length: float = 0.0
var _landed: bool = false
## Where the caster stood (local), so the chain is drawn from him as he comes.
var _caster_from: Vector2 = Vector2.ZERO


static func make(from_pattern: AnchorPattern, host: Node, origin: Vector2, target: Vector2, hit: int,
		by: Node, id: StringName, mask: int) -> AnchorHazard:
	var anchor: AnchorHazard = AnchorHazard.new()
	anchor.setup(from_pattern, hit, by, id, mask)
	anchor.rotation = origin.angle_to_point(target)
	BossHazard.place(anchor, host, origin)
	# It lands a little past the player, short of the wall (the boss must fit there).
	var wanted: float = clampf(origin.distance_to(target) + 24.0, 48.0, from_pattern.reach)
	anchor.length = maxf(minf(wanted, anchor._reach(origin, anchor.rotation, from_pattern.reach) - 14.0), 0.0)
	return anchor


func _anchor() -> AnchorPattern:
	return pattern as AnchorPattern


func fly_time() -> float:
	return length / maxf(_anchor().fly_speed, 1.0)


func reel_start() -> float:
	return fly_time() + _anchor().pause


func reel_time() -> float:
	return length / maxf(_anchor().reel_speed, 1.0)


## How far out the anchor is, since seconds after the strike.
func head_at(since: float) -> float:
	return clampf(since * _anchor().fly_speed, 0.0, length)


## How far the boss has come along the chain.
func reeled_at(since: float) -> float:
	return clampf((since - reel_start()) * _anchor().reel_speed, 0.0, length)


func is_finished() -> bool:
	return -time_to_strike() > reel_start() + reel_time() + 0.1


func threatens(point: Vector2, margin: float, from_time: float, to_time: float) -> bool:
	var strike: float = time_to_strike()
	if to_time < strike or from_time > strike + reel_start() + reel_time():
		return false
	var local: Vector2 = (point - global_position).rotated(-rotation)
	var width: float = maxf(_anchor().head_radius, _anchor().chain_half_width) + margin
	if local.x >= -margin and local.x <= length + margin and absf(local.y) <= width:
		return true
	var land: float = strike + fly_time()
	return from_time <= land and to_time >= land and local.distance_to(Vector2(length, 0.0)) <= _anchor().impact_radius + margin


func _update(delta: float) -> void:
	var since: float = -time_to_strike()
	if since < 0.0:
		return
	var along: Vector2 = Vector2.from_angle(rotation)
	var side: Vector2 = along.orthogonal()
	if since < fly_time():
		for hurtbox: Hurtbox in _hurtboxes_in_circle(to_global(Vector2(head_at(since), 0.0)), _anchor().head_radius):
			_hit(hurtbox, along)
		return
	if not _landed:
		_landed = true
		var at: Vector2 = to_global(Vector2(length, 0.0))
		Sound.play_at(pattern.strike_sound, at)
		for hurtbox: Hurtbox in _hurtboxes_in_circle(at, _anchor().impact_radius):
			_hit(hurtbox, (hurtbox.global_position - at).normalized())
	if since < reel_start():
		return
	var reeled: float = reeled_at(since)
	if is_instance_valid(caster) and caster is Node2D:
		(caster as Node2D).global_position = to_global(Vector2(reeled, 0.0))
	for hurtbox: Hurtbox in _hurtboxes_in_band(to_global(Vector2(reeled, 0.0)), rotation, length - reeled,
			_anchor().chain_half_width):
		var across: float = signf((hurtbox.global_position - global_position).dot(side))
		_hit(hurtbox, side * (across if across != 0.0 else 1.0))


func _draw() -> void:
	if age < start_delay:
		return
	var since: float = -time_to_strike()
	var anchor: AnchorPattern = _anchor()
	if since < 0.0:
		# The line it will fly along and where it bites in, brightening.
		var t: float = 1.0 - time_to_strike() / maxf(pattern.warn_time, 0.001)
		_draw_band(pattern.warn_texture, pattern.warn_frames, BossHazard.frame_at(age, pattern.warn_fps, pattern.warn_frames),
				0.0, length, anchor.chain_half_width * 2.0, pattern.warn_color, lerpf(0.35, 0.9, t))
		draw_arc(Vector2(length, 0.0), anchor.impact_radius, 0.0, TAU, 24, Color(pattern.warn_color, lerpf(0.35, 0.9, t)), 1.5)
		return
	var head: float = head_at(since)
	var tail: float = reeled_at(since)
	_draw_band(anchor.chain_texture, 1, 0, tail, head, anchor.chain_half_width * 2.0, pattern.strike_color, 1.0)
	if anchor.anchor_texture != null:
		var size: float = float(anchor.anchor_texture.get_height())
		var frame: int = BossHazard.frame_at(since, 12.0, anchor.anchor_frames) if since < fly_time() else 0
		draw_texture_rect_region(anchor.anchor_texture, Rect2(head - size * 0.5, -size * 0.5, size, size),
				Rect2(frame * size, 0.0, size, size))
	else:
		draw_circle(Vector2(head, 0.0), anchor.head_radius, pattern.strike_color)
	var landed_for: float = since - fly_time()
	if anchor.impact_texture != null and landed_for >= 0.0 and landed_for < 0.4:
		var blow: float = float(anchor.impact_texture.get_height())
		var blow_frame: int = mini(int(landed_for / 0.4 * anchor.impact_frames), anchor.impact_frames - 1)
		draw_texture_rect_region(anchor.impact_texture, Rect2(length - blow * 0.5, -blow * 0.5, blow, blow),
				Rect2(blow_frame * blow, 0.0, blow, blow))
