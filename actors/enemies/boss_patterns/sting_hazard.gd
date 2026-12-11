class_name StingHazard
extends BossHazard
## One sting of a StingPattern (stage 55): its mark (a later sting aims when its turn
## comes, from where the boss is at the player), then the stab and its venom.

var spot: Vector2 = Vector2.ZERO
var _aimed: bool = false
var _stung: bool = false
var _stung_age: float = 0.0


func _sting() -> StingPattern:
	return pattern as StingPattern


func aim(from: Vector2, target: Vector2) -> void:
	spot = _sting().spot_for(from, target)
	_aimed = true
	_strike_played = true
	_pose(StringName(pattern.cast_animation), _sting().coiled_frame)


func is_finished() -> bool:
	return _stung and age - _stung_age > 0.2


func threatens(point: Vector2, margin: float, from_time: float, to_time: float) -> bool:
	if not _aimed or _stung:
		return false
	var strike: float = time_to_strike()
	return from_time <= strike and to_time >= strike and point.distance_to(spot) <= _sting().radius + margin


func _update(_delta: float) -> void:
	if _stung or age < start_delay:
		return
	if not _aimed:
		var from: Vector2 = _caster_position(global_position)
		aim(from, _target_position(from + Vector2.DOWN * _sting().reach))
	if time_to_strike() > 0.0:
		return
	_stung = true
	_stung_age = age
	_release_pose()
	var sting: StingPattern = _sting()
	Sound.play_at(pattern.strike_sound, spot)
	for hurtbox: Hurtbox in _hurtboxes_in_circle(spot, sting.radius):
		if _hit(hurtbox, (hurtbox.global_position - spot).normalized()):
			var player: Player = hurtbox.get_parent() as Player
			if player != null:
				player.slow(sting.slow_multiplier, sting.slow_time)
	var venom: StripSprite = StripSprite.spawn(get_parent(), spot, sting.hit_texture, sting.hit_frames, sting.hit_fps)
	if venom != null:
		venom.centered = false
		venom.offset = -sting.hit_pivot


func _draw() -> void:
	if not _aimed or _stung:
		return
	var t: float = clampf((age - start_delay) / maxf(pattern.warn_time, 0.001), 0.0, 1.0)
	var at: Vector2 = to_local(spot)
	var radius: float = _sting().radius
	draw_circle(at, radius, Color(pattern.warn_color, pattern.warn_color.a * t))
	draw_arc(at, radius, 0.0, TAU, 24, Color(pattern.warn_color, lerpf(0.4, 1.0, t)), 1.5)
