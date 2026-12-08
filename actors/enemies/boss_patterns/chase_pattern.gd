class_name ChasePattern
extends BossPattern
## A pillar of fire that hunts the player (stage 55, the Ifrit): it rises beside the boss
## and for chase_time crawls towards wherever the player is at speed (slower than a walk,
## so moving keeps clear of it; standing still does not). With count above 1, several
## rise round him.

@export var count: int = 1
@export var speed: float = 62.0
@export var chase_time: float = 5.0
@export var radius: float = 12.0
@export_group("Pillar look")
## The pillar (frames side by side, its foot at foot_row of each frame).
@export var pillar_texture: Texture2D
@export var pillar_frames: int = 6
@export var foot_row: float = 30.0


func cast(host: Node, origin: Vector2, target: Vector2, caster: Node, source_id: StringName,
		damage_scale: float, target_mask: int, _rng: RandomNumberGenerator) -> Array[BossHazard]:
	Sound.play_at(warn_sound, origin)
	var made: Array[BossHazard] = []
	var aim: float = origin.angle_to_point(target)
	for i in maxi(count, 1):
		var pillar: ChaseHazard = ChaseHazard.new()
		pillar.setup(self, scaled_damage(damage_scale), caster, source_id, target_mask)
		var side: float = aim + TAU * i / maxi(count, 1)
		BossHazard.place(pillar, host, origin + Vector2.from_angle(side) * 28.0)
		made.append(pillar)
	return made


func get_duration() -> float:
	return warn_time + 0.5
