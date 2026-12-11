class_name ChargePattern
extends BossPattern
## Charges (stage 55, the Ghost Knight): the boss shows a straight path at the player,
## crouched, then lunges along it at charge_speed until a wall stops him; his body hurts
## on the way and a trail of mist is left behind. A later charge aims again at where the
## player went, shown for next_warn_time.

@export var charges: int = 1
@export var charge_speed: float = 260.0
@export var max_charge: float = 220.0
@export var body_radius: float = 14.0
@export var next_warn_time: float = 0.45
@export_group("Boss frames")
## Frames of the cast animation: crouched (held while the path shows), lunging (held on
## the way) and back (held after the last charge).
@export var coiled_frame: int = 3
@export var lunge_frame: int = 5
@export var back_frame: int = 7
@export_group("Trail")
## A strip of frames left behind the charge every trail_step pixels, turned along it.
@export var trail_texture: Texture2D
@export var trail_frames: int = 4
@export var trail_fps: float = 12.0
@export var trail_step: float = 20.0


func cast(host: Node, origin: Vector2, target: Vector2, caster: Node, source_id: StringName,
		damage_scale: float, target_mask: int, _rng: RandomNumberGenerator) -> Array[BossHazard]:
	Sound.play_at(warn_sound, origin)
	var charge: ChargeHazard = ChargeHazard.new()
	charge.setup(self, scaled_damage(damage_scale), caster, source_id, target_mask)
	BossHazard.place(charge, host, origin)
	charge.aim(origin, target, 0.0, warn_time)
	return [charge] as Array[BossHazard]


func get_duration() -> float:
	var count: int = maxi(charges, 1)
	return warn_time + (count - 1) * next_warn_time + count * max_charge / maxf(charge_speed, 1.0) + 0.2
