class_name DragonFlight
extends RefCounted
## Where the dragon flies (stage 70). It does not copy the hero's steps: it roams an area
## around them on smooth arcs of its own. Three parts, each frame:
## 1. the middle of the area stays where it is while the hero walks within the leash, and
##    moves after them beyond it;
## 2. a point wanders inside the area (sums of two sines per axis whose periods do not
##    match, so the path does not repeat visibly; no random numbers, so a seed still gives
##    the same run);
## 3. the dragon is drawn to that point like a weight on a damped spring, so it has
##    inertia, leans into turns and never jerks.
## The numbers go over from the small dragon's to the big one's while it grows.

## The shares of the slow and the fast sine, and the fast one's speeds per axis.
const SLOW_SHARE: float = 0.7
const FAST_SHARE: float = 0.3
const SLOW_Y: float = 1.37
const FAST_X: float = 2.23
const FAST_Y: float = 2.81
## Where the sines start, so the two axes are not in step.
const PHASE_Y: float = 1.1
const PHASE_FAST: float = 2.4

var small: DragonFlightData = null
var big: DragonFlightData = null
## 0 = the small dragon's numbers, 1 = the big one's.
var growth: float = 0.0
var position: Vector2 = Vector2.ZERO
var velocity: Vector2 = Vector2.ZERO

var _middle: Vector2 = Vector2.ZERO
var _phase: float = 0.0


func _init(small_data: DragonFlightData, big_data: DragonFlightData) -> void:
	small = small_data
	big = big_data


## Puts the dragon over the hero at once.
func snap_to(hero: Vector2) -> void:
	_middle = hero
	position = _roam_point(1.0)
	velocity = Vector2.ZERO


## One step. roam_scale shrinks the area (a ring of wind should stay near the hero);
## hurry = fly straight to the hero, from where the target is in sight.
func advance(hero: Vector2, delta: float, roam_scale: float = 1.0, hurry: bool = false) -> void:
	var gap: Vector2 = hero - _middle
	var beyond: float = gap.length() - lerpf(small.leash, big.leash, growth)
	if beyond > 0.0:
		_middle += gap.normalized() * beyond * (1.0 - exp(-lerpf(small.catch_up_rate, big.catch_up_rate, growth) * delta))
	_phase += lerpf(small.roam_speed, big.roam_speed, growth) * delta
	var wanted: Vector2 = hero if hurry else _roam_point(roam_scale)
	var time: float = lerpf(small.hurry_time, big.hurry_time, growth) if hurry else lerpf(small.steer_time, big.steer_time, growth)
	# A critically damped spring: the fastest way to the point without swinging past it.
	var stiffness: float = 2.0 / maxf(time, delta)
	velocity += (stiffness * stiffness * (wanted - position) - 2.0 * stiffness * velocity) * delta
	position += velocity * delta


## False for a dragon on its paws (DragonWalk) unless it leaps.
func is_flying() -> bool:
	return true


## For a walking one: on its way, not standing.
func is_moving() -> bool:
	return true


## Its strolling speed, for the pace of the walk loop (0 = it has none).
func walk_speed() -> float:
	return 0.0


## How far the picture's middle is above the dragon's place: a flying one's place is its
## body, a walking one's is on the floor.
func body_lift() -> float:
	return 0.0


func shadow_size() -> Vector2:
	return small.shadow_size.lerp(big.shadow_size, growth)


func shadow_drop() -> float:
	return lerpf(small.shadow_drop, big.shadow_drop, growth)


func _roam_point(roam_scale: float) -> Vector2:
	var wander: Vector2 = Vector2(
			SLOW_SHARE * sin(_phase) + FAST_SHARE * sin(_phase * FAST_X + PHASE_FAST),
			SLOW_SHARE * sin(_phase * SLOW_Y + PHASE_Y) + FAST_SHARE * sin(_phase * FAST_Y))
	return _middle + small.roam_offset.lerp(big.roam_offset, growth) \
			+ wander * small.roam_radius.lerp(big.roam_radius, growth) * roam_scale
