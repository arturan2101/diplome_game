class_name EliteTrait
extends Node2D
## A trait at work on one elite enemy (stage 66): a child of the enemy that changes its
## numbers, reacts to its hits and its death, and shows the trait's sign over its head and
## its ring on the floor.

## Height of the sign above the centre of a body of radius 6 (bigger bodies: higher).
const SIGN_HEIGHT: float = 24.0
const BODY: float = 6.0

var data: EliteTraitData = null
var _enemy: Enemy = null


## Gives the enemy the trait. Before it enters the tree: the enemy then starts with its
## own copy of the data.
static func give(enemy: Enemy, trait_data: EliteTraitData) -> EliteTrait:
	var carried: EliteTrait = EliteTrait.new()
	carried.name = "EliteTrait"
	carried.data = trait_data
	carried._enemy = enemy
	var own: EnemyData = enemy.data.duplicate() as EnemyData
	own.move_speed *= trait_data.speed_multiplier
	own.recovery *= trait_data.recovery_multiplier
	enemy.data = own
	enemy.add_child(carried)
	if trait_data.ring != null:
		var ring: StripSprite = StripSprite.new()
		ring.name = "EliteRing"
		ring.texture = trait_data.ring
		ring.hframes = maxi(trait_data.ring_frames, 1)
		ring.fps = trait_data.ring_fps
		ring.position = Vector2(0.0, enemy.feet_below_centre * own.body_radius / BODY)
		ring.scale = Vector2.ONE * maxf(1.0, roundf(own.body_radius / BODY))
		# Under its body, over the floor (a negative z_index would hide it under the tiles).
		ring.show_behind_parent = true
		enemy.add_child(ring)
	return carried


func _ready() -> void:
	_enemy.health.damage_taken_multiplier *= data.damage_taken
	if data.blast_radius > 0.0:
		_enemy.health.died.connect(_on_died)
	if data.heal_share > 0.0:
		var player: Player = get_tree().get_first_node_in_group(Player.GROUP) as Player
		if player != null and player.health != null:
			player.health.damaged.connect(_on_player_damaged)
	var sign_sprite: Sprite2D = Sprite2D.new()
	sign_sprite.texture = data.icon
	sign_sprite.position = Vector2(0.0, -SIGN_HEIGHT * _enemy.data.body_radius / BODY)
	add_child(sign_sprite)


func _on_player_damaged(info: DamageInfo) -> void:
	if is_instance_valid(info.source) and info.source == _enemy:
		_enemy.health.heal(ceili(_enemy.health.max_hp * data.heal_share))


func _on_died(_info: DamageInfo) -> void:
	# Deferred: it may fall in the middle of a physics callback.
	EliteBlast.leave.call_deferred(_enemy.get_parent(), _enemy.global_position, data, _enemy.damage_multiplier)
