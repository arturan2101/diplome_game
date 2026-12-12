class_name WhirlwindData
extends SpellData
## Whirlwind: a ring of wind around the caster for a few seconds. Every tick it hurts
## the enemies inside it (not behind walls) and pushes them out. (Until stage 57 the
## sandstorm was a whirlwind that slowed; it is quicksand now, a ZoneData patch.)

## Rounding guard for duration / tick_interval (2.0 / 0.25 must give 8 ticks, not 9).
const TICK_EPSILON: float = 0.001

## Damage per tick at levels 1, 2, 3.
@export var damage: PackedInt32Array = PackedInt32Array([4, 5, 6])
## Radius in pixels at levels 1, 2, 3.
@export var radius: PackedFloat32Array = PackedFloat32Array([32.0, 38.0, 44.0])
## Seconds the whirlwind lasts at levels 1, 2, 3.
@export var duration: PackedFloat32Array = PackedFloat32Array([2.0, 2.5, 3.0])
## Seconds between ticks.
@export var tick_interval: float = 0.25
## Push away from the caster, pixels per second.
@export var knockback: float = 120.0
## Seconds an enemy hit by a tick stays frozen at levels 1, 2, 3; empty = the wind
## does not freeze. Bosses do not freeze.
@export var freeze_time: PackedFloat32Array = PackedFloat32Array()
## An enemy hit by a tick walks at slow_multiplier for slow_time seconds; 0 = no
## slowing.
@export var slow_multiplier: float = 1.0
@export var slow_time: float = 0.0

@export_group("Look")
## false: the look is a ring centred on the caster, stretched so its width covers the
## radius. true: an upright funnel (the air element v3 tornado) at the
## art's own size, its pixel look_pivot standing on the caster's feet, look_feet_offset
## from the caster's origin, drawn behind the caster (no element covers the hero).
@export var look_at_feet: bool = false
@export var look_pivot: Vector2 = Vector2(32.0, 50.0)
@export var look_feet_offset: Vector2 = Vector2(0.0, 6.0)


## True if the ticks do more than hurt (freeze or slow).
func has_status() -> bool:
	return not freeze_time.is_empty() or slow_time > 0.0


## Ticks of one cast: the first comes at once, then one every tick_interval.
func ticks_at(level: int) -> int:
	if tick_interval <= 0.0:
		return 1
	return maxi(1, ceili(float_at(duration, level) / tick_interval - TICK_EPSILON))


func power_at(level: int) -> float:
	return float(int_at(damage, level) * ticks_at(level))


func card_damage(level: int) -> int:
	return int_at(damage, level)
