class_name AmbushHazard
extends BossHazard
## The ambushes of an AmbushPattern (stage 55): the boss under the sand, its mound
## crawling after the player, then the mark where it stops and the burst there.

enum Step { CRAWL, MARK, SINK, DONE }

const MOUND_COLOR: Color = Color(0.55, 0.42, 0.26, 0.9)

## Where the mound is (world) and where it heads.
var mound: Vector2 = Vector2.ZERO
var step: Step = Step.CRAWL
var ambushes_done: int = 0
var _step_start: float = 0.0
var _heading: float = 0.0
var _emerged: bool = false


func _ambush() -> AmbushPattern:
	return pattern as AmbushPattern


## Goes under at from and starts crawling.
func dive(from: Vector2) -> void:
	_strike_played = true
	_bury(true)
	_pose(StringName(pattern.cast_animation), _ambush().gone_frame)
	mound = from
	_enter(Step.CRAWL)


func _enter(next: Step) -> void:
	step = next
	_step_start = age
	_emerged = false


func time_to_strike() -> float:
	var ambush: AmbushPattern = _ambush()
	match step:
		Step.CRAWL:
			return ambush.travel_time - (age - _step_start) + pattern.warn_time
		Step.MARK:
			return pattern.warn_time - (age - _step_start)
	return INF


func is_finished() -> bool:
	return step == Step.DONE and age - _step_start > 0.5


## Crawling, the mound itself is the danger to keep away from; marked, its spot.
func threatens(point: Vector2, margin: float, from_time: float, to_time: float) -> bool:
	var reach: float = _ambush().emerge_radius + margin
	match step:
		Step.CRAWL:
			return to_time >= 0.0 and point.distance_to(mound) <= reach
		Step.MARK:
			var strike: float = time_to_strike()
			return from_time <= strike and to_time >= strike and point.distance_to(mound) <= reach
	return false


func _update(delta: float) -> void:
	var ambush: AmbushPattern = _ambush()
	var since: float = age - _step_start
	match step:
		Step.CRAWL:
			var target: Vector2 = _target_position(mound)
			var away: float = mound.distance_to(target)
			if away > ambush.stop_distance:
				_heading = mound.angle_to_point(target)
				var next: Vector2 = mound + Vector2.from_angle(_heading) * minf(ambush.mound_speed * delta, away)
				var level: Level = _find_level()
				if level == null or level.cell_type_at(next) != LevelGrid.Cell.WALL:
					mound = next
			_move_caster(mound)
			if since >= ambush.travel_time or away <= ambush.stop_distance:
				mound = _floor_spot(mound)
				_move_caster(mound)
				_enter(Step.MARK)
		Step.MARK:
			if not _emerged and time_to_strike() <= ambush.burst_frames / maxf(ambush.burst_fps, 1.0) * 0.4:
				_emerged = true
				_pose(ambush.emerge_animation)
			if time_to_strike() > 0.0:
				return
			_burst()
		Step.SINK:
			if since < ambush.sink_time:
				return
			_bury(true)
			_pose(StringName(pattern.cast_animation), ambush.gone_frame)
			_enter(Step.CRAWL)


func _burst() -> void:
	var ambush: AmbushPattern = _ambush()
	_bury(false)
	Sound.play_at(pattern.strike_sound, mound)
	for hurtbox: Hurtbox in _hurtboxes_in_circle(mound, ambush.emerge_radius):
		_hit(hurtbox, (hurtbox.global_position - mound).normalized())
	var burst: StripSprite = StripSprite.spawn(get_parent(), mound, ambush.burst_texture, ambush.burst_frames, ambush.burst_fps)
	if burst != null:
		burst.centered = false
		burst.offset = -ambush.burst_pivot
	ambushes_done += 1
	if ambushes_done >= maxi(ambush.ambushes, 1):
		_enter(Step.DONE)
		return
	_enter(Step.SINK)
	_pose(StringName(pattern.cast_animation))


func _draw() -> void:
	var ambush: AmbushPattern = _ambush()
	var at: Vector2 = to_local(mound)
	if step == Step.MARK:
		var t: float = clampf((age - _step_start) / maxf(pattern.warn_time, 0.001), 0.0, 1.0)
		draw_circle(at, ambush.emerge_radius, Color(pattern.warn_color, pattern.warn_color.a * t))
		draw_arc(at, ambush.emerge_radius, 0.0, TAU, 32, Color(pattern.warn_color, lerpf(0.4, 1.0, t)), 1.5)
	if step != Step.CRAWL and step != Step.MARK:
		return
	if ambush.mound_texture == null:
		draw_circle(at, 7.0, MOUND_COLOR)
		return
	# The mound's art moves up its frame: turned so up is the way it crawls.
	draw_set_transform(at, _heading + PI * 0.5)
	_draw_strip(ambush.mound_texture, ambush.mound_frames, BossHazard.frame_at(age, ambush.mound_fps, ambush.mound_frames),
			Vector2.ZERO, 1.0, Vector2(16.0, 15.0))
	draw_set_transform(Vector2.ZERO)
