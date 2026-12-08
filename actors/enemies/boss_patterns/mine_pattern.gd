class_name MinePattern
extends BossPattern
## Red-hot ingots tossed onto the floor (stage 55, the Flame Smith): each flies in an arc
## to a floor spot round the player, lies there glowing hotter for fuse_time and blows up
## round itself. The blast's reach shows on the floor while it glows.

@export var count: int = 4
@export var spread: float = 64.0
@export var fly_time: float = 0.5
@export var fuse_time: float = 1.8
@export var blast_radius: float = 24.0
@export var arc_height: float = 28.0
@export_group("Ingot look")
## The flying ingot (square frames), the one lying on the floor (square frames, played
## over the fuse) and the blast (square frames, once).
@export var fly_texture: Texture2D
@export var fly_frames: int = 4
@export var lying_texture: Texture2D
@export var lying_frames: int = 4
@export var blast_texture: Texture2D
@export var blast_frames: int = 5


func cast(host: Node, origin: Vector2, target: Vector2, caster: Node, source_id: StringName,
		damage_scale: float, target_mask: int, rng: RandomNumberGenerator) -> Array[BossHazard]:
	var level: Level = host.get_tree().get_first_node_in_group(Level.GROUP) as Level if host.is_inside_tree() else null
	Sound.play_at(warn_sound, origin)
	var made: Array[BossHazard] = []
	for i in maxi(count, 1):
		# The first on the player, the rest round about, on the floor.
		var spot: Vector2 = target
		for _try in 8:
			if i > 0:
				spot = target + Vector2.from_angle(rng.randf() * TAU) * spread * sqrt(rng.randf())
			if level == null or level.grid.is_walkable(level.cell_at(spot)):
				break
		var mine: MineHazard = MineHazard.new()
		mine.setup(self, scaled_damage(damage_scale), caster, source_id, target_mask, 0.08 * i)
		mine.from = origin
		BossHazard.place(mine, host, spot)
		made.append(mine)
	return made


func get_duration() -> float:
	return warn_time + 0.08 * (maxi(count, 1) - 1)
