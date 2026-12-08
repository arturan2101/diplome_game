class_name TrailHazard
extends CellHazard
## The dashes of a TrailPattern (stage 55): the path's points (world), when the boss
## reaches each, and the cells that catch fire as he passes. Moves its caster.

var points: PackedVector2Array = PackedVector2Array()
## Seconds after the strike the boss reaches each point.
var arrivals: PackedFloat32Array = PackedFloat32Array()


func set_level(level: Level) -> void:
	_level = level
	_tile = float(level.theme.tile_size)


## Works out the arrivals and the cells' fire from the path.
func schedule(speed: float, burn_time: float) -> void:
	arrivals = PackedFloat32Array([0.0])
	var when: float = 0.0
	for i in range(1, points.size()):
		var from: Vector2 = points[i - 1]
		var length: float = from.distance_to(points[i])
		var steps: int = maxi(ceili(length / (_tile * 0.5)), 1)
		for s in steps + 1:
			var t: float = float(s) / steps
			var at: float = when + length * t / maxf(speed, 1.0)
			burn(_level.cell_at(from.lerp(points[i], t)), at, at + burn_time)
		when += length / maxf(speed, 1.0)
		arrivals.append(when)


func dash_end() -> float:
	return arrivals[arrivals.size() - 1] if not arrivals.is_empty() else 0.0


## Where the boss is since seconds after the strike.
func body_at(since: float) -> Vector2:
	if points.is_empty():
		return global_position
	for i in range(1, points.size()):
		if since <= arrivals[i]:
			var span: float = maxf(arrivals[i] - arrivals[i - 1], 0.001)
			return points[i - 1].lerp(points[i], clampf((since - arrivals[i - 1]) / span, 0.0, 1.0))
	return points[points.size() - 1]


func _update(delta: float) -> void:
	super(delta)
	var since: float = -time_to_strike()
	if since < 0.0 or since > dash_end() + 0.05:
		return
	var body: Vector2 = body_at(since)
	if is_instance_valid(caster) and caster is Node2D:
		(caster as Node2D).global_position = body
	for hurtbox: Hurtbox in _hurtboxes_in_circle(body, (pattern as TrailPattern).body_radius):
		_hit(hurtbox, (hurtbox.global_position - body).normalized())


func _draw() -> void:
	super()
	if time_to_strike() > 0.0 and points.size() > 1:
		# The path, brightening before the dash.
		var t: float = 1.0 - time_to_strike() / maxf(pattern.warn_time, 0.001)
		for i in range(1, points.size()):
			draw_line(to_local(points[i - 1]), to_local(points[i]), Color(pattern.warn_color, lerpf(0.3, 0.9, t)), 3.0)
