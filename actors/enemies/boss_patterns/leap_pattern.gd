class_name LeapPattern
extends BossPattern
## Leaps (stage 55, the Mold Slime): a ring on the floor shows where it will come down
## (where the player stands, at most max_leap away), it squashes flat, flies in an arc
## for fly_time and lands with a splash that hurts all round. A later leap marks the
## player's new spot, shown for next_warn_time.

@export var leaps: int = 1
@export var max_leap: float = 160.0
@export var fly_time: float = 0.5
@export var arc_height: float = 36.0
@export var land_radius: float = 30.0
@export var next_warn_time: float = 0.55
@export_group("Boss frames")
## Frame of the cast animation held while it squashes and flies (the rest plays as it lands).
@export var squash_frame: int = 3
@export_group("Splash look")
## Square frames played once where it lands, scaled to land_radius (ring_art_radius in the art).
@export var ring_texture: Texture2D
@export var ring_frames: int = 6
@export var ring_fps: float = 14.0
@export var ring_art_radius: float = 30.0


func cast(host: Node, origin: Vector2, target: Vector2, caster: Node, source_id: StringName,
		damage_scale: float, target_mask: int, _rng: RandomNumberGenerator) -> Array[BossHazard]:
	Sound.play_at(warn_sound, origin)
	var leap: LeapHazard = LeapHazard.new()
	leap.setup(self, scaled_damage(damage_scale), caster, source_id, target_mask)
	BossHazard.place(leap, host, origin)
	leap.aim(origin, target, 0.0, warn_time)
	return [leap] as Array[BossHazard]


func get_duration() -> float:
	return warn_time + (maxi(leaps, 1) - 1) * next_warn_time + 0.35
