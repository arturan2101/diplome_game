extends TestCase
## Headless test for stage 55, step 6: the new final bosses of the flooded and fire floors
## (Abyss Siren, ...). Their data: 650 HP, their floor, every animation their attacks
## play in four directions plus death. Then each fights a player that cannot die in a
## small room: in the first phase it casts its patterns and its special attack and hurts
## the player; below half HP it roars into the second phase, casts the second phase's
## patterns and calls its servants.
## Each has attacks of its own: the Siren's tide (a wall rolling across the room with
## gaps), her song (dragging the player to her, then a burst) and whirlpools that drag;
## the Drowned King's anchor (thrown, then he hauls himself along the chain), its swing
## round him in a widening circle and the flood of one half of the room, then the other;
## the Flame Smith's lava crack running at the player, red-hot ingots that blow up, the
## anvil at his home that glows in the second phase and flings rings of sparks; the
## Ifrit's pillar of fire hunting the player, his dashes leaving fire behind and the ring
## of fire closing in on the middle.

const BOSSES: Dictionary = {
	"res://actors/enemies/abyss_siren.tres": &"flooded",
	"res://actors/enemies/drowned_king.tres": &"flooded",
	"res://actors/enemies/flame_smith.tres": &"fire",
	"res://actors/enemies/ifrit.tres": &"fire",
}
const PLAYER_SCENE: String = "res://actors/player/player.tscn"
const BIG_HP: int = 100000
const PLAYER_HURTBOX: int = 8
const FINAL_HP: int = 650
const FIGHT_SECONDS: float = 24.0
const ROOM_MAP: String = """#####################
#...................#
#...................#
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
const DIRECTIONS: Array[String] = ["down", "left", "right", "up"]


func run() -> void:
	await _test_tide()
	await _test_song()
	await _test_whirlpool()
	await _test_anchor()
	await _test_swing()
	await _test_flood()
	await _test_crack()
	await _test_mines()
	await _test_anvil_and_sparks()
	await _test_pillar()
	await _test_trail()
	await _test_inferno()
	for path: String in BOSSES:
		_test_data(load(path) as GuardianData, BOSSES[path])
		await _test_fight(path)


func _test_tide() -> void:
	var level: Level = _add_level()
	var tide: WallPattern = load("res://actors/enemies/boss_patterns/siren_tide.tres") as WallPattern
	var origin: Vector2 = level.cell_center(Vector2i(10, 6))
	var target: Vector2 = level.cell_center(Vector2i(16, 6))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 55
	var wall: WallHazard = tide.cast(level, origin, target, null, &"test", 1.0, PLAYER_HURTBOX, rng)[0] as WallHazard
	await physics_frames(1)
	var gap: Vector2 = wall.gap_spans[0]
	var solid: float = wall.low + 4.0 if wall.gap_spans[0].x - wall.low > 12.0 else wall.high - 4.0
	var in_gap: Vector2 = wall.to_global(Vector2(160.0, (gap.x + gap.y) * 0.5))
	var on_wall: Vector2 = wall.to_global(Vector2(160.0, solid))
	check(is_equal_approx(wall.rotation, 0.0) and wall.gap_spans.size() == tide.gaps,
			"the tide rolls towards the player (right), with %d gaps" % tide.gaps)
	var long: float = tide.get_duration() + 1.0
	check(BossHazard.threat_at(get_tree(), on_wall, 6.0, 0.0, long, [wall])
			and not BossHazard.threat_at(get_tree(), in_gap, 6.0, 0.0, long, [wall]),
			"it hurts on its way, the gap is safe")
	var hit: Player = _add_player(level, Vector2i.ZERO)
	hit.global_position = on_wall
	var safe: Player = _add_player(level, Vector2i.ZERO)
	safe.global_position = in_gap
	for player: Player in [hit, safe]:
		player.set_physics_process(false)
	await physics_frames(roundi(long * Engine.physics_ticks_per_second))
	check(hit.health.hp < BIG_HP and safe.health.hp == BIG_HP, "a player on its way is hit, one in the gap is not")
	await _clean_up([hit, safe, level])


func _test_song() -> void:
	var level: Level = _add_level()
	var song: PullPattern = load("res://actors/enemies/boss_patterns/siren_song.tres") as PullPattern
	var origin: Vector2 = level.cell_center(Vector2i(10, 6))
	var player: Player = _add_player(level, Vector2i(16, 6))
	var start: float = player.global_position.distance_to(origin)
	song.cast(level, origin, player.global_position, null, &"test", 1.0, PLAYER_HURTBOX, RandomNumberGenerator.new())
	await physics_frames(roundi((song.warn_time + 1.0) * Engine.physics_ticks_per_second))
	var pulled: float = start - player.global_position.distance_to(origin)
	check(pulled > song.pull_speed * 0.6, "her song drags a standing player towards her (%.0f px in a second)" % pulled)
	player.global_position = origin + Vector2(20.0, 0.0)
	await physics_frames(roundi((song.pull_time) * Engine.physics_ticks_per_second))
	check(player.health.hp < BIG_HP, "and bursts round her at the end")
	await _clean_up([player, level])


func _test_whirlpool() -> void:
	var level: Level = _add_level()
	var zone_data: ZoneData = load("res://actors/enemies/boss_effects/whirlpool.tres") as ZoneData
	var player: Player = _add_player(level, Vector2i(10, 6))
	var center: Vector2 = player.global_position + Vector2(zone_data.pull_radius - 8.0, 0.0)
	var zone: SpellZone = SpellZone.spawn(level, center, zone_data, 1, null, &"test", PLAYER_HURTBOX, 1)
	await physics_frames(roundi((zone_data.impact_delay + 0.6) * Engine.physics_ticks_per_second))
	check(player.global_position.distance_to(center) < zone_data.pull_radius - 14.0, "a whirlpool drags the player in")
	await _clean_up([zone, player, level])


func _test_anchor() -> void:
	var level: Level = _add_level()
	var anchor: AnchorPattern = load("res://actors/enemies/boss_patterns/king_anchor.tres") as AnchorPattern
	var boss: Node2D = Node2D.new()
	add_child(boss)
	boss.global_position = level.cell_center(Vector2i(4, 6))
	var target: Vector2 = level.cell_center(Vector2i(12, 6))
	var across: Player = _add_player(level, Vector2i(8, 6))
	across.set_physics_process(false)
	var throw: AnchorHazard = anchor.cast(level, boss.global_position, target, boss, &"test", 1.0, PLAYER_HURTBOX,
			RandomNumberGenerator.new())[0] as AnchorHazard
	var landing: Vector2 = throw.to_global(Vector2(throw.length, 0.0))
	check(landing.distance_to(target) <= 25.0, "the anchor flies a little past the player (%.0f px)" % throw.length)
	await physics_frames(roundi((anchor.get_duration() + 0.2) * Engine.physics_ticks_per_second))
	check(boss.global_position.distance_to(landing) < 2.0, "the King hauls himself along the chain to it")
	check(across.health.hp < BIG_HP, "the anchor or its chain hurts a player in the way")
	await _clean_up([boss, across, level])


func _test_swing() -> void:
	var level: Level = _add_level()
	var swing: OrbitPattern = load("res://actors/enemies/boss_patterns/king_swing.tres") as OrbitPattern
	var origin: Vector2 = level.cell_center(Vector2i(10, 6))
	var orbit: OrbitHazard = swing.cast(level, origin, origin + Vector2(60.0, 0.0), null, &"test", 1.0, PLAYER_HURTBOX,
			RandomNumberGenerator.new())[0] as OrbitHazard
	check(orbit.head_at(0.0).distance_to(Vector2(-swing.radius_from, 0.0)) < 1.0, "the swing starts opposite the player")
	var close: Vector2 = origin + Vector2(swing.radius_from - swing.head_radius - 14.0, 0.0)
	var halfway: Vector2 = origin + Vector2((swing.radius_from + swing.radius_to) * 0.5, 0.0)
	var long: float = swing.get_duration() + 0.5
	check(BossHazard.threat_at(get_tree(), halfway, 6.0, 0.0, long, [orbit])
			and not BossHazard.threat_at(get_tree(), close, 6.0, 0.0, long, [orbit]),
			"the widening circle sweeps the floor between, never right by him")
	await _clean_up([level])


func _test_flood() -> void:
	var level: Level = _add_level()
	var flood: FieldPattern = load("res://actors/enemies/boss_patterns/king_flood.tres") as FieldPattern
	var origin: Vector2 = level.cell_center(Vector2i(10, 6))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	var field: FieldHazard = flood.cast(level, origin, origin, null, &"test", 1.0, PLAYER_HURTBOX, rng)[0] as FieldHazard
	var first: int = 0
	var second: int = 0
	for y in range(1, 12):
		for x in range(1, 20):
			first += 1 if field.is_lit(0, Vector2i(x, y)) else 0
			second += 1 if field.is_lit(1, Vector2i(x, y)) and not field.is_lit(0, Vector2i(x, y)) else 0
	check(first > 60 and second > 60, "the flood takes one half of the room, then the other (%d, %d cells)" % [first, second])
	var wet_cell: Vector2i = Vector2i.ZERO
	var dry_cell: Vector2i = Vector2i.ZERO
	for x in range(2, 19):
		if field.is_lit(0, Vector2i(x, 6)):
			wet_cell = Vector2i(x, 6)
		elif dry_cell == Vector2i.ZERO:
			dry_cell = Vector2i(x, 6)
	if wet_cell == Vector2i.ZERO:
		for y in range(2, 11):
			if field.is_lit(0, Vector2i(10, y)):
				wet_cell = Vector2i(10, y)
			elif dry_cell == Vector2i.ZERO:
				dry_cell = Vector2i(10, y)
	var wet: Player = _add_player(level, wet_cell)
	var dry: Player = _add_player(level, dry_cell)
	await physics_frames(roundi((flood.warn_time + 1.0) * Engine.physics_ticks_per_second))
	check(wet.health.hp < BIG_HP and wet.is_slowed() and dry.health.hp == BIG_HP,
			"standing in the flood hurts and slows, the dry half is safe for now")
	await _clean_up([wet, dry, level])


func _test_crack() -> void:
	var level: Level = _add_level()
	var crack: CrackPattern = load("res://actors/enemies/boss_patterns/smith_crack.tres") as CrackPattern
	var origin: Vector2 = level.cell_center(Vector2i(4, 6))
	var player: Player = _add_player(level, Vector2i(12, 6))
	player.set_physics_process(false)
	var cells: CellHazard = crack.cast(level, origin, player.global_position, null, &"test", 1.0, PLAYER_HURTBOX,
			RandomNumberGenerator.new())[0] as CellHazard
	var near: Vector2 = cells.burn_of(Vector2i(5, 6))
	var far: Vector2 = cells.burn_of(Vector2i(12, 6))
	check(near.x >= 0.0 and far.x > near.x and cells.has_cell(Vector2i(12, 6)),
			"the crack runs from the Smith to the player, cell after cell")
	var branched: bool = false
	for y in [4, 5, 7, 8]:
		for x in range(5, 19):
			branched = branched or cells.has_cell(Vector2i(x, y))
	check(branched, "and branches off to the sides")
	await physics_frames(roundi((crack.get_duration()) * Engine.physics_ticks_per_second))
	check(player.health.hp < BIG_HP, "it burns a player standing in its way")
	await _clean_up([player, level])


func _test_mines() -> void:
	var level: Level = _add_level()
	var mines: MinePattern = load("res://actors/enemies/boss_patterns/smith_mines.tres") as MinePattern
	var player: Player = _add_player(level, Vector2i(12, 6))
	player.set_physics_process(false)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 3
	var made: Array[BossHazard] = mines.cast(level, level.cell_center(Vector2i(4, 6)), player.global_position, null, &"test",
			1.0, PLAYER_HURTBOX, rng)
	var first: MineHazard = made[0] as MineHazard
	check(made.size() == mines.count and first.global_position.distance_to(player.global_position) < 1.0,
			"%d ingots, the first on the player" % made.size())
	await physics_frames(roundi((mines.warn_time + mines.fly_time + 0.3) * Engine.physics_ticks_per_second))
	var untouched: bool = player.health.hp == BIG_HP
	await physics_frames(roundi((mines.fuse_time) * Engine.physics_ticks_per_second))
	check(untouched and player.health.hp < BIG_HP, "an ingot lies glowing, then blows up")
	await _clean_up([player, level])


func _test_anvil_and_sparks() -> void:
	var level: Level = _add_level()
	var stats: GuardianData = load("res://actors/enemies/flame_smith.tres") as GuardianData
	var boss: Guardian = stats.scene.instantiate() as Guardian
	boss.data = stats
	add_child(boss)
	boss.global_position = level.cell_center(Vector2i(10, 7))
	await physics_frames(2)
	var anvil: AnimatedSprite2D = boss.get_home_prop()
	check(anvil != null and anvil.global_position.distance_to(boss.global_position + stats.home_prop_offset) < 1.0
			and anvil.animation == &"cold", "the anvil stands by the Smith where he wakes")
	boss._enter_phase_two()
	await physics_frames(1)
	check(anvil.animation == &"hot", "in the second phase it glows")
	var forge: SparkPattern = load("res://actors/enemies/boss_patterns/smith_forge.tres") as SparkPattern
	var sparks: SparkHazard = forge.cast(level, boss.global_position, level.cell_center(Vector2i(16, 7)), boss, &"test", 1.0,
			PLAYER_HURTBOX, RandomNumberGenerator.new())[0] as SparkHazard
	check(sparks.global_position.distance_to(anvil.global_position) < 1.0 and sparks._sparks.size() == forge.count * forge.waves,
			"the sparks fly from the anvil, %d rings of %d" % [forge.waves, forge.count])
	var angle: float = anvil.global_position.angle_to_point(level.cell_center(Vector2i(16, 7)))
	var aim: Vector2 = anvil.global_position + Vector2.from_angle(angle) * 80.0
	var between: Vector2 = anvil.global_position + Vector2.from_angle(angle + TAU / forge.count * 0.25) * 80.0
	var first_ring: float = forge.warn_time + 80.0 / forge.speed
	check(BossHazard.threat_at(get_tree(), aim, 3.0, first_ring - 0.1, first_ring + 0.1, [sparks])
			and not BossHazard.threat_at(get_tree(), between, 1.0, first_ring - 0.1, first_ring + 0.1, [sparks]),
			"a spark flies at the aim, the gap beside it is clear for that ring")
	await _clean_up([boss, level])


func _test_pillar() -> void:
	var level: Level = _add_level()
	var chase: ChasePattern = load("res://actors/enemies/boss_patterns/ifrit_pillar.tres") as ChasePattern
	var player: Player = _add_player(level, Vector2i(14, 6))
	player.set_physics_process(false)
	var pillar: ChaseHazard = chase.cast(level, level.cell_center(Vector2i(6, 6)), player.global_position, null, &"test", 1.0,
			PLAYER_HURTBOX, RandomNumberGenerator.new())[0] as ChaseHazard
	var start: float = pillar.global_position.distance_to(player.global_position)
	await physics_frames(roundi((chase.warn_time + 1.0) * Engine.physics_ticks_per_second))
	var closed: float = start - pillar.global_position.distance_to(player.global_position)
	check(closed > chase.speed * 0.8, "the pillar of fire crawls after the player (%.0f px in a second)" % closed)
	player.global_position = pillar.global_position
	await physics_frames(3)
	check(player.health.hp < BIG_HP, "and burns on touch")
	await _clean_up([player, level])


func _test_trail() -> void:
	var level: Level = _add_level()
	var dash: TrailPattern = load("res://actors/enemies/boss_patterns/ifrit_trail.tres") as TrailPattern
	var boss: Node2D = Node2D.new()
	add_child(boss)
	boss.global_position = level.cell_center(Vector2i(4, 6))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 11
	var trail: TrailHazard = dash.cast(level, boss.global_position, level.cell_center(Vector2i(14, 6)), boss, &"test", 1.0,
			PLAYER_HURTBOX, rng)[0] as TrailHazard
	check(trail.points.size() >= 3 and trail.has_cell(Vector2i(10, 6)), "the Ifrit's dashes: %d legs, the first through the player" % (trail.points.size() - 1))
	await physics_frames(roundi((dash.warn_time + trail.dash_end() + 0.1) * Engine.physics_ticks_per_second))
	check(boss.global_position.distance_to(trail.points[trail.points.size() - 1]) < 2.0, "he rushes along the path")
	var player: Player = _add_player(level, Vector2i(10, 6))
	player.set_physics_process(false)
	await physics_frames(3)
	check(player.health.hp < BIG_HP, "the fire he leaves behind still burns")
	await _clean_up([boss, player, level])


func _test_inferno() -> void:
	var level: Level = _add_level()
	var inferno: InfernoPattern = load("res://actors/enemies/boss_patterns/ifrit_inferno.tres") as InfernoPattern
	var origin: Vector2 = level.cell_center(Vector2i(10, 6))
	var cells: CellHazard = inferno.cast(level, origin, origin, null, &"test", 1.0, PLAYER_HURTBOX,
			RandomNumberGenerator.new())[0] as CellHazard
	var edge: Vector2 = cells.burn_of(Vector2i(2, 6))
	var inner: Vector2 = cells.burn_of(Vector2i(6, 6))
	check(edge.x >= 0.0 and inner.x > edge.x and not cells.has_cell(Vector2i(10, 6)) and is_equal_approx(edge.y, inner.y),
			"the fire closes in from the walls, the middle stays safe, it all goes out at once")
	await _clean_up([level])


func _test_data(stats: GuardianData, style: StringName) -> void:
	var name: String = String(stats.id)
	check(stats.is_boss and stats.max_hp == FINAL_HP and stats.floor_style == style,
			"%s: a boss of the %s floors with %d HP" % [name, style, stats.max_hp])
	var poses: Array[String] = ["idle", "walk", "hurt", "roar", "summon", stats.slam_animation, stats.wave_animation]
	if stats.special_zone != null:
		poses.append(stats.special_animation)
	if stats.projectile_scene != null:
		poses.append("throw")
	for pattern: BossPattern in stats.patterns_phase_one + stats.patterns_phase_two:
		poses.append(pattern.cast_animation)
	var missing: Array[String] = []
	for pose: String in poses:
		for dir: String in DIRECTIONS:
			if pose == "" or not stats.sprite_frames.has_animation(StringName(pose + "_" + dir)):
				missing.append(pose + "_" + dir)
	if not stats.sprite_frames.has_animation(&"death"):
		missing.append("death")
	check(missing.is_empty(), "%s: every animation its attacks play, four directions and death (missing %s)" % [name, missing])
	check(not stats.patterns_phase_one.is_empty() and not stats.patterns_phase_two.is_empty(), "%s: patterns in both phases" % name)
	check(FileAccess.file_exists(Sound.MUSIC_DIR + String(stats.boss_music) + ".ogg")
			and FileAccess.file_exists(Sound.SFX_DIR + String(stats.roar_sound) + ".ogg"), "%s: its music and roar exist" % name)
	var catalog: EnemyCatalog = GameManager.make_director().catalog
	check(catalog.get_by_id(stats.id) != null, "%s: in the enemy catalog" % name)


func _add_level() -> Level:
	var level: Level = Level.new()
	add_child(level)
	level.build(LevelGrid.from_text(ROOM_MAP))
	return level


func _add_player(level: Level, cell: Vector2i) -> Player:
	var player: Player = (load(PLAYER_SCENE) as PackedScene).instantiate() as Player
	add_child(player)
	player.global_position = level.cell_center(cell)
	player.health.max_hp = BIG_HP
	player.health.reset()
	return player


func _clean_up(nodes: Array) -> void:
	for node: Node in get_tree().get_nodes_in_group(Arrow.GROUP):
		node.queue_free()
	for node: Node in nodes:
		if is_instance_valid(node):
			node.queue_free()
	await physics_frames(2)


func _test_fight(path: String) -> void:
	var stats: GuardianData = load(path) as GuardianData
	var name: String = String(stats.id)
	var level: Level = Level.new()
	add_child(level)
	level.build(LevelGrid.from_text(ROOM_MAP))
	var player: Player = (load(PLAYER_SCENE) as PackedScene).instantiate() as Player
	add_child(player)
	player.global_position = level.cell_center(Vector2i(4, 6))
	player.health.max_hp = BIG_HP
	player.health.reset()
	var boss: Guardian = stats.scene.instantiate() as Guardian
	boss.data = stats
	add_child(boss)
	boss.global_position = level.cell_center(Vector2i(12, 6))
	var summons: Array[int] = [0]
	boss.summon_requested.connect(func(_guardian: Guardian, count: int) -> void: summons[0] += count)
	var seen: Dictionary = {}
	await _watch(boss, seen)
	var hurt_first: bool = player.health.hp < BIG_HP
	check(seen.has("pattern_1") and hurt_first and (stats.special_zone == null or seen.has("special")),
			"%s, first phase: casts its patterns%s and hurts the player (%d damage; %s)"
			% [name, " and its special attack" if stats.special_zone != null else "", BIG_HP - player.health.hp, seen.keys()])
	boss.health.take_damage(DamageInfo.new(int(boss.health.hp * 0.6), player, &"test"))
	await _watch(boss, seen)
	check(boss.phase == 2 and seen.has("pattern_2") and summons[0] > 0,
			"%s, second phase: roars, casts its second patterns and calls servants (%d)" % [name, summons[0]])
	for node: Node in get_tree().get_nodes_in_group(Arrow.GROUP):
		node.queue_free()
	for node: Node in [boss, player, level]:
		node.queue_free()
	await physics_frames(3)


## Plays FIGHT_SECONDS, keeping the player near the boss, and notes what the boss does.
func _watch(boss: Guardian, seen: Dictionary) -> void:
	for frame in roundi(FIGHT_SECONDS * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		if not is_instance_valid(boss):
			return
		if boss.get_pattern() != null:
			seen["pattern_%d" % boss.phase] = true
		if boss.state == Enemy.State.WINDUP:
			seen[Guardian.Attack.keys()[boss.attack].to_lower()] = true
