class_name StingPattern
extends BossPattern
## A tail sting (stage 55, the Sand Scorpion): a mark shows where the stinger comes down
## (towards the player, between min_reach and reach from the boss), the boss holds its
## tail coiled, then stabs; venom slows whoever it hits. A later sting aims again at the
## player, interval after the one before.

@export var stings: int = 1
@export var interval: float = 0.8
@export var reach: float = 56.0
@export var min_reach: float = 20.0
@export var radius: float = 16.0
@export var slow_multiplier: float = 0.5
@export var slow_time: float = 2.0
@export_group("Boss frames")
## Frame of the cast animation held while the mark shows (the tail coiled).
@export var coiled_frame: int = 3
@export_group("Venom look")
## Square frames played once where it stabs, with its floor point.
@export var hit_texture: Texture2D
@export var hit_frames: int = 5
@export var hit_fps: float = 12.0
@export var hit_pivot: Vector2 = Vector2(16.0, 18.0)


func cast(host: Node, origin: Vector2, target: Vector2, caster: Node, source_id: StringName,
		damage_scale: float, target_mask: int, _rng: RandomNumberGenerator) -> Array[BossHazard]:
	Sound.play_at(warn_sound, origin)
	var made: Array[BossHazard] = []
	for i in maxi(stings, 1):
		var sting: StingHazard = StingHazard.new()
		sting.setup(self, scaled_damage(damage_scale), caster, source_id, target_mask, (interval + warn_time) * i)
		BossHazard.place(sting, host, origin)
		if i == 0:
			sting.aim(origin, target)
		made.append(sting)
	return made


## Where the stinger comes down from a boss at from aiming at target.
func spot_for(from: Vector2, target: Vector2) -> Vector2:
	var offset: Vector2 = target - from
	if offset.length() < 1.0:
		offset = Vector2.DOWN
	return from + offset.normalized() * clampf(offset.length(), min_reach, reach)


func get_duration() -> float:
	return warn_time + (interval + warn_time) * (maxi(stings, 1) - 1) + 0.4
