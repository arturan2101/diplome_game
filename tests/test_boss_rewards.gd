extends TestCase
## Headless test for stage 55, step 3c: after a boss the player chooses a reward for the
## rest of the run: +25% spell damage, +25% weapon damage (both weapons) or +25 max HP
## (healed at once). Rewards of a kind add up; the choice is logged as boss_reward. With
## three rewards no random number is drawn; a bigger pool offers three of them. A bot
## takes one by itself; the clean series has none.

const GAME_SCENE: String = "res://main/main.tscn"
const POOL: String = "res://progression/boss_rewards.tres"
const BOW: String = "res://combat/weapons/bow.tres"
const RUN_SEED: int = 5530

var _write_was: bool = true


func run() -> void:
	_test_pool()
	await _test_rewards()
	await _test_screen()
	_test_bot()
	check(not (GameManager.load_config("clean") as ExperimentConfig).boss_rewards
			and not (GameManager.load_config("clean_soft") as ExperimentConfig).boss_rewards
			and (GameManager.load_config("full") as ExperimentConfig).boss_rewards,
			"boss rewards: on in the full game, off in the clean series and the playtest")


func _test_pool() -> void:
	var pool: BossRewardPool = load(POOL) as BossRewardPool
	var ids: Array[StringName] = []
	for reward: BossRewardData in pool.rewards:
		ids.append(reward.id)
	check(ids == ([&"spell_damage", &"weapon_damage", &"max_hp"] as Array[StringName]), "three rewards: %s" % [ids])
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 55
	var state: int = rng.state
	check(pool.offer(rng).size() == 3 and rng.state == state, "all three are offered, no random number drawn")
	var big: BossRewardPool = pool.duplicate() as BossRewardPool
	var six: Array[BossRewardData] = []
	for reward: BossRewardData in pool.rewards:
		six.append(reward)
		six.append(reward.duplicate() as BossRewardData)
	big.rewards = six
	rng.seed = 56
	var first: Array[BossRewardData] = big.offer(rng)
	rng.seed = 56
	var again: Array[BossRewardData] = big.offer(rng)
	var distinct: Dictionary = {}
	for reward: BossRewardData in first:
		distinct[reward] = true
	check(first.size() == 3 and distinct.size() == 3 and first == again, "from a bigger pool three different ones, the same for the same seed")


func _test_rewards() -> void:
	var game: Game = await _start()
	var player: Player = game.player
	player.add_weapon(load(BOW) as WeaponData)
	var pool: BossRewardPool = load(POOL) as BossRewardPool
	var power: float = player.spell_power
	game.apply_boss_reward(pool.rewards[0])
	check(is_equal_approx(player.spell_power, power * 1.25), "+25%% spell damage (power %.3f -> %.3f)" % [power, player.spell_power])
	game.apply_boss_reward(pool.rewards[0])
	check(is_equal_approx(player.spell_power, power * 1.5), "two spell rewards add up to +50%")
	var bonus: float = player.damage_bonus
	var multipliers: Array[float] = []
	for slot_weapon: Weapon in player._weapons:
		multipliers.append(slot_weapon.damage_multiplier)
	game.apply_boss_reward(pool.rewards[1])
	var both: bool = player._weapons.size() == 2
	for i in player._weapons.size():
		both = both and is_equal_approx(player._weapons[i].damage_multiplier, multipliers[i] * 1.25)
	check(is_equal_approx(player.damage_bonus, bonus * 1.25) and both, "+25% weapon damage on both weapons")
	player.health.take_damage(DamageInfo.new(30, null, &"test"))
	var hp: int = player.health.hp
	var max_hp: int = player.health.max_hp
	game.apply_boss_reward(pool.rewards[2])
	check(player.health.max_hp == max_hp + 25 and player.health.hp == hp + 25, "+25 max HP, healed at once")
	var record: Dictionary = Telemetry.end_section(false)
	check(record.get("boss_reward", null) == "max_hp", "the section's log line names the reward taken (%s)" % record.get("boss_reward", null))
	await _stop(game)


func _test_screen() -> void:
	var game: Game = await _start()
	# The three plain rewards, always in the same order (the boons: test_run_boons).
	game.boon_reward_pool = load(POOL) as BossRewardPool
	var power: float = game.player.spell_power
	game._offer_boss_rewards()
	await get_tree().process_frame
	var screen: BossRewardChoice = game.boss_reward_choice
	var buttons: Array[Button] = screen.get_buttons()
	check(screen.is_open() and get_tree().paused and buttons.size() == 3, "the reward screen opens with three choices and pauses the game")
	buttons[0].pressed.emit()
	check(not screen.is_open() and not get_tree().paused and is_equal_approx(game.player.spell_power, power * 1.25),
			"taking one closes it, the game goes on with the reward")
	await _stop(game)


func _test_bot() -> void:
	var pool: BossRewardPool = load(POOL) as BossRewardPool
	var bot: BotPlayer = BotPlayer.new()
	bot._rng = RandomNumberGenerator.new()
	bot._rng.seed = 7
	var taken: Dictionary = {}
	for i in 30:
		var reward: BossRewardData = bot.choose_boss_reward(pool.rewards)
		if reward != null:
			taken[reward.id] = true
	check(taken.size() == 3, "a bot takes rewards by itself, each kind now and then")
	bot.free()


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
	Telemetry.write_enabled = _write_was
	GameManager.config = GameManager.DEFAULT_CONFIG
	await physics_frames(3)
