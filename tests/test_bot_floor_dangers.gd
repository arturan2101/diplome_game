extends TestCase
## Headless test for stage 52: the bot and the dangers on the floor (BotFloorDangers).
## Only patches aimed at the player and breathing puffballs count; each is read after the
## reaction time with the read chance, or ignored for good; the bot walks out of a read
## one, stops at its edge and plans its path round it; a walk along that path past a
## puffball and lava never touches them; in a real game a reading bot stands in lava
## far less than one that ignores it.

const MASK: int = TestFactory.PLAYER_HURTBOX_LAYER
const ENEMY_MASK: int = 16
const LAVA: String = "res://actors/enemies/magma_beetle.tres"
const TRAP: String = "res://level/traps/spore_trap.tres"
const GAME_SCENE: String = "res://main/main.tscn"
const ENEMY_SCENE: String = "res://actors/enemies/enemy.tscn"
const SKELETON: String = "res://actors/enemies/skeleton.tres"
const STEP: float = 1.0 / 60.0
const WALK_SPEED: float = 80.0
const LAVA_DROPS: int = 8
const LAVA_AHEAD: float = 28.0
const LAVA_PAUSE: float = 1.5
const ROOM: String = """#####################
#...................#
#...................#
#...................#
#...................#
#...................#
#...................#
#...................#
#...................#
#...................#
#####################"""


func run() -> void:
	await _test_what_counts()
	await _test_reading()
	await _test_out_and_round()
	await _test_walk_past()
	await _test_bot_in_game()


func _lava() -> ZoneData:
	return (load(LAVA) as EnemyData).death_zone


func _trap() -> SporeTrapData:
	return load(TRAP) as SporeTrapData


func _add_level() -> Level:
	var level: Level = Level.new()
	add_child(level)
	level.build(LevelGrid.from_text(ROOM))
	return level


func _rng() -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 52
	return rng


func _test_what_counts() -> void:
	var level: Level = _add_level()
	var hostile: SpellZone = SpellZone.spawn(level, level.cell_center(Vector2i(5, 5)), _lava(), 1, null, &"test_lava", MASK, 1)
	var friendly: SpellZone = SpellZone.spawn(level, level.cell_center(Vector2i(10, 5)), _lava(), 1, null, &"test_spell", ENEMY_MASK, 1)
	var puff: SporePuff = SporePuff.spawn(level, level.cell_center(Vector2i(15, 5)), _trap())
	await physics_frames(1)
	var found: Array[Node2D] = BotFloorDangers.all_in(get_tree(), MASK)
	check(found.has(hostile) and found.has(puff) and not found.has(friendly),
			"lava aimed at the player and a breathing puffball count, the player's own spell does not")
	check(is_equal_approx(BotFloorDangers.reach_of(puff, MASK), _trap().trigger_radius), "a puffball reaches as far as it bursts")
	puff.burst()
	check(BotFloorDangers.reach_of(puff, MASK) == 0.0, "a burst puffball is no longer one (its cloud is)")
	await _clean_up([level])


func _test_reading() -> void:
	var level: Level = _add_level()
	var at: Vector2 = level.cell_center(Vector2i(10, 5))
	SpellZone.spawn(level, at, _lava(), 1, null, &"test_lava", MASK, 1)
	await physics_frames(1)
	var reader: BotFloorDangers = BotFloorDangers.new()
	var rng: RandomNumberGenerator = _rng()
	reader.update(get_tree(), MASK, 0.1, 0.2, 1.0, rng)
	var early: bool = reader.danger_at(at, MASK) == null
	reader.update(get_tree(), MASK, 0.15, 0.2, 1.0, rng)
	check(early and reader.danger_at(at, MASK) != null, "lava is read after the reaction time, not before")
	var blind: BotFloorDangers = BotFloorDangers.new()
	blind.update(get_tree(), MASK, 0.3, 0.2, 0.0, rng)
	blind.update(get_tree(), MASK, 0.3, 0.2, 1.0, rng)
	check(blind.danger_at(at, MASK) == null, "one not read at first is ignored for good")
	var calm: RandomNumberGenerator = _rng()
	var before: int = calm.randi()
	calm = _rng()
	var none: BotFloorDangers = BotFloorDangers.new()
	await _clean_up([level])
	none.update(get_tree(), MASK, 0.5, 0.0, 1.0, calm)
	check(calm.randi() == before, "with nothing on the floor no random number is drawn (the clean series stays the same)")


func _test_out_and_round() -> void:
	var level: Level = _add_level()
	var centre: Vector2 = level.cell_center(Vector2i(10, 5))
	var lava: SpellZone = SpellZone.spawn(level, centre, _lava(), 1, null, &"test_lava", MASK, 1)
	await physics_frames(1)
	var dangers: BotFloorDangers = BotFloorDangers.new()
	dangers.update(get_tree(), MASK, 1.0, 0.0, 1.0, _rng())
	var inside: Vector2 = centre + Vector2(4.0, 2.0)
	var out: Vector2 = dangers.way_out(level, inside, MASK)
	check(out != Vector2.INF and out.dot(centre.direction_to(inside)) > 0.5, "standing in lava, it walks out away from it")
	check(dangers.way_out(level, centre + Vector2(60.0, 0.0), MASK) == Vector2.INF, "away from lava there is nothing to walk out of")
	var edge: Vector2 = centre - Vector2(lava.reach() + BotFloorDangers.MARGIN + 2.0, 0.0)
	check(dangers.hold(edge, Vector2.RIGHT, MASK).is_zero_approx() and dangers.hold(edge, Vector2.UP, MASK) == Vector2.UP,
			"at the edge it stops rather than step in, and any other way is left alone")
	var avoid: Array[Vector2i] = dangers.avoid_cells(level, MASK)
	check(avoid.has(Vector2i(10, 5)) and avoid.has(Vector2i(11, 5)) and not avoid.has(Vector2i(12, 5)) and avoid.size() <= 9,
			"the path keeps off the cells round it (%d cells)" % avoid.size())
	await _clean_up([level])


## A walker that follows the bot's path from the left wall to the right one, past a
## puffball and a patch of lava lying right on the straight line.
func _test_walk_past() -> void:
	var level: Level = _add_level()
	var puff: SporePuff = SporePuff.spawn(level, level.cell_center(Vector2i(7, 5)), _trap())
	var lava: SpellZone = SpellZone.spawn(level, level.cell_center(Vector2i(13, 5)), _lava(), 1, null, &"test_lava", MASK, 1)
	await physics_frames(1)
	var dangers: BotFloorDangers = BotFloorDangers.new()
	dangers.update(get_tree(), MASK, 1.0, 0.0, 1.0, _rng())
	var at: Vector2 = level.cell_center(Vector2i(2, 5))
	var goal: Vector2 = level.cell_center(Vector2i(18, 5))
	var path: PackedVector2Array = level.find_path(at, goal, dangers.avoid_cells(level, MASK))
	var closest_puff: float = INF
	var closest_lava: float = INF
	var stops: int = 0
	var index: int = 1
	var steps: int = 0
	while index < path.size() and steps < 900:
		var direction: Vector2 = dangers.hold(at, at.direction_to(path[index]), MASK)
		if direction.is_zero_approx():
			stops += 1
		at = at.move_toward(at + direction, WALK_SPEED * STEP)
		if at.distance_to(path[index]) <= 2.0:
			index += 1
		closest_puff = minf(closest_puff, at.distance_to(puff.global_position))
		closest_lava = minf(closest_lava, at.distance_to(lava.global_position))
		steps += 1
	check(not path.is_empty() and at.distance_to(goal) <= 2.0 and stops == 0, "its path leads past both without stopping (%d steps)" % steps)
	# A puffball across the whole way (no way round): it is neither waited for nor walked away from.
	var near_puff: Vector2 = puff.global_position - Vector2(_trap().trigger_radius + 2.0, 0.0)
	check(dangers.hold(near_puff, Vector2.RIGHT, MASK) == Vector2.RIGHT and dangers.way_out(level, near_puff, MASK) == Vector2.INF,
			"a puffball it cannot get round does not stop it (it stays, unlike lava)")
	check(closest_puff > _trap().trigger_radius + BotFloorDangers.MARGIN and closest_lava > lava.reach() + BotFloorDangers.MARGIN,
			"without bursting the puffball (closest %.0f px) or touching the lava (%.0f px)" % [closest_puff, closest_lava])
	check(level.find_path(at, goal).size() > 0 and level.find_path(goal, at, [] as Array[Vector2i]) == level.find_path(goal, at),
			"the level's own path is unchanged afterwards")
	await _clean_up([level])


## A real game: lava is dropped on the player again and again; a bot that reads it
## stands in it far less than one that ignores it.
func _test_bot_in_game() -> void:
	var reading: int = await _lava_ticks(1.0)
	var blind: int = await _lava_ticks(0.0)
	check(blind > 0 and reading * 3 <= blind, "a reading bot is burnt far less (%d ticks) than one that ignores lava (%d)"
			% [reading, blind])


func _lava_ticks(read_chance: float) -> int:
	GameManager.start_run(5200)
	var game: Game = (load(GAME_SCENE) as PackedScene).instantiate() as Game
	game.death_screen_enabled = false
	add_child(game)
	await physics_frames(2)
	game.player.health.max_hp = 100000
	game.player.health.reset()
	var enemies: Array[Enemy] = game.get_enemies()
	var contents: Node = enemies[0].get_parent()
	for enemy: Enemy in enemies:
		enemy.queue_free()
	# One harmless enemy keeps the bot in the section (and walking).
	var keep: Enemy = (load(ENEMY_SCENE) as PackedScene).instantiate() as Enemy
	keep.data = load(SKELETON) as EnemyData
	contents.add_child(keep)
	await physics_frames(2)
	keep.set_physics_process(false)
	keep.health.max_hp = 100000
	keep.health.reset()
	var profile: BotProfile = (BotPlayer.load_profile("strong")).duplicate() as BotProfile
	profile.pattern_read_chance = read_chance
	profile.dodge_chance = 0.0
	game.add_bot(profile)
	var ticks: Array[int] = [0]
	game.player.health.damaged.connect(func(info: DamageInfo) -> void:
		if info.source_id == &"test_lava":
			ticks[0] += 1)
	var drops: Array[int] = [0]
	for i in LAVA_DROPS:
		# Just ahead of the bot on its way to the skeleton: walked into if not read.
		var at: Vector2 = game.player.global_position
		var spot: Vector2 = at + game.player.velocity.normalized() * LAVA_AHEAD
		if not game.player.velocity.is_zero_approx() and game.level.cell_type_at(spot) == LevelGrid.Cell.FLOOR:
			SpellZone.spawn(contents, spot, _lava(), 1, null, &"test_lava", MASK, 1)
			drops[0] += 1
		await physics_frames(roundi(LAVA_PAUSE * 60.0))
	print("lava drops %d, ticks %d (read chance %.0f)" % [drops[0], ticks[0], read_chance])
	game.queue_free()
	await physics_frames(3)
	return ticks[0]


func _clean_up(nodes: Array) -> void:
	for node: Node in nodes:
		node.queue_free()
	await physics_frames(2)
