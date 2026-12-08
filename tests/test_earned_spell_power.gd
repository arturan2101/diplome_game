extends TestCase
## Headless test for stage 55, step 3d: with ExperimentConfig.earned_spell_power the
## elements no longer grow with depth by themselves (Game.spell_depth_share = 0), so only
## the camp's skill and the boss rewards make them stronger. Without the flag (the clean
## series, the playtest) spell power follows the enemies' health growth as before.

const GAME_SCENE: String = "res://main/main.tscn"
const RUN_SEED: int = 5540
const DEEP: int = 4

var _write_was: bool = true


func run() -> void:
	var game: Game = await _start(GameManager.load_config("full") as ExperimentConfig)
	var catalog: EnemyCatalog = game._director.catalog
	var pressure: bool = game._director.settings.depth_pressure
	var growth: float = catalog.hp_multiplier(DEEP, pressure)
	var shallow: float = _power_at(game, 0)
	check(growth > 1.0 and is_equal_approx(_power_at(game, DEEP), shallow),
			"full game: spells as strong at depth %d as at the start (enemies x%.2f)" % [DEEP, growth])
	game.spell_depth_share = 0.5
	check(is_equal_approx(_power_at(game, DEEP), shallow * (1.0 + 0.5 * (growth - 1.0))),
			"a share of 0.5 keeps half the growth")
	game.spell_depth_share = 0.0
	game.apply_boss_reward((load("res://progression/boss_rewards.tres") as BossRewardPool).rewards[0])
	check(is_equal_approx(_power_at(game, DEEP), shallow * 1.25), "a boss reward still adds its 25%")
	await _stop(game)
	var config: ExperimentConfig = (GameManager.load_config("full") as ExperimentConfig).duplicate() as ExperimentConfig
	config.earned_spell_power = false
	game = await _start(config)
	shallow = _power_at(game, 0)
	check(is_equal_approx(_power_at(game, DEEP), shallow * growth), "without the flag spells grow with the enemies as before")
	await _stop(game)
	check(not (GameManager.load_config("clean") as ExperimentConfig).earned_spell_power
			and not (GameManager.load_config("clean_soft") as ExperimentConfig).earned_spell_power,
			"off in the clean series and the playtest")


func _power_at(game: Game, depth: int) -> float:
	GameManager.depth = depth
	game._update_spell_power()
	return game.player.spell_power


func _start(config: ExperimentConfig) -> Game:
	_write_was = Telemetry.write_enabled
	Telemetry.write_enabled = false
	GameManager.config = config
	GameManager.start_run(RUN_SEED)
	var game: Game = (load(GAME_SCENE) as PackedScene).instantiate() as Game
	game.death_screen_enabled = false
	add_child(game)
	await physics_frames(2)
	return game


func _stop(game: Game) -> void:
	get_tree().paused = false
	GameManager.depth = 0
	game.queue_free()
	Telemetry.write_enabled = _write_was
	GameManager.config = GameManager.DEFAULT_CONFIG
	await physics_frames(3)
