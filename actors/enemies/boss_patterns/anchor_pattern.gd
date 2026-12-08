class_name AnchorPattern
extends BossPattern
## A thrown anchor on a chain (stage 55, the Drowned King): it shows the line it will
## fly along (at the player, up to reach or a wall), flies out hurting what it meets,
## bites into the floor with a blow round it, and then the boss hauls himself along the
## chain to it; the chain hurts whoever stands across it while he comes.

@export var reach: float = 200.0
@export var fly_speed: float = 380.0
@export var reel_speed: float = 260.0
## Seconds the anchor lies in the floor before the boss hauls himself to it.
@export var pause: float = 0.3
@export var head_radius: float = 10.0
@export var chain_half_width: float = 5.0
@export var impact_radius: float = 22.0
@export_group("Anchor look")
## The anchor (square frames, flying right), the chain link (tiled along the chain) and
## the blow where it lands (square frames, once).
@export var anchor_texture: Texture2D
@export var anchor_frames: int = 4
@export var chain_texture: Texture2D
@export var impact_texture: Texture2D
@export var impact_frames: int = 5


func cast(host: Node, origin: Vector2, target: Vector2, caster: Node, source_id: StringName,
		damage_scale: float, target_mask: int, _rng: RandomNumberGenerator) -> Array[BossHazard]:
	Sound.play_at(warn_sound, origin)
	return [AnchorHazard.make(self, host, origin, target, scaled_damage(damage_scale), caster, source_id,
			target_mask)] as Array[BossHazard]


func get_duration() -> float:
	return warn_time + reach / maxf(fly_speed, 1.0) + pause + reach / maxf(reel_speed, 1.0)
