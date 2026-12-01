extends TestCase
## Headless test for stage 54: the falling stones of the ruins. Only the ruins theme has
## them and only the full game turns them on (off in the clean series and the
## playtest). They go on safe cells of a section (the same cells for the same seed, none
## in an arena). The player coming close sets one off: after the warning it falls on its
## own spot, hurts a player standing there (source falling_stone, no source node, so a
## shield does not stop it), misses one who walked on, leaves rubble and falls only once.

const RUINS: String = "res://level/ruins_theme.tres"
const OTHER_THEMES: Array[String] = ["res://level/fungal_theme.tres", "res://level/flooded_theme.tres",
		"res://level/sand_theme.tres", "res://level/fire_theme.tres", "res://level/glade_theme.tres",
		"res://level/camp_theme.tres", "res://level/nature_theme.tres"]
const CLEAN: String = "res://experiment/clean.tres"
const CLEAN_SOFT: String = "res://experiment/clean_soft.tres"
const FULL: String = "res://experiment/full.tres"
const SETTINGS: String = "res://director/director_settings.tres"
const PLAYER_SCENE: String = "res://actors/player/player.tscn"
const GAME_SCENE: String = "res://main/main.tscn"
const SECTIONS: int = 60
const TIMEOUT_FRAMES: int = 150
const SETTLE_FRAMES: int = 30
const OPEN_MAP: String = """################
#..............#
#..............#
#..............#
#..............#
################"""


func run() -> void:
	_test_config_and_themes()
	_test_pick_cells()
	await _test_standing_player()
	await _test_walking_player()
	await _test_game()


func _test_config_and_themes() -> void:
	check((load(FULL) as ExperimentConfig).falling_stones and not (load(CLEAN) as ExperimentConfig).falling_stones
			and not (load(CLEAN_SOFT) as ExperimentConfig).falling_stones,
			"falling stones: on in the full game, off in the clean series (and the playtest, which plays clean_soft)")
	check((load(CLEAN) as ExperimentConfig).to_dictionary().get("falling_stones", true) == false,
			"the log's config carries the switch")
	var stones: FallingStoneData = (load(RUINS) as TileTheme).falling_stones
	check(stones != null and stones.drop != null and stones.frames != null
			and stones.frames.has_animation(stones.rubble_animation)
			and stones.frames.has_animation(stones.drop.shadow_animation),
			"the ruins have falling stones with their art (warning and fall, rubble)")
	var others: Array[String] = []
	for path: String in OTHER_THEMES:
		if (load(path) as TileTheme).falling_stones != null:
			others.append(path)
	check(others.is_empty(), "no other floor style has them: %s" % [others])


func _test_pick_cells() -> void:
	var stones: FallingStoneData = (load(RUINS) as TileTheme).falling_stones
	var settings: DirectorSettings = (load(SETTINGS) as DirectorSettings).duplicate() as DirectorSettings
	var director: RuleDirector = RuleDirector.new(null, settings)
	var builder: SectionBuilder = SectionBuilder.new()
	var total: int = 0
	var sections: int = 0
	var safe: bool = true
	var same: bool = true
	var arena_empty: bool = true
	for i in SECTIONS:
		var state: PlayerState = PlayerState.new()
		state.section_index = i
		state.depth = 0
		state.rng.seed = 5400 + i
		var plan: SectionPlan = director.choose_next(state)
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = 540 + i
		var layout: SectionLayout = builder.build(plan, rng)
		var trap_rng: RandomNumberGenerator = RandomNumberGenerator.new()
		trap_rng.seed = 54 + i
		var cells: Array[Vector2i] = FallingStone.pick_cells(layout, stones, trap_rng)
		trap_rng.seed = 54 + i
		same = same and FallingStone.pick_cells(layout, stones, trap_rng) == cells
		if layout.arena_room >= 0:
			arena_empty = arena_empty and cells.is_empty()
			continue
		sections += 1
		total += cells.size()
		safe = safe and cells.size() <= stones.per_section.y and _cells_safe(layout, cells, stones)
	check(sections > 0 and total >= sections * stones.per_section.x * 3 / 4,
			"most sections get their stones (%d in %d sections)" % [total, sections])
	check(safe, "on plain floor of the rooms after the first, away from walls, doors, the portal, items, enemies and each other")
	check(same, "the same section and seed give the same cells")
	check(arena_empty, "no stones in an arena")


func _cells_safe(layout: SectionLayout, cells: Array[Vector2i], stones: FallingStoneData) -> bool:
	var keep_away: Array[Vector2i] = [layout.entrance]
	keep_away.append_array(SectionBuilder.gate_footprint(layout.exit))
	for entry: Dictionary in layout.items + layout.enemies:
		keep_away.append(entry["cell"])
	for cell: Vector2i in cells:
		if layout.room_rects[0].has_point(cell):
			return false
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				if not layout.grid.is_floor(cell + Vector2i(dx, dy)):
					return false
		for other: Vector2i in keep_away:
			if maxi(absi(other.x - cell.x), absi(other.y - cell.y)) <= stones.clearance:
				return false
		for other: Vector2i in cells:
			if other != cell and maxi(absi(other.x - cell.x), absi(other.y - cell.y)) < stones.min_spacing:
				return false
	return true


## The player comes close and stays: the stone falls on its spot and hurts them, leaves
## rubble, and does not fall again.
func _test_standing_player() -> void:
	var level: Level = _make_level()
	var stones: FallingStoneData = (load(RUINS) as TileTheme).falling_stones
	var player: Player = _make_player(level, Vector2i(13, 3))
	var hits: Array[DamageInfo] = []
	player.health.damaged.connect(func(info: DamageInfo) -> void: hits.append(info))
	var stone: FallingStone = FallingStone.spawn(level, level.cell_center(Vector2i(4, 3)), stones)
	await physics_frames(10)
	check(not stone.is_spent and level.floor_effects.get_child_count() == 0, "far from the player nothing shows")
	player.global_position = stone.global_position + Vector2(6.0, 0.0)
	await physics_frames(2)
	var zone: SpellZone = level.floor_effects.get_child(0) as SpellZone if level.floor_effects.get_child_count() > 0 else null
	check(stone.is_spent and zone != null and zone.is_falling() and zone.global_position == stone.global_position,
			"the player close by sets it off: it falls on its own spot, not on the player")
	check(zone != null and zone.aims_at(player.hurtbox.collision_layer) and zone.reach() > 0.0
			and BotFloorDangers.reach_of(zone, player.hurtbox.collision_layer) > 0.0,
			"the falling stone is a danger the bots read")
	check(hits.is_empty(), "nothing hurts during the warning")
	var frames: int = 0
	while hits.is_empty() and frames < TIMEOUT_FRAMES:
		await physics_frames(1)
		frames += 1
	var landed: float = frames / float(Engine.physics_ticks_per_second)
	check(hits.size() == 1 and hits[0].source_id == &"falling_stone" and hits[0].source == null
			and hits[0].amount == stones.drop.impact_damage[0],
			"standing under it the player is hit once for %d (source falling_stone, no source node: not blockable)"
			% stones.drop.impact_damage[0])
	check(absf(landed - stones.drop.impact_delay) < 0.1, "after the warning (%.2f s)" % landed)
	await physics_frames(2)
	check(_rubble(level) != null, "it leaves rubble")
	player.global_position = level.cell_center(Vector2i(13, 3))
	await physics_frames(5)
	player.global_position = stone.global_position
	await physics_frames(5)
	check(level.floor_effects.get_child_count() == 0, "it falls only once")
	await _clean_up([player, level])


## The player sets it off and walks on: the stone misses.
func _test_walking_player() -> void:
	var level: Level = _make_level()
	var stones: FallingStoneData = (load(RUINS) as TileTheme).falling_stones
	var player: Player = _make_player(level, Vector2i(13, 3))
	var hits: Array[DamageInfo] = []
	player.health.damaged.connect(func(info: DamageInfo) -> void: hits.append(info))
	var stone: FallingStone = FallingStone.spawn(level, level.cell_center(Vector2i(4, 3)), stones)
	player.global_position = stone.global_position + Vector2(stones.trigger_radius - 2.0, 0.0)
	await physics_frames(2)
	check(stone.is_spent, "set off at the edge of its trigger radius")
	# Walking on: a few frames later the player is past it.
	player.global_position = stone.global_position + Vector2(40.0, 0.0)
	var frames: int = 0
	while _rubble(level) == null and frames < TIMEOUT_FRAMES:
		await physics_frames(1)
		frames += 1
	check(_rubble(level) != null and hits.is_empty(), "the player who walked on is not hit")
	await _clean_up([player, level])


## In the game: the ruins of the full game get the stones from the run's hazard stream,
## the clean series none.
func _test_game() -> void:
	var saved: ExperimentConfig = GameManager.config
	var stones: FallingStoneData = (load(RUINS) as TileTheme).falling_stones
	for config: ExperimentConfig in [load(FULL) as ExperimentConfig, load(CLEAN) as ExperimentConfig]:
		GameManager.config = config
		GameManager.start_run(5410)
		var game: Game = (load(GAME_SCENE) as PackedScene).instantiate() as Game
		game.death_screen_enabled = false
		add_child(game)
		await physics_frames(2)
		GameManager.depth = 0
		GameManager.section_index = 1
		game._start_section()
		await physics_frames(2)
		var cells: Array[Vector2i] = []
		for child: Node in game._contents.get_children():
			if child is FallingStone:
				cells.append(game.level.cell_at((child as FallingStone).global_position))
		if config.falling_stones:
			var expected: Array[Vector2i] = FallingStone.pick_cells(game.layout, stones, GameManager.make_hazard_rng(1))
			check(game.level.theme == load(RUINS), "the first depth of the full game is the ruins")
			check(not cells.is_empty() and cells == expected,
					"its section has the stones picked from the run's hazard stream: %s" % [cells])
		else:
			check(cells.is_empty(), "the clean series has none")
		game.queue_free()
		await physics_frames(2)
	GameManager.config = saved
	await physics_frames(SETTLE_FRAMES)


func _make_level() -> Level:
	var level: Level = Level.new()
	add_child(level)
	level.build(LevelGrid.from_text(OPEN_MAP))
	return level


func _make_player(level: Level, cell: Vector2i) -> Player:
	var player: Player = (load(PLAYER_SCENE) as PackedScene).instantiate() as Player
	player.position = level.cell_center(cell)
	add_child(player)
	return player


func _rubble(level: Level) -> EffectSprite:
	for child: Node in level.get_children():
		if child is EffectSprite and not child.is_queued_for_deletion():
			return child as EffectSprite
	return null


func _clean_up(nodes: Array) -> void:
	for node: Node in nodes:
		if is_instance_valid(node):
			node.queue_free()
	await physics_frames(2)
