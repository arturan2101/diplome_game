class_name BlinkHazard
extends BossHazard
## The blinks of a BlinkPattern (stage 55): gone (buried, out of reach), a mark where he
## will appear, the appear animation ending in a cut round the spot; again for a later
## blink.

enum Step { GONE, VANISHING, DONE }

const CUT_SHOW: float = 0.25

## Where he appears this blink (world), when its mark showed (age) and for how long.
var spot: Vector2 = Vector2.ZERO
var blink_start: float = 0.0
var blink_warn: float = 0.0
var blinks_done: int = 0
var step: Step = Step.GONE
var _vanish_start: float = 0.0
var _appearing: bool = false
## The last cut: where and when (age), for its ring.
var _cut_at: Vector2 = Vector2.ZERO
var _cut_age: float = -1.0


func _blink() -> BlinkPattern:
	return pattern as BlinkPattern


## The first blink: gone at once (the wind-up dissolved him), marked behind the target.
func begin(from: Vector2, target: Vector2) -> void:
	# Each cut sounds at its own spot (not the base's one sound where he vanished).
	_strike_played = true
	_bury(true)
	_pose(StringName(pattern.cast_animation), _blink().gone_frame)
	_mark(from, target, age, pattern.warn_time)


func _mark(from: Vector2, target: Vector2, start: float, warn: float) -> void:
	var away: Vector2 = from.direction_to(target) if from.distance_to(target) > 1.0 else Vector2.DOWN
	spot = _floor_spot(target + away * _blink().behind_distance)
	blink_start = start
	blink_warn = warn
	step = Step.GONE
	_appearing = false


func time_to_strike() -> float:
	return blink_start + blink_warn - age if step == Step.GONE else INF


func is_finished() -> bool:
	return step == Step.DONE and age - blink_start - blink_warn > 0.4


func threatens(point: Vector2, margin: float, from_time: float, to_time: float) -> bool:
	if step != Step.GONE:
		return false
	var strike: float = time_to_strike()
	return from_time <= strike and to_time >= strike and point.distance_to(spot) <= _blink().slash_radius + margin


func _update(_delta: float) -> void:
	var blink: BlinkPattern = _blink()
	match step:
		Step.GONE:
			var left: float = time_to_strike()
			if left <= blink.appear_time and not _appearing:
				_appearing = true
				_move_caster(spot)
				_pose(blink.appear_animation)
			if left > 0.0:
				return
			_strike()
		Step.VANISHING:
			if age - _vanish_start < blink.vanish_time:
				return
			_bury(true)
			_pose(StringName(pattern.cast_animation), blink.gone_frame)
			_mark(spot, _target_position(spot + Vector2.DOWN * 32.0), age, blink.next_warn_time)


func _strike() -> void:
	var blink: BlinkPattern = _blink()
	_bury(false)
	Sound.play_at(pattern.strike_sound, spot)
	for hurtbox: Hurtbox in _hurtboxes_in_circle(spot, blink.slash_radius):
		_hit(hurtbox, (hurtbox.global_position - spot).normalized())
	for i in blink.slash_bursts:
		var at: Vector2 = spot + Vector2.from_angle(TAU * i / maxi(blink.slash_bursts, 1)) * blink.slash_radius * 0.75
		StripSprite.spawn(get_parent(), at, blink.slash_texture, blink.slash_frames, blink.slash_fps)
	_cut_at = spot
	_cut_age = age
	blinks_done += 1
	if blinks_done >= maxi(blink.blinks, 1):
		step = Step.DONE
		return
	step = Step.VANISHING
	_vanish_start = age
	_pose(StringName(pattern.cast_animation))


func _draw() -> void:
	var since_cut: float = age - _cut_age
	if _cut_age >= 0.0 and since_cut < CUT_SHOW:
		var t: float = since_cut / CUT_SHOW
		var color: Color = _blink().slash_color
		draw_arc(to_local(_cut_at), _blink().slash_radius * lerpf(0.5, 1.0, t), 0.0, TAU, 32,
				Color(color, color.a * (1.0 - t)), 3.0)
	if step != Step.GONE or age < blink_start:
		return
	var t: float = clampf(1.0 - time_to_strike() / maxf(blink_warn, 0.001), 0.0, 1.0)
	var at: Vector2 = to_local(spot)
	var radius: float = _blink().slash_radius
	draw_circle(at, radius, Color(pattern.warn_color, pattern.warn_color.a * t))
	draw_arc(at, radius, 0.0, TAU, 32, Color(pattern.warn_color, lerpf(0.4, 1.0, t)), 1.5)
