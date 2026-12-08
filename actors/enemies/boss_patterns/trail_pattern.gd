class_name TrailPattern
extends BossPattern
## Dashes leaving fire behind (stage 55, the Ifrit): the boss shows the path of a few
## straight dashes (the first through the player, the others turned at random), then
## rushes along it at dash_speed; every cell it passes catches fire as it goes and burns
## burn_time, cutting the room up. The dashing body hurts too.

@export var dashes: int = 3
@export var dash_speed: float = 240.0
@export var max_dash: float = 240.0
@export var burn_time: float = 3.5
@export var warn_lead: float = 0.15
@export var body_radius: float = 12.0


func cast(host: Node, origin: Vector2, target: Vector2, caster: Node, source_id: StringName,
		damage_scale: float, target_mask: int, rng: RandomNumberGenerator) -> Array[BossHazard]:
	var level: Level = host.get_tree().get_first_node_in_group(Level.GROUP) as Level if host.is_inside_tree() else null
	if level == null or level.grid == null:
		return []
	Sound.play_at(warn_sound, origin)
	var trail: TrailHazard = TrailHazard.new()
	trail.setup(self, scaled_damage(damage_scale), caster, source_id, target_mask)
	trail.warn_lead = warn_lead
	BossHazard.place(trail, host, level.global_position)
	trail.set_level(level)
	var at: Vector2 = origin
	var angle: float = origin.angle_to_point(target)
	trail.points.append(at)
	for i in maxi(dashes, 1):
		var length: float = BossHazard.reach_on(level, at, angle, max_dash) - body_radius
		if length > 24.0:
			at += Vector2.from_angle(angle) * length
			trail.points.append(at)
		# The next dash turns away from the wall it met, at random.
		angle += PI * (0.5 + rng.randf())
	trail.schedule(dash_speed, burn_time)
	return [trail] as Array[BossHazard]


func get_duration() -> float:
	return warn_time + max_dash * maxi(dashes, 1) / maxf(dash_speed, 1.0) + 0.2
