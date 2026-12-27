extends TestCase
## Headless test for the traits of elites (stage 66): each changes what it says and nothing
## of the shared data, the blast warns, hurts once and only near, the choice is the same for
## the same seed and cell, and only elites of the full game carry one.

const GAME_SCENE: String = "res://main/main.tscn"
const PLAYER_SCENE: String = "res://actors/player/player.tscn"
const POOL: String = "res://actors/enemies/elite_traits/elite_traits.tres"
const SHIELD: String = "res://actors/enemies/skeleton_shield.tres"
const SKELETON: String = "res://actors/enemies/skeleton.tres"
const ORIGIN: Vector2 = Vector2(200.0, 200.0)

var _pool: EliteTraitPool = null
var _player: Player = null


func run() -> void:
	_pool = load(POOL) as EliteTraitPool
	_player = (load(PLAYER_SCENE) as PackedScene).instantiate() as Player
	_player.position = ORIGIN
	add_child(_player)
	await physics_frames(2)
	await _test_numbers()
	await _test_blast()
	_player.queue_free()
	await physics_frames(2)
	await _test_game()


func _test_numbers() -> void:
	var plain: EnemyData = load(SKELETON) as EnemyData
	var speed: float = plain.move_speed
	var swift: Enemy = await _add(&"swift")
	check(is_equal_approx(swift.data.move_speed, speed * 1.35) and swift.data.recovery < plain.recovery
			and is_equal_approx(plain.move_speed, speed), "swift: faster, the shared data is untouched")
	var armoured: Enemy = await _add(&"armoured")
	var hp: int = armoured.health.hp
	armoured.health.take_damage(DamageInfo.new(20, _player, &"sword"))
	check(armoured.health.hp == hp - 13, "armoured: 20 damage does 13 (%d)" % (hp - armoured.health.hp))
	var vampiric: Enemy = await _add(&"vampiric")
	vampiric.health.hp = 5
	_player.health.take_damage(DamageInfo.new(3, armoured, &"skeleton"))
	check(vampiric.health.hp == 5, "vampiric: another enemy's hit heals nothing")
	_player.health.end_invulnerability()
	_player.health.take_damage(DamageInfo.new(3, vampiric, &"skeleton"))
	check(vampiric.health.hp == 5 + ceili(vampiric.health.max_hp * 0.25), "its own hit heals it")
	check(vampiric.get_node("EliteTrait").get_child_count() == 1 and vampiric.has_node("EliteRing"), "the sign over its head, the ring round its feet")
	for enemy: Enemy in [swift, armoured, vampiric]:
		enemy.queue_free()
	await physics_frames(2)


func _test_blast() -> void:
	var bomb: Enemy = await _add(&"explosive", Vector2(20.0, 0.0))
	_player.health.reset()
	bomb.health.take_damage(DamageInfo.new(9999, _player, &"sword"))
	await physics_frames(10)
	check(get_tree().get_nodes_in_group(BossHazard.GROUP).size() == 1 and _player.health.hp == _player.health.max_hp,
			"explosive: a warning first")
	check(BossHazard.threat_at(get_tree(), ORIGIN, 6.0, 0.0, 1.0) and not BossHazard.threat_at(get_tree(), ORIGIN + Vector2(-60.0, 0.0), 6.0, 0.0, 1.0),
			"bots can read it")
	await physics_frames(60)
	check(_player.health.hp == _player.health.max_hp - 14 and get_tree().get_nodes_in_group(BossHazard.GROUP).is_empty(),
			"then one blow of 14 (%d HP)" % _player.health.hp)
	_player.health.reset()
	bomb = await _add(&"explosive", Vector2(60.0, 0.0))
	bomb.health.take_damage(DamageInfo.new(9999, _player, &"sword"))
	await physics_frames(75)
	check(_player.health.hp == _player.health.max_hp, "outside the circle nothing happens")


func _test_game() -> void:
	var write_was: bool = Telemetry.write_enabled
	Telemetry.write_enabled = false
	var seen: Dictionary = {}
	GameManager.config = GameManager.load_config("full")
	GameManager.start_run(66)
	for x in 40:
		var first: EliteTraitData = _pool.pick(GameManager.make_trait_rng(3, Vector2i(x, 5)))
		seen[first.id] = true
		if first != _pool.pick(GameManager.make_trait_rng(3, Vector2i(x, 5))):
			seen[&"different"] = true
	check(seen.size() == 4, "the same seed and cell give the same trait, all four turn up %s" % [seen.keys()])
	var game: Game = (load(GAME_SCENE) as PackedScene).instantiate() as Game
	game.death_screen_enabled = false
	add_child(game)
	await physics_frames(2)
	var cell: Vector2i = game.level.cell_at(game.player.global_position)
	var elite: Enemy = game._create_enemy(load(SHIELD) as EnemyData, cell)
	var plain: Enemy = game._create_enemy(load(SKELETON) as EnemyData, cell)
	check(elite.has_node("EliteTrait") and elite.data is ShieldSkeletonData and not plain.has_node("EliteTrait"), "elites carry a trait, others do not")
	GameManager.config = GameManager.config.duplicate() as ExperimentConfig
	GameManager.config.elite_traits = false
	var without: Enemy = game._create_enemy(load(SHIELD) as EnemyData, cell)
	check(not without.has_node("EliteTrait") and not GameManager.load_config("clean").elite_traits
			and not GameManager.load_config("clean_soft").elite_traits, "without the switch none, and it is off in the clean series")
	for enemy: Enemy in [elite, plain, without]:
		enemy.free()
	game.queue_free()
	GameManager.config = GameManager.DEFAULT_CONFIG
	Telemetry.write_enabled = write_was
	await physics_frames(3)


func _add(trait_id: StringName, offset: Vector2 = Vector2(150.0, 0.0)) -> Enemy:
	var enemy: Enemy = (load("res://actors/enemies/enemy.tscn") as PackedScene).instantiate() as Enemy
	enemy.data = load(SKELETON) as EnemyData
	enemy.position = ORIGIN + offset
	for trait_data: EliteTraitData in _pool.traits:
		if trait_data.id == trait_id:
			EliteTrait.give(enemy, trait_data)
	add_child(enemy)
	await physics_frames(1)
	return enemy
