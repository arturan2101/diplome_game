class_name DragonWalk
extends DragonFlight
## A dragon that goes on its paws (stage 72, the author's rule for the maned Beast). It
## takes DragonFlight's place, so the rest of the dragon does not care. Near the hero it
## strolls: walks to a spot of its area, stands a while, picks the next one (no random
## numbers: the spots go round by the golden angle). When the hero is beyond the leash, or
## it has to breathe from the hero's place, it runs after them. It walks along the level's
## grid paths like the enemies, round walls and pits; only where there is no way over the
## floor (the hero dashed over a pit) it leaps with its wings.

## Turns from one spot to the next, radians, and how the distance changes: both never
## repeat evenly.
const GOLDEN_ANGLE: float = 2.399963
const GOLDEN_SHARE: float = 0.618034
## A point of the way counts as reached this near.
const REACH: float = 3.0
## Following ends at this share of the leash.
const NEAR_SHARE: float = 0.6
## A stroll whose way is longer than this many times the straight line is not worth it.
const DETOUR: float = 2.0

var level: Level = null

var _way: PackedVector2Array = PackedVector2Array()
var _at: int = 0
var _following: bool = false
var _leaping: bool = false
var _rest_left: float = 0.0
var _repath_left: float = 0.0
var _lost: float = 0.0
var _spot: int = 0
var _height: float = 0.0


func _init(small_data: DragonWalkData, big_data: DragonWalkData, ground: Level) -> void:
	super(small_data, big_data)
	level = ground


func snap_to(hero: Vector2) -> void:
	position = _on_floor(hero + Vector2(-small.roam_radius.x * 0.5, 0.0), hero)
	velocity = Vector2.ZERO
	_way.clear()
	_following = false
	_leaping = false
	_height = 0.0
	_lost = 0.0
	_rest_left = _value(&"rest_time")


func advance(hero: Vector2, delta: float, roam_scale: float = 1.0, hurry: bool = false) -> void:
	if _leaping:
		_leap(hero, delta)
		return
	_height = move_toward(_height, 0.0, _value(&"leap_height") * delta / 0.15)
	var gap: float = position.distance_to(hero)
	var reach: float = _value(&"leash") * roam_scale
	if gap > _value(&"leap_distance"):
		_leaping = true
		return
	if hurry or gap > reach:
		_following = true
	elif _following and gap < reach * NEAR_SHARE:
		_following = false
		_way.clear()
		_rest_left = _value(&"rest_time")
	if _following:
		_follow(hero, delta)
	else:
		_stroll(hero, delta, roam_scale)
	var walk_speed: float = _value(&"walk_speed")
	var top: float = clampf(gap * 2.0, walk_speed, _value(&"run_speed")) if _following else walk_speed
	_step(top, delta)


## In the air during a leap; otherwise it walks.
func is_flying() -> bool:
	return _leaping


func is_moving() -> bool:
	return _at < _way.size()


func body_lift() -> float:
	return _value(&"body_lift") + _height


## Its strolling speed (the walk loop is drawn for it).
func walk_speed() -> float:
	return _value(&"walk_speed")


func _follow(hero: Vector2, delta: float) -> void:
	_repath_left -= delta
	if _repath_left > 0.0:
		return
	_repath_left = _value(&"repath_time")
	if _find_way(hero):
		_lost = 0.0
		return
	_lost += _value(&"repath_time")
	if _lost >= _value(&"lost_time"):
		_leaping = true


func _stroll(hero: Vector2, delta: float, roam_scale: float) -> void:
	_lost = 0.0
	if is_moving():
		return
	_rest_left -= delta
	if _rest_left > 0.0:
		return
	_spot += 1
	var share: float = 0.5 + 0.5 * fposmod(_spot * GOLDEN_SHARE, 1.0)
	var goal: Vector2 = hero + small.roam_offset.lerp(big.roam_offset, growth) \
			+ Vector2.from_angle(_spot * GOLDEN_ANGLE) * small.roam_radius.lerp(big.roam_radius, growth) * share * roam_scale
	# A spot in a wall or behind one: the next frame tries the next spot.
	if level != null and level.grid != null and not level.grid.is_floor(level.cell_at(goal)):
		return
	if not _find_way(goal):
		return
	var length: float = position.distance_to(_way[0])
	for i in range(1, _way.size()):
		length += _way[i - 1].distance_to(_way[i])
	if length > position.distance_to(goal) * DETOUR + REACH:
		_way.clear()
		return
	_rest_left = _value(&"rest_time")


## One step along the way, slowing down and turning with some inertia.
func _step(top: float, delta: float) -> void:
	while is_moving() and position.distance_to(_way[_at]) <= REACH:
		_at += 1
	var wanted: Vector2 = Vector2.ZERO
	if is_moving():
		wanted = position.direction_to(_way[_at]) * top
	velocity = velocity.move_toward(wanted, _value(&"acceleration") * delta)
	# Never past the point it goes to, so it keeps to the way round corners.
	var step: Vector2 = velocity * delta
	if is_moving() and step.length() > position.distance_to(_way[_at]):
		step = _way[_at] - position
	if level == null or level.grid == null or level.grid.is_walkable(level.cell_at(position + step)) \
			or not level.grid.is_walkable(level.cell_at(position)):
		position += step
	else:
		velocity = Vector2.ZERO


## Straight over whatever is between, then down on the floor by the hero.
func _leap(hero: Vector2, delta: float) -> void:
	var height: float = _value(&"leap_height")
	_height = move_toward(_height, height, height * delta / 0.15)
	var landing: Vector2 = _on_floor(hero, hero)
	var speed: float = _value(&"leap_speed")
	velocity = position.direction_to(landing) * speed
	position = position.move_toward(landing, speed * delta)
	if position.distance_to(landing) <= REACH:
		_leaping = false
		_following = false
		_lost = 0.0
		_way.clear()
		velocity = Vector2.ZERO
		_rest_left = _value(&"rest_time")


## The way over the floor to a goal into _way; false if there is none.
func _find_way(goal: Vector2) -> bool:
	_way.clear()
	_at = 0
	if level == null or level.grid == null:
		_way.append(goal)
		return true
	var points: PackedVector2Array = level.find_path(position, goal)
	if points.is_empty():
		return false
	# The first point is the cell it stands on: going back to its middle would jerk.
	for i in range(1, points.size()):
		_way.append(points[i])
	# The last one is the goal's cell: go to the goal itself.
	if level.grid.is_floor(level.cell_at(goal)):
		if _way.is_empty():
			_way.append(goal)
		else:
			_way[_way.size() - 1] = goal
	elif _way.is_empty():
		_way.append(points[0])
	return true


## This point if it is floor, else the other one, or the middle of the floor cell nearest
## to it.
func _on_floor(point: Vector2, otherwise: Vector2) -> Vector2:
	if level == null or level.grid == null or level.grid.is_floor(level.cell_at(point)):
		return point
	return level.nearest_safe_position(otherwise)


## A number of DragonWalkData between the small dragon's and the big one's.
func _value(key: StringName) -> float:
	return lerpf(float(small.get(key)), float(big.get(key)), growth)
