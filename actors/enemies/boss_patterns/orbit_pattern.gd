class_name OrbitPattern
extends BossPattern
## Something swung round the boss on a chain (stage 55, the Drowned King's anchor): it
## starts close to him, opposite the player, and circles while the circle widens from
## radius_from to radius_to over spin_time. Only the swung head hurts; the player
## stays clear by keeping inside the circle or far out, slipping through behind it.

@export var radius_from: float = 32.0
@export var radius_to: float = 150.0
@export var spin_time: float = 4.5
@export var turns_per_second: float = 0.5
@export var head_radius: float = 12.0
@export_group("Swung look")
## The swung thing (square frames) and the chain link tiled from the boss to it.
@export var head_texture: Texture2D
@export var head_frames: int = 4
@export var chain_texture: Texture2D
@export var chain_half_width: float = 4.0


func cast(host: Node, origin: Vector2, target: Vector2, caster: Node, source_id: StringName,
		damage_scale: float, target_mask: int, rng: RandomNumberGenerator) -> Array[BossHazard]:
	Sound.play_at(warn_sound, origin)
	var orbit: OrbitHazard = OrbitHazard.new()
	orbit.setup(self, scaled_damage(damage_scale), caster, source_id, target_mask)
	orbit.start_angle = target.angle_to_point(origin)
	orbit.turn = 1.0 if rng.randf() < 0.5 else -1.0
	BossHazard.place(orbit, host, origin)
	return [orbit] as Array[BossHazard]


func get_duration() -> float:
	return warn_time + spin_time
