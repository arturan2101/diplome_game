class_name ZoneData
extends SpellData
## A patch on the floor (stage 40): the lava pool, the vines, the meteor and (stage 57)
## the quicksand. It lands on the nearest visible enemy within auto_aim_radius, or
## cast_distance ahead (stage 58: the vines' field opens round the caster instead), and
## stays for a while: every tick it hurts the enemies on it and may root, slow or drag
## them. The meteor first falls (impact_delay) and hits hard
## where it lands, then leaves lava.
## The behaviour lives in ZoneSpell and SpellZone.

## Rounding guard for duration / tick_interval (as in WhirlwindData).
const TICK_EPSILON: float = 0.001

## Damage per tick at levels 1, 2, 3; seconds between ticks; seconds the patch lasts.
@export var tick_damage: PackedInt32Array = PackedInt32Array([6, 7, 8])
@export var tick_interval: float = 0.5
@export var duration: PackedFloat32Array = PackedFloat32Array([4.0, 4.5, 5.0])
## Radius of the patch, pixels, at levels 1, 2, 3.
@export var radius: PackedFloat32Array = PackedFloat32Array([28.0, 32.0, 36.0])
## Where it lands without an enemy to aim at, pixels ahead (closer if a wall is nearer).
@export var cast_distance: float = 64.0
## An enemy on the patch is rooted for this many seconds at every tick (the vines);
## 0 = no rooting.
@export var root_time: float = 0.0
## An enemy on the patch walks at slow_multiplier for slow_time seconds; 0 = no slowing.
@export var slow_multiplier: float = 1.0
@export var slow_time: float = 0.0
## The patch drags what it aims at within pull_radius (0 = the patch's radius) towards
## its centre at pull_speed pixels a second while it lasts; 0 = no pull. Stage 55: the
## Abyss Siren's whirlpools drag the player; stage 57: the quicksand drags the enemies
## (not the ones no blow pushes, Enemy.can_be_pushed()).
@export var pull_speed: float = 0.0
@export var pull_radius: float = 0.0
## Stage 58 (the vines' field): the patch opens round the caster, not on an enemy.
@export var cast_on_caster: bool = false
## Only what walks is hurt and held: whoever flies (Enemy.is_flying(): the ghost, the
## spore bat) is left alone.
@export var ground_only: bool = false
## A boss on the patch is rooted once per patch, for this many seconds; 0 = bosses are
## not rooted.
@export var boss_root_time: float = 0.0
@export_group("Impact")
## Sound of the impact (the meteor, a geyser), stage 46.
@export var impact_sound: StringName = &""
## The meteor: seconds of falling before the impact (its shadow grows on the floor),
## the impact's damage at levels 1, 2, 3, its radius and push. 0 damage = no impact.
@export var impact_delay: float = 0.0
@export var impact_damage: PackedInt32Array = PackedInt32Array()
@export var impact_radius: float = 0.0
@export var impact_knockback: float = 0.0
@export_group("Look")
## Radius of the patch in the art at levels 1, 2, 3 (the art is scaled to the patch).
@export var look_radius: PackedFloat32Array = PackedFloat32Array()
## Stage 57 (the vines v3): the pixel of the art on the patch's centre (zero = the
## frame's centre), and a second layer per level drawn over the actors (the near thorns,
## so a rooted enemy stands between the pool and them), started with the patch's art on
## the same pivot and scale; empty = one layer under the actors.
@export var look_pivot: Vector2 = Vector2.ZERO
@export var front_animations: Array[StringName] = []
## Frames of the patch's art (the level's animation and the front layer); null = frames.
## The meteor keeps its fall, shadow and impact in frames and its lava here.
@export var look_frames: SpriteFrames


func patch_frames() -> SpriteFrames:
	return look_frames if look_frames != null else frames


## The patch's animation at a level from names (level_animations, front_animations),
## &"" without one or without that art.
func patch_animation(names: Array[StringName], level: int) -> StringName:
	var art: SpriteFrames = patch_frames()
	if names.is_empty() or art == null:
		return &""
	var animation: StringName = names[clampi(level, 1, names.size()) - 1]
	return animation if art.has_animation(animation) else &""


## The grab's animation for an enemy size (EnemyData.GRAB_*) from names
## (grab_animations, grab_front_animations), &"" without one.
func grab_animation(names: Array[StringName], size: int) -> StringName:
	return patch_animation(names, size + 1)


## The grab's pixel on the feet and its scale for an enemy size.
func grab_pivot(size: int) -> Vector2:
	return grab_pivots[clampi(size, 0, grab_pivots.size() - 1)] if not grab_pivots.is_empty() else Vector2.ZERO


func grab_scale(size: int) -> float:
	return SpellData.float_at(grab_scales, size + 1) if not grab_scales.is_empty() else 1.0
## The meteor: the falling rock (loops while it falls from fall_height above the spot),
## its shadow on the floor (stretched over impact_delay) and the impact (once). The
## centre of the rock and of the impact in their frames, for the pivot.
@export var fall_animation: StringName = &""
@export var shadow_animation: StringName = &""
@export var impact_animation: StringName = &""
@export var fall_height: float = 80.0
@export var fall_pivot: Vector2 = Vector2(16.0, 21.0)
@export var impact_pivot: Vector2 = Vector2(32.0, 36.0)
## Tint of the shadow (the warning on the floor); above 1 brightens a warning that is
## too dark to read on its floor (the Mycelium Mother's root cracks, stage 48).
@export var shadow_modulate: Color = Color.WHITE
@export_group("Grab")
## Stage 58: the vines grab the feet of every enemy they hold, one look per size
## (Enemy.grab_size(): small, medium, large), from patch_frames(): the layer under the
## enemy and the one over it, each size's pixel on the feet (grab_pivots) and its scale
## (grab_scales, 1 when missing). No animation for a size = no grab drawn.
@export var grab_animations: Array[StringName] = []
@export var grab_front_animations: Array[StringName] = []
@export var grab_pivots: Array[Vector2] = []
@export var grab_scales: PackedFloat32Array = PackedFloat32Array()
@export_group("")


func ticks_at(level: int) -> int:
	if tick_interval <= 0.0 or float_at(duration, level) <= 0.0:
		return 0
	return maxi(1, ceili(float_at(duration, level) / tick_interval - TICK_EPSILON))


## A copy whose impact and tick damage are times multiplier (rounded); this one is not
## changed. The spell power and a boss's depth scaling use it.
func scaled(multiplier: float) -> ZoneData:
	var copy: ZoneData = duplicate() as ZoneData
	copy.impact_damage = _times(impact_damage, multiplier)
	copy.tick_damage = _times(tick_damage, multiplier)
	return copy


static func _times(values: PackedInt32Array, multiplier: float) -> PackedInt32Array:
	var result: PackedInt32Array = PackedInt32Array()
	for value: int in values:
		result.append(roundi(value * multiplier))
	return result


func power_at(level: int) -> float:
	return float(int_at(impact_damage, level) + int_at(tick_damage, level) * ticks_at(level))


## The meteor's impact if it has one, else one tick of the patch.
func card_damage(level: int) -> int:
	var impact: int = int_at(impact_damage, level)
	return impact if impact > 0 else int_at(tick_damage, level)
