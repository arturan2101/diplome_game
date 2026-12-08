class_name SparkPattern
extends BossPattern
## Sparks flung out of a point all round (stage 55, the Flame Smith's anvil): a ring of
## count sparks flies outwards at speed until the walls; the next ring comes wave_delay
## later, turned by half a gap, so the gaps of one are the sparks of the next. From the
## boss's home prop (the anvil) when it has one, else from the boss.

@export var count: int = 12
@export var speed: float = 120.0
@export var waves: int = 3
@export var wave_delay: float = 0.55
@export var spark_radius: float = 5.0
@export var max_range: float = 300.0
@export_group("Spark look")
## The flying spark (square frames, flying right).
@export var spark_texture: Texture2D
@export var spark_frames: int = 4


func cast(host: Node, origin: Vector2, target: Vector2, caster: Node, source_id: StringName,
		damage_scale: float, target_mask: int, _rng: RandomNumberGenerator) -> Array[BossHazard]:
	var from: Vector2 = origin
	var guardian: Guardian = caster as Guardian
	if guardian != null and guardian.get_home_prop() != null:
		from = guardian.get_home_prop().global_position
	Sound.play_at(warn_sound, from)
	var sparks: SparkHazard = SparkHazard.new()
	sparks.setup(self, scaled_damage(damage_scale), caster, source_id, target_mask)
	BossHazard.place(sparks, host, from)
	sparks.aim(from.angle_to_point(target))
	return [sparks] as Array[BossHazard]


func get_duration() -> float:
	return warn_time + wave_delay * (maxi(waves, 1) - 1) + 0.3
