class_name WallPattern
extends BossPattern
## A wall rolling across the arena (stage 55, the Abyss Siren's tide): it rises against
## one side of the room, wall to wall, with a few gaps in it, and rolls straight across
## to the other side. Standing in a gap as it passes is the only safe place on its path.
## The side it comes from is the one behind the boss as seen from the player (along the
## nearer axis), so it always rolls towards the player. With waves above 1, the next
## wall comes from a side turned a quarter round, wave_delay later.

## Pixels a second it rolls, its thickness (half, along the way it rolls) and how far
## it rolls at most: it rises half of that behind the boss (or at the room's wall, if
## nearer) and rolls on to the far wall.
@export var speed: float = 110.0
@export var half_depth: float = 10.0
@export var travel: float = 320.0
## How many gaps, and how wide each is (pixels).
@export var gaps: int = 2
@export var gap_width: float = 40.0
@export var waves: int = 1
@export var wave_delay: float = 1.6


func cast(host: Node, origin: Vector2, target: Vector2, caster: Node, source_id: StringName,
		damage_scale: float, target_mask: int, rng: RandomNumberGenerator) -> Array[BossHazard]:
	var made: Array[BossHazard] = []
	var toward: Vector2 = target - origin
	var angle: float = 0.0 if absf(toward.x) >= absf(toward.y) else PI * 0.5
	if (toward.x if angle == 0.0 else toward.y) < 0.0:
		angle += PI
	Sound.play_at(warn_sound, origin)
	for wave in maxi(waves, 1):
		var turn: float = angle + PI * 0.5 * wave
		made.append(WallHazard.make(self, host, origin, turn, scaled_damage(damage_scale), caster, source_id,
				target_mask, wave_delay * wave, rng))
	return made


func get_duration() -> float:
	return warn_time + wave_delay * (maxi(waves, 1) - 1) + travel / maxf(speed, 1.0)
