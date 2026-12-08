class_name MineHazard
extends BossHazard
## One ingot of a MinePattern (stage 55): it is tossed at the strike, lands fly_time
## later, glows for fuse_time and then blows up round itself once.

const BLAST_SHOW: float = 0.4

## Where it was thrown from (world).
var from: Vector2 = Vector2.ZERO
var _blown: bool = false


func _mine() -> MinePattern:
	return pattern as MinePattern


## Seconds from now until it blows up.
func time_to_blast() -> float:
	return time_to_strike() + _mine().fly_time + _mine().fuse_time


func is_finished() -> bool:
	return time_to_blast() < -BLAST_SHOW


func threatens(point: Vector2, margin: float, from_time: float, to_time: float) -> bool:
	var blast: float = time_to_blast()
	return from_time <= blast and to_time >= blast and point.distance_to(global_position) <= _mine().blast_radius + margin


func _update(_delta: float) -> void:
	if _blown or time_to_blast() > 0.0:
		return
	_blown = true
	Sound.play_at(pattern.strike_sound, global_position)
	for hurtbox: Hurtbox in _hurtboxes_in_circle(global_position, _mine().blast_radius):
		_hit(hurtbox, (hurtbox.global_position - global_position).normalized())


func _draw() -> void:
	if age < start_delay:
		return
	var mine: MinePattern = _mine()
	var since: float = -time_to_strike()
	var blast: float = time_to_blast()
	if blast < 0.0:
		_draw_frame(mine.blast_texture, mine.blast_frames, mini(int(-blast / BLAST_SHOW * mine.blast_frames), mine.blast_frames - 1),
				Vector2.ZERO, Color(1.0, 0.55, 0.2), mine.blast_radius)
		return
	if since < mine.fly_time:
		# In the air: along an arc from the boss, before the strike still in his hands.
		var t: float = clampf(since / maxf(mine.fly_time, 0.001), 0.0, 1.0)
		var at: Vector2 = to_local(from).lerp(Vector2.ZERO, t) + Vector2(0.0, -mine.arc_height * 4.0 * t * (1.0 - t))
		if since >= 0.0:
			_draw_frame(mine.fly_texture, mine.fly_frames, BossHazard.frame_at(since, 12.0, mine.fly_frames), at,
					Color(1.0, 0.5, 0.2), 5.0)
		return
	# Lying: the blast's reach brightens round it as the fuse burns down.
	var fuse: float = clampf((since - mine.fly_time) / maxf(mine.fuse_time, 0.001), 0.0, 1.0)
	var flicker: float = 0.75 if fuse > 0.7 and int(age * 16.0) % 2 == 0 else 1.0
	draw_circle(Vector2.ZERO, mine.blast_radius, Color(pattern.warn_color, pattern.warn_color.a * fuse * flicker))
	draw_arc(Vector2.ZERO, mine.blast_radius, 0.0, TAU, 24, Color(pattern.warn_color, lerpf(0.4, 1.0, fuse)), 1.5)
	var lying: Texture2D = mine.lying_texture if mine.lying_texture != null else mine.fly_texture
	var frames: int = mine.lying_frames if mine.lying_texture != null else mine.fly_frames
	_draw_frame(lying, frames, mini(int(fuse * frames), frames - 1) if mine.lying_texture != null else 0, Vector2.ZERO,
			Color(1.0, 0.5, 0.2), 5.0)


func _draw_frame(texture: Texture2D, frames: int, frame: int, at: Vector2, color: Color, radius: float) -> void:
	if texture == null:
		draw_circle(at, radius, color)
		return
	var size: float = float(texture.get_height())
	draw_texture_rect_region(texture, Rect2(at - Vector2.ONE * size * 0.5, Vector2.ONE * size),
			Rect2(posmod(frame, maxi(frames, 1)) * size, 0.0, size, size))
