class_name DamageInfo
extends RefCounted
## One instance of damage: how much, who dealt it, where it comes from and how hard it pushes.
## Travels attacker -> Hurtbox -> Health -> signals, so telemetry can count damage
## per enemy type, weapon and hazard.

var amount: int = 0
## Node that dealt the damage (the player or an enemy), null for hazards.
## It may be freed later, so read it right away.
var source: Node = null
## Stable id of what dealt the damage: weapon id (&"sword"), enemy type (&"skeleton")
## or hazard (&"pit", &"spikes_static", &"spikes_timed").
var source_id: StringName = &""
## Velocity in pixels per second to give the target. Zero for hits without knockback.
var knockback: Vector2 = Vector2.ZERO
## Unit vector the hit travels along (from the attacker towards the target).
## Zero when unknown (hazards). The shield compares it with the look direction.
var direction: Vector2 = Vector2.ZERO
## True for damage that invulnerability does not absorb (falling into a pit).
var ignores_invulnerability: bool = false
## True for a critical hit (stage 39): its number is drawn bigger and golden.
var is_critical: bool = false
## The projectile that carries this hit (an Arrow: arrows, bolts, fireballs, boulders),
## null for melee hits and hazards. The parry turns it back (stage 44).
var projectile: Node2D = null
## True for a hit that a shield skeleton's guard does not stop although it does not push
## (a fully drawn arrow, stage 68).
var breaks_guard: bool = false


func _init(damage_amount: int = 0, damage_source: Node = null, damage_source_id: StringName = &"",
		damage_knockback: Vector2 = Vector2.ZERO) -> void:
	amount = damage_amount
	source = damage_source
	source_id = damage_source_id
	knockback = damage_knockback


## A separate copy, for one projectile that hits several targets.
func copy() -> DamageInfo:
	var info: DamageInfo = DamageInfo.new(amount, source, source_id, knockback)
	info.direction = direction
	info.ignores_invulnerability = ignores_invulnerability
	info.is_critical = is_critical
	info.projectile = projectile
	info.breaks_guard = breaks_guard
	return info
