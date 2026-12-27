extends Node
## Global run state, registered as the autoload "GameManager".
## Owns the run seed and every random number generator, so a run can be replayed:
## the same seed and the same director decisions produce the same tunnel.
## Also keeps what belongs to the whole run: section and depth counters, coins,
## kills, and the loadout chosen before the run.

## Emitted when a new run starts (counters are already reset).
signal run_started
## Emitted when the player moves on to the next section.
signal section_changed(section_index: int, depth: int)
signal coins_changed(coins: int)
## Emitted once when the player dies; killing_blow is the last hit.
signal player_died(killing_blow: DamageInfo)

## Who plans the sections. The player never sees the mode; it is written to the log.
## EXPLORE is for bot simulations only: random bandit actions, data for training LEARNED.
enum DirectorMode { RANDOM, RULES, LEARNED, EXPLORE }

## Launch argument that picks the director mode, e.g. `--mode=rules`.
const MODE_ARG_PREFIX: String = "--mode="
## Launch argument that fixes the seed, e.g. `--seed=12345`.
const SEED_ARG_PREFIX: String = "--seed="
## Launch argument that picks the experiment series, e.g. `--config=clean`
## (a name in CONFIG_DIR or a full res:// path).
const CONFIG_ARG_PREFIX: String = "--config="
const CONFIG_DIR: String = "res://experiment"
const DEFAULT_CONFIG: ExperimentConfig = preload("res://experiment/full.tres")
## Pass this to start_run() to pick a random seed.
const RANDOM_SEED: int = -1
## Random seeds are picked below this value, so they stay short to type and log.
const MAX_RANDOM_SEED: int = 1_000_000_000
## Seconds between the player's death and the death screen.
const DEATH_SCREEN_DELAY: float = 1.0
## A depth lasts this many sections (picked per depth from the run seed).
const MIN_SECTIONS_PER_DEPTH: int = 3
const MAX_SECTIONS_PER_DEPTH: int = 4
const DEFAULT_WEAPON: WeaponData = preload("res://combat/weapons/sword.tres")
const DEFAULT_SKILL: SkillData = preload("res://combat/skills/dash.tres")
## Floor styles by depth (stage 42), shared by the game (looks) and the director (enemies).
const FLOOR_STYLES: FloorStyleTable = preload("res://level/floor_styles.tres")
## Who holds the arena of each depth (stage 55, steps 4-5; ExperimentConfig.intermediate_bosses).
const BOSS_ROSTER: BossRoster = preload("res://director/boss_roster.tres")
## The full game's tuning after the playtest (ExperimentConfig.full_game_tuning).
const FULL_GAME_FEWER_PACKS: int = 1
## Stage 44: 0.5 -> 0.575, 15% more coins than after the playtest of stage 38. After
## stage 54 (the author's playtest: an element was out of reach for several shops):
## x1.5, 0.8625, and the coins grow with depth like the merchant's prices.
const FULL_GAME_COIN_SCALE: float = 0.8625
const FULL_GAME_COIN_GROWTH: float = 0.2
## After stage 49 (ExperimentConfig.denser_sections): the budget of every section but
## an arena times this, and the rest section's share of the budget (the full game's
## one fewer health pack is given back with it).
const DENSE_SECTION_BUDGET: float = 1.6
const DENSE_REST_MULTIPLIER: float = 0.5

## FLOOR_STYLES without the stage 48 styles (made when first needed).
var _older_floor_styles: FloorStyleTable = null

## Director mode of the next runs (debug menu or --mode=).
var director_mode: DirectorMode = DirectorMode.RULES
## Which parts of the game the runs include (--config=); the whole game by default.
var config: ExperimentConfig = DEFAULT_CONFIG
## Seed for the next runs: from --seed= or the debug menu. RANDOM_SEED = a new random
## seed for every run.
var forced_seed: int = RANDOM_SEED
## Seed of the current run. Always written to the log.
var run_seed: int = 0
## Randomness during play (damage spread, drops).
## Section generation must use make_section_rng() instead.
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
## Index of the current section in the run, starting at 0.
var section_index: int = 0
## Current depth, starting at 0. Grows every 3-4 sections.
var depth: int = 0
var coins: int = 0
var kills: int = 0
## Seconds played in the current run (the game scene adds to it).
var run_time: float = 0.0
## Loadout chosen before the run (the menu sets these).
var starting_weapon: WeaponData = DEFAULT_WEAPON
var starting_skill: SkillData = DEFAULT_SKILL
## True from the player's death until the next run starts.
var is_run_over: bool = false

var _sections_into_depth: int = 0


func _ready() -> void:
	director_mode = _mode_from_command_line()
	forced_seed = _seed_from_command_line()
	config = _config_from_command_line()
	start_run()


## A new director for the current mode. The game asks for one per run.
func make_director() -> Director:
	var director: Director = null
	match director_mode:
		DirectorMode.RANDOM:
			director = RandomDirector.new()
		DirectorMode.LEARNED:
			director = LearnedDirector.new()
		DirectorMode.EXPLORE:
			director = ExploreDirector.new()
		_:
			director = RuleDirector.new()
	_apply_config(director)
	return director


## The experiment series as the director sees it: no boss arenas, shrines or spike
## traps when they are switched off, the soft tension wave when it is on. Works on a
## copy, the shared settings resource stays as is.
func _apply_config(director: Director) -> void:
	if config.boss_enabled and config.spells_enabled and config.spike_traps and config.combat_rooms \
			and config.elite_enemies and config.secret_rooms and not config.merchant_glade and not config.soft_waves \
			and not config.depth_pressure and not config.extra_enemies and not config.full_game_tuning \
			and not config.floor_styles and not config.elemental_bosses and not config.denser_sections:
		return
	director.settings = director.settings.duplicate() as DirectorSettings
	if not config.boss_enabled:
		director.settings.boss_every_depths = 0
	# With the glade's merchant, spells are bought: no shrines.
	if not config.spells_enabled or config.merchant_glade:
		director.settings.shrine_chance = 0.0
	if not config.spike_traps:
		director.settings.trap_chance = 0.0
	if not config.combat_rooms:
		director.settings.combat_room_chance_peak = 0.0
		director.settings.combat_room_chance_build = 0.0
		director.settings.combat_room_chance_random = 0.0
	if not config.elite_enemies:
		director.settings.elites_enabled = false
	if not config.secret_rooms:
		director.settings.secret_room = null
	if config.depth_pressure:
		director.settings.depth_pressure = true
	if config.extra_enemies:
		director.settings.extra_enemies = true
	if config.floor_styles:
		director.settings.floor_styles = floor_style_table()
		director.settings.style_bosses = config.elemental_bosses
		if config.elemental_bosses and config.intermediate_bosses:
			director.settings.boss_roster = BOSS_ROSTER
	if config.full_game_tuning:
		director.settings.health_packs_fewer = FULL_GAME_FEWER_PACKS
		director.settings.coin_scale = FULL_GAME_COIN_SCALE
		director.settings.coin_growth_per_depth = FULL_GAME_COIN_GROWTH
		director.settings.cover_jitter = true
	if config.denser_sections:
		director.settings.section_budget_multiplier = DENSE_SECTION_BUDGET
		director.settings.rest_multiplier = DENSE_REST_MULTIPLIER
		director.settings.enemy_in_every_room = true
		# More enemies, more to heal: the health pack the playtest tuning took is back.
		director.settings.health_packs_fewer = 0
	if config.soft_waves:
		director.settings.peak_multiplier = director.settings.soft_peak_multiplier
		director.settings.rest_multiplier = director.settings.soft_rest_multiplier


## An experiment config by name ("clean" means CONFIG_DIR/clean.tres) or by path;
## the default config if there is no such file.
func load_config(name_or_path: String) -> ExperimentConfig:
	var path: String = name_or_path
	if not path.begins_with("res://"):
		path = CONFIG_DIR.path_join(name_or_path + ".tres")
	var loaded: ExperimentConfig = load(path) as ExperimentConfig if ResourceLoader.exists(path) else null
	if loaded == null:
		push_warning("No experiment config %s, using %s" % [name_or_path, DEFAULT_CONFIG.series])
		return DEFAULT_CONFIG
	return loaded


## Takes the dragon companion along on the next runs, or leaves it (the camp's nest,
## stage 63): switches ExperimentConfig.dragon_core on a copy of the config, the shared
## resource stays as is. Only in series with the progress between runs, so the clean
## series and the playtest can never get a dragon.
func set_dragon_companion(taken: bool) -> void:
	if not config.meta_progression or config.dragon_core == taken:
		return
	config = config.duplicate() as ExperimentConfig
	config.dragon_core = taken


## Name of the director mode as written to the log: RANDOM, RULES or LEARNED.
func get_mode_name() -> String:
	return DirectorMode.keys()[director_mode]


## Starts a new run with fresh counters. Without an argument the seed is forced_seed,
## or a random one if no seed is forced.
func start_run(new_seed: int = RANDOM_SEED) -> void:
	if new_seed == RANDOM_SEED:
		new_seed = forced_seed
	if new_seed == RANDOM_SEED:
		var seeder: RandomNumberGenerator = RandomNumberGenerator.new()
		seeder.randomize()
		new_seed = seeder.randi_range(0, MAX_RANDOM_SEED - 1)
	run_seed = new_seed
	rng.seed = run_seed
	section_index = 0
	depth = 0
	coins = 0
	kills = 0
	run_time = 0.0
	is_run_over = false
	_sections_into_depth = 0
	print("Run seed: %d" % run_seed)
	run_started.emit()
	coins_changed.emit(coins)


## Starts a new run and reloads the current scene (the "play again" button).
func restart_run() -> void:
	start_run()
	get_tree().reload_current_scene()


## Results of the current run for the death screen.
func get_run_summary() -> Dictionary:
	return {
		"seed": run_seed,
		"depth": depth,
		"sections": section_index,
		"time": run_time,
		"kills": kills,
		"coins": coins,
	}


## Called by the game scene when the player goes through a gate.
func advance_section() -> void:
	section_index += 1
	_sections_into_depth += 1
	if _sections_into_depth >= sections_in_depth(depth):
		depth += 1
		_sections_into_depth = 0
	section_changed.emit(section_index, depth)


## How many sections the given depth has: 3 or 4, fixed by the run seed.
func sections_in_depth(depth_index: int) -> int:
	var spread: int = MAX_SECTIONS_PER_DEPTH - MIN_SECTIONS_PER_DEPTH + 1
	return MIN_SECTIONS_PER_DEPTH + absi(hash([run_seed, "depth", depth_index])) % spread


## True if the current section is the last of its depth (the arena).
func is_last_section_of_depth() -> bool:
	return _sections_into_depth == sections_in_depth(depth) - 1


## Returns a new generator for the bot's own choices in this run (only bots use it).
func make_bot_rng() -> RandomNumberGenerator:
	var bot_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	bot_rng.seed = hash([run_seed, "bot"])
	return bot_rng


## The floor styles of this config (stage 48): FLOOR_STYLES, without the newer styles
## (FloorStyleTable.extra_styles) when ExperimentConfig.extra_floor_styles is off.
func floor_style_table() -> FloorStyleTable:
	if config.extra_floor_styles or FLOOR_STYLES.extra_styles.is_empty():
		return FLOOR_STYLES
	if _older_floor_styles == null:
		_older_floor_styles = FLOOR_STYLES.without_styles(FLOOR_STYLES.extra_styles)
	return _older_floor_styles


## Returns a new generator for the floor traps a floor style adds after a section is
## built (stage 48: the fungal puffballs). Its own stream, so the section, the loot and
## the director draw exactly as without it.
func make_hazard_rng(index: int) -> RandomNumberGenerator:
	var hazard_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	hazard_rng.seed = hash([run_seed, "hazards", index])
	return hazard_rng


## Returns a new generator for the loot of one section (what chests hold).
## Separate from the section generator, so loot does not change the tunnels.
func make_loot_rng(index: int) -> RandomNumberGenerator:
	var loot_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	loot_rng.seed = hash([run_seed, "loot", index])
	return loot_rng


func add_coins(amount: int) -> void:
	coins += amount
	coins_changed.emit(coins)


## Takes coins if there are enough (a purchase). Returns false and takes none otherwise.
func spend_coins(amount: int) -> bool:
	if amount < 0 or amount > coins:
		return false
	coins -= amount
	coins_changed.emit(coins)
	return true


## Returns a new generator for the glade after a depth (its layout, then its stock).
func make_glade_rng(depth_index: int) -> RandomNumberGenerator:
	var glade_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	glade_rng.seed = hash([run_seed, "glade", depth_index])
	return glade_rng


## Returns a new generator for what the merchants of one section sell.
## Separate from the loot of chests, so a merchant does not change the chests.
func make_shop_rng(index: int) -> RandomNumberGenerator:
	var shop_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	shop_rng.seed = hash([run_seed, "shop", index])
	return shop_rng


## Returns a new generator for the trait of the elite of one spawn cell (stage 66): it does
## not depend on the order in which the player wakes the rooms.
func make_trait_rng(index: int, cell: Vector2i) -> RandomNumberGenerator:
	var trait_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	trait_rng.seed = hash([run_seed, "trait", index, cell])
	return trait_rng


func add_kill() -> void:
	kills += 1


## Called by the player when it dies; killing_blow is the last hit.
## The run is over; listeners (game scene, telemetry) react to player_died.
func report_player_death(killing_blow: DamageInfo) -> void:
	if is_run_over:
		return
	is_run_over = true
	player_died.emit(killing_blow)


## Returns a new generator for building one section. It depends only on the run seed
## and the section index, so randomness used in combat never changes a section.
func make_section_rng(index: int) -> RandomNumberGenerator:
	var section_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	section_rng.seed = hash([run_seed, index])
	return section_rng


## Returns a new generator for the director's choices about one section.
## Separate from the section generator, so both stay reproducible on their own.
func make_director_rng(index: int) -> RandomNumberGenerator:
	var director_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	director_rng.seed = hash([run_seed, "director", index])
	return director_rng


## Reads --config=<name or path> from the launch arguments; the default config if absent.
func _config_from_command_line() -> ExperimentConfig:
	for arg: String in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		if arg.begins_with(CONFIG_ARG_PREFIX):
			return load_config(arg.trim_prefix(CONFIG_ARG_PREFIX))
	return DEFAULT_CONFIG


## Reads --mode=random|rules|learned|explore from the launch arguments; RULES if absent.
func _mode_from_command_line() -> DirectorMode:
	for arg: String in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		if not arg.begins_with(MODE_ARG_PREFIX):
			continue
		var value: String = arg.trim_prefix(MODE_ARG_PREFIX).to_upper()
		if DirectorMode.has(value):
			return DirectorMode[value]
		push_warning("Ignoring unknown director mode: %s" % arg)
	return DirectorMode.RULES


## Reads --seed=N from the launch arguments, or returns RANDOM_SEED if it is absent.
func _seed_from_command_line() -> int:
	for arg: String in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		if not arg.begins_with(SEED_ARG_PREFIX):
			continue
		var value: String = arg.trim_prefix(SEED_ARG_PREFIX)
		if value.is_valid_int():
			return value.to_int()
		push_warning("Ignoring invalid seed argument: %s" % arg)
	return RANDOM_SEED
