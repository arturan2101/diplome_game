class_name SpitPattern
extends BossPattern
## Acid spit (stage 55, the Mold Slime): globs of acid fly in arcs (the first at the
## player, the rest round about), each spot marked on the floor while they fly; each
## splashes where it lands and leaves a puddle (a ZoneData patch) that burns whoever
## stands in it. warn_time is the flight.

@export var count: int = 3
@export var spread: float = 56.0
@export var stagger: float = 0.12
@export var arc_height: float = 30.0
@export var splash_radius: float = 14.0
## The puddle left behind (hurts the player's hurtbox); null = none.
@export var puddle: ZoneData
@export_group("Glob look")
## The flying glob (square frames, flying right).
@export var glob_texture: Texture2D
@export var glob_frames: int = 4
@export var glob_fps: float = 12.0


func cast(host: Node, origin: Vector2, target: Vector2, caster: Node, source_id: StringName,
		damage_scale: float, target_mask: int, rng: RandomNumberGenerator) -> Array[BossHazard]:
	var level: Level = host.get_tree().get_first_node_in_group(Level.GROUP) as Level if host.is_inside_tree() else null
	Sound.play_at(warn_sound, origin)
	var scaled_puddle: ZoneData = puddle
	if puddle != null and not is_equal_approx(damage_scale, 1.0):
		scaled_puddle = puddle.scaled(damage_scale)
	var made: Array[BossHazard] = []
	for i in maxi(count, 1):
		var spot: Vector2 = target
		for _try in 8:
			if i > 0:
				spot = target + Vector2.from_angle(rng.randf() * TAU) * spread * sqrt(rng.randf())
			if level == null or level.cell_type_at(spot) == LevelGrid.Cell.FLOOR:
				break
		var glob: SpitHazard = SpitHazard.new()
		glob.setup(self, scaled_damage(damage_scale), caster, source_id, target_mask, stagger * i)
		glob.from = origin
		glob.puddle = scaled_puddle
		BossHazard.place(glob, host, spot)
		made.append(glob)
	return made


func get_duration() -> float:
	return warn_time + stagger * (maxi(count, 1) - 1) + 0.2
