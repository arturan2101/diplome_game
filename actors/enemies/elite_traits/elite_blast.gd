class_name EliteBlast
extends BossHazard
## The burst an explosive elite leaves where it fell (stage 66): a filling circle on the
## floor for the pattern's warn_time, then one blow to the player inside it, not through
## walls. A BossHazard, so bots see it and walk out like out of a boss's patterns.

const WALL_MASK: int = 1
const PLAYER_HURTBOX_MASK: int = 8
## source_id of the blast in the log.
const BLAST_ID: StringName = &"elite_blast"
## Seconds the hazard stays after the blow (its picture plays on by itself).
const LINGER: float = 0.1

var radius: float = 0.0


static func leave(host: Node, at: Vector2, trait_data: EliteTraitData, damage_scale: float) -> EliteBlast:
	if not is_instance_valid(host) or not host.is_inside_tree():
		return null
	var blast: EliteBlast = EliteBlast.new()
	blast.radius = trait_data.blast_radius
	blast.setup(trait_data.blast, trait_data.blast.scaled_damage(damage_scale), null, BLAST_ID, PLAYER_HURTBOX_MASK)
	BossHazard.place(blast, host, at)
	Sound.play_at(trait_data.blast.warn_sound, at)
	return blast


func is_finished() -> bool:
	return time_to_strike() < -LINGER


func threatens(point: Vector2, margin: float, from_time: float, to_time: float) -> bool:
	var strike: float = time_to_strike()
	return strike >= 0.0 and from_time <= strike and to_time >= strike and point.distance_to(global_position) <= radius + margin


func _update(delta: float) -> void:
	# The frame the time runs out: _strike_played is set just before.
	if time_to_strike() > 0.0 or time_to_strike() + delta <= 0.0:
		return
	for hurtbox: Hurtbox in AreaDamage.targets(get_world_2d().direct_space_state, global_position, radius, target_mask, WALL_MASK):
		_hit(hurtbox, global_position.direction_to(hurtbox.global_position))
	StripSprite.spawn(get_parent(), global_position, pattern.strike_texture, pattern.strike_frames, pattern.strike_fps)


func _draw() -> void:
	if time_to_strike() <= 0.0:
		return
	var t: float = clampf(age / maxf(pattern.warn_time, 0.001), 0.0, 1.0)
	draw_circle(Vector2.ZERO, radius * t, pattern.warn_color)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, Color(pattern.warn_color, 1.0), 1.0)
