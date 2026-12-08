class_name SparkHazard
extends BossHazard
## The rings of a SparkPattern (stage 55): every spark's angle, when it sets off and how
## far it flies before a wall stops it.

const SAMPLE_STEP: float = 0.05

## Per spark: angle, set-off time after the strike, reach (pixels).
var _sparks: Array[Vector3] = []


func _spark() -> SparkPattern:
	return pattern as SparkPattern


## Lays out the rings, the first spark of the first ring at the aim.
func aim(angle: float) -> void:
	var spark: SparkPattern = _spark()
	var gap: float = TAU / maxi(spark.count, 1)
	for wave in maxi(spark.waves, 1):
		for i in maxi(spark.count, 1):
			var a: float = angle + gap * (i + 0.5 * wave)
			_sparks.append(Vector3(a, spark.wave_delay * wave, _reach(global_position, a, spark.max_range)))


## A spark's place (local) since seconds after the strike, or null when it is not flying.
func spark_at(spark: Vector3, since: float) -> Variant:
	var flown: float = (since - spark.y) * _spark().speed
	if flown < 0.0 or flown > spark.z:
		return null
	return Vector2.from_angle(spark.x) * flown


func is_finished() -> bool:
	var last: float = 0.0
	for spark: Vector3 in _sparks:
		last = maxf(last, spark.y + spark.z / maxf(_spark().speed, 1.0))
	return -time_to_strike() > last


func threatens(point: Vector2, margin: float, from_time: float, to_time: float) -> bool:
	var strike: float = time_to_strike()
	var local: Vector2 = point - global_position
	var t: float = maxf(from_time, strike)
	while t <= to_time:
		for spark: Vector3 in _sparks:
			var at: Variant = spark_at(spark, t - strike)
			if at != null and (at as Vector2).distance_to(local) <= _spark().spark_radius + margin:
				return true
		t += SAMPLE_STEP
	return false


func _update(_delta: float) -> void:
	var since: float = -time_to_strike()
	if since < 0.0:
		return
	for spark: Vector3 in _sparks:
		var at: Variant = spark_at(spark, since)
		if at == null:
			continue
		for hurtbox: Hurtbox in _hurtboxes_in_circle(to_global(at as Vector2), _spark().spark_radius):
			_hit(hurtbox, Vector2.from_angle(spark.x))


func _draw() -> void:
	if age < start_delay:
		return
	var spark: SparkPattern = _spark()
	var since: float = -time_to_strike()
	if since < 0.0:
		# The anvil glows: a ring of the sparks' set-off.
		var t: float = 1.0 - time_to_strike() / maxf(pattern.warn_time, 0.001)
		draw_arc(Vector2.ZERO, 10.0 + 6.0 * t, 0.0, TAU, 24, Color(pattern.warn_color, lerpf(0.3, 1.0, t)), 2.0)
		return
	for one: Vector3 in _sparks:
		var at: Variant = spark_at(one, since)
		if at == null:
			continue
		if spark.spark_texture == null:
			draw_circle(at as Vector2, spark.spark_radius, pattern.strike_color)
			continue
		var size: float = float(spark.spark_texture.get_height())
		draw_set_transform(at as Vector2, one.x)
		draw_texture_rect_region(spark.spark_texture, Rect2(-size * 0.5, -size * 0.5, size, size),
				Rect2(BossHazard.frame_at(since, 12.0, spark.spark_frames) * size, 0.0, size, size))
		draw_set_transform(Vector2.ZERO)
