class_name RunBoons
extends Node
## The boons a player carries for the rest of a run (stage 65, ExperimentConfig.run_boons):
## taken as a boss's reward, a child of the player. Life steal heals for every enemy
## killed, thorns hurt whoever hits the hero from close by, the second wind saves from one
## death, haste recharges the basic skill sooner, swiftness makes the hero faster. Boons of
## one kind add up (two second winds: two saves).

## source_id of the thorns' damage.
const THORNS_ID: StringName = &"thorns"

## The second wind saved the hero (the game shows a banner).
signal saved_from_death
## A boon was taken or a second wind used up (the HUD's row of icons).
signal changed

## Thorns reach attackers this close; arrows from afar are not answered.
@export var thorns_radius: float = 48.0
## Seconds without harm after the second wind.
@export var second_wind_invulnerability: float = 2.0

var player: Player = null
## The boons at work now, in the order they were taken.
var taken: Array[BossRewardData] = []
var heal_per_kill: int = 0
var thorns_damage: int = 0
## Health shares given back by the second winds still unused.
var second_winds: Array[float] = []


func setup(owner_player: Player) -> void:
	player = owner_player
	player.health.damaged.connect(_on_damaged)


## Takes a boon. False if the reward is not one (the game handles it).
func take(reward: BossRewardData) -> bool:
	match reward.kind:
		BossRewardData.Kind.LIFE_STEAL:
			heal_per_kill += roundi(reward.amount)
		BossRewardData.Kind.THORNS:
			thorns_damage += roundi(reward.amount)
		BossRewardData.Kind.SECOND_WIND:
			second_winds.append(reward.amount)
			player.health.min_hp = 1
		BossRewardData.Kind.HASTE:
			player.skill_cooldown_multiplier *= 1.0 - reward.amount
			if player.skill != null:
				player.skill.cooldown_multiplier = player.skill_cooldown_multiplier
		BossRewardData.Kind.SWIFTNESS:
			player.move_speed *= 1.0 + reward.amount
		_:
			return false
	taken.append(reward)
	changed.emit()
	return true


## The game reports every enemy killed.
func on_enemy_killed() -> void:
	if heal_per_kill > 0:
		player.health.heal(heal_per_kill)


func _on_damaged(info: DamageInfo) -> void:
	_prick(info)
	if not second_winds.is_empty() and player.health.hp <= player.health.min_hp:
		_catch_breath()


## The attacker is hurt a moment later: the hit comes in the middle of its own attack.
func _prick(info: DamageInfo) -> void:
	var attacker: Enemy = info.source as Enemy if is_instance_valid(info.source) else null
	if thorns_damage <= 0 or attacker == null or attacker.health.is_dead():
		return
	if player.global_position.distance_to(attacker.global_position) > thorns_radius:
		return
	var prick: DamageInfo = DamageInfo.new(thorns_damage, player, THORNS_ID)
	prick.direction = player.global_position.direction_to(attacker.global_position)
	_hurt.call_deferred(attacker.get_instance_id(), prick)


func _hurt(attacker_id: int, prick: DamageInfo) -> void:
	var attacker: Enemy = instance_from_id(attacker_id) as Enemy
	if attacker != null and not attacker.is_queued_for_deletion():
		attacker.health.take_damage(prick)


func _catch_breath() -> void:
	var share: float = second_winds.pop_front()
	player.health.min_hp = 1 if not second_winds.is_empty() else 0
	player.health.heal(roundi(player.health.max_hp * share))
	player.health.make_invulnerable(second_wind_invulnerability)
	for reward: BossRewardData in taken:
		if reward.kind == BossRewardData.Kind.SECOND_WIND:
			taken.erase(reward)
			break
	changed.emit()
	saved_from_death.emit()
