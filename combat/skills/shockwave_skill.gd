class_name ShockwaveSkill
extends Skill
## Shockwave (stage 64): at once, every enemy within the radius (not behind a wall) is
## hurt a little, pushed away and stunned, and enemy projectiles inside it are gone. The
## answer to being surrounded; it does not carry the hero anywhere.

@export_flags_2d_physics var target_mask: int = 16
@export_flags_2d_physics var wall_mask: int = 1

var _stats: ShockwaveSkillData = null


func setup(skill_data: SkillData, skill_wielder: Player) -> void:
	super(skill_data, skill_wielder)
	_stats = skill_data as ShockwaveSkillData
	if _stats == null:
		push_error("ShockwaveSkill needs ShockwaveSkillData, got %s" % skill_data)


func _activate(_direction: Vector2) -> void:
	var center: Vector2 = wielder.global_position
	AreaDamage.hit(wielder.get_world_2d().direct_space_state, center, _stats.radius, _stats.damage, wielder, data.id,
			_stats.knockback, target_mask, wall_mask, _stun)
	_stop_projectiles(center)
	wielder.health.make_invulnerable(_stats.invulnerability)
	var ring: StripSprite = StripSprite.spawn_on_floor(wielder.get_parent(), center, _stats.ring, _stats.ring_frames, _stats.ring_fps)
	if ring != null:
		ring.scale = Vector2.ONE * (_stats.radius / maxf(_stats.ring_radius, 1.0))
	_start_cooldown()


func _stun(hurtbox: Hurtbox) -> void:
	var enemy: Enemy = hurtbox.get_parent() as Enemy
	if enemy != null and not enemy.health.is_dead():
		enemy.stun(_stats.stun_time, wielder.global_position.direction_to(enemy.global_position) * _stats.knockback)


## Arrows and the like that hurt the hero, caught inside the ring.
func _stop_projectiles(center: Vector2) -> void:
	for node: Node in wielder.get_tree().get_nodes_in_group(Arrow.GROUP):
		var arrow: Arrow = node as Arrow
		if arrow != null and arrow.target_mask & wielder.hurtbox.collision_layer != 0 \
				and arrow.global_position.distance_to(center) <= _stats.radius:
			arrow.queue_free()
