extends TestCase
## Headless test for stage 65: the boons among a boss's rewards. Life steal heals per
## kill, thorns hurt a close attacker (not a far one), the second wind saves once and only
## once, haste and swiftness; three of eight rewards are offered, with pictures; none of it
## in the clean series.

const GAME_SCENE: String = "res://main/main.tscn"
const POOL: String = "res://progression/boss_rewards_boons.tres"
const RUN_SEED: int = 6500

var _write_was: bool = true


func run() -> void:
	_test_pool()
	await _test_boons()
	await _test_second_wind()
	await _test_screen()


func _test_pool() -> void:
	var pool: BossRewardPool = load(POOL) as BossRewardPool
	var kinds: Dictionary = {}
	for reward: BossRewardData in pool.rewards:
		kinds[reward.kind] = true
	check(pool.rewards.size() == 8 and kinds.size() == 8, "eight different rewards")
	check(not GameManager.load_config("clean").run_boons and not GameManager.load_config("clean_soft").run_boons
			and GameManager.load_config("full").run_boons, "off in the clean series and the playtest, on in the full game")
	check(GameManager.load_config("full").to_dictionary().get("run_boons") == true
			and not GameManager.load_config("clean").to_dictionary().has("run_boons"), "the log names it only when on")


func _test_boons() -> void:
	var game: Game = await _start()
	var player: Player = game.player
	var skeleton: Enemy = _add_enemy(player.global_position + Vector2(20.0, 0.0))
	var far: Enemy = _add_enemy(player.global_position + Vector2(100.0, 0.0))
	await physics_frames(1)
	game.apply_boss_reward(_reward(&"life_steal"))
	player.health.hp = 50
	game._on_enemy_defeated(far)
	check(player.health.hp == 52, "life steal heals 2 for a kill (%d)" % player.health.hp)
	game.apply_boss_reward(_reward(&"thorns"))
	var hp: int = skeleton.health.hp
	var far_hp: int = far.health.hp
	player.health.end_invulnerability()
	player.health.take_damage(DamageInfo.new(5, skeleton, &"skeleton"))
	player.health.end_invulnerability()
	player.health.take_damage(DamageInfo.new(5, far, &"archer"))
	player.health.end_invulnerability()
	player.health.take_damage(DamageInfo.new(5, null, &"spikes_static"))
	await get_tree().process_frame
	check(skeleton.health.hp == hp - 12 and far.health.hp == far_hp, "thorns hurt the attacker beside the hero, not the archer")
	var speed: float = player.move_speed
	var recharge: float = player.skill.cooldown_multiplier
	game.apply_boss_reward(_reward(&"swiftness"))
	game.apply_boss_reward(_reward(&"haste"))
	check(is_equal_approx(player.move_speed, speed * 1.12) and is_equal_approx(player.skill.cooldown_multiplier, recharge * 0.75),
			"swiftness and haste")
	var record: Dictionary = Telemetry.end_section(false)
	check(record.get("boss_reward", null) == "haste", "the log names the boon")
	await _stop(game)


func _test_second_wind() -> void:
	var game: Game = await _start()
	var health: Health = game.player.health
	var deaths: Array[int] = [0]
	health.died.connect(func(_info: DamageInfo) -> void: deaths[0] += 1)
	game.apply_boss_reward(_reward(&"second_wind"))
	health.end_invulnerability()
	health.take_damage(DamageInfo.new(9999, null, &"test"))
	check(deaths[0] == 0 and health.hp == 1 + roundi(health.max_hp * 0.4) and health.is_invulnerable(),
			"the second wind saves from death (%d HP)" % health.hp)
	health.end_invulnerability()
	health.take_damage(DamageInfo.new(9999, null, &"test"))
	check(deaths[0] == 1 and health.is_dead(), "once")
	await _stop(game)
	game = await _start()
	var row: HBoxContainer = game.hud.find_child("BoonRow", true, false) as HBoxContainer
	game.apply_boss_reward(_reward(&"thorns"))
	game.apply_boss_reward(_reward(&"second_wind"))
	check(row.get_child_count() == 2, "the HUD shows the boons taken")
	game.player.health.end_invulnerability()
	game.player.health.take_damage(DamageInfo.new(9999, null, &"test"))
	check(row.get_child_count() == 1, "a used second wind goes out")
	await _stop(game)


func _test_screen() -> void:
	var game: Game = await _start()
	game._offer_boss_rewards()
	await get_tree().process_frame
	check(game.boss_reward_choice.is_open() and game.boss_reward_choice.get_buttons().size() == 3, "three of them are offered")
	await _stop(game)


func _reward(id: StringName) -> BossRewardData:
	for reward: BossRewardData in (load(POOL) as BossRewardPool).rewards:
		if reward.id == id:
			return reward
	return null


func _add_enemy(at: Vector2) -> Enemy:
	var enemy: Enemy = (load("res://actors/enemies/enemy.tscn") as PackedScene).instantiate() as Enemy
	enemy.data = load("res://actors/enemies/skeleton.tres") as EnemyData
	enemy.position = at
	add_child(enemy)
	return enemy


func _start() -> Game:
	_write_was = Telemetry.write_enabled
	Telemetry.write_enabled = false
	GameManager.config = GameManager.load_config("full")
	GameManager.start_run(RUN_SEED)
	var game: Game = (load(GAME_SCENE) as PackedScene).instantiate() as Game
	game.death_screen_enabled = false
	add_child(game)
	await physics_frames(2)
	return game


func _stop(game: Game) -> void:
	get_tree().paused = false
	game.queue_free()
	for child: Node in get_children():
		child.queue_free()
	Telemetry.write_enabled = _write_was
	GameManager.config = GameManager.DEFAULT_CONFIG
	await physics_frames(3)
