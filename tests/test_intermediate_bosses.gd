extends TestCase
## Headless test for stage 55, step 7: the new bosses of the ruins, fungal and sand floors.
## The Ghost Knight (the ruins' final boss from the second round, seen through): charges
## along a shown path, a later charge aiming again; a fan of ghost blades; vanishing (out
## of reach) and appearing behind the player with a cut all round. The Mold Slime (the
## fungal floors' intermediate boss): leaps onto the player's spot, acid globs that leave
## burning puddles, slimelets torn off from the first phase on. The Sand Scorpion (the sand
## floors' intermediate boss): a mound crawling after the player, bursting up where it
## stops; a tail sting whose venom slows; a fan of flung sand cut short by walls.
## Then their data and a fight of each with a player that cannot die, in both phases.

const BOSSES: Dictionary = {
	"res://actors/enemies/ghost_knight.tres": 650,
	"res://actors/enemies/mold_slime.tres": 450,
	"res://actors/enemies/sand_scorpion.tres": 450,
}
const PATTERNS: String = "res://actors/enemies/boss_patterns/"
const PLAYER_SCENE: String = "res://actors/player/player.tscn"
const BIG_HP: int = 100000
const PLAYER_HURTBOX: int = 8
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
	await _test_charge()
	await _test_charge_again()
	await _test_blades()
	await _test_blink()
	await _test_leap()
	await _test_spit()
	await _test_ambush()
	await _test_sting()
	await _test_spray()
	_test_slimelet()
	for path: String in BOSSES:
		_test_data(load(path) as GuardianData, BOSSES[path])
		await _test_fight(path)


func _test_charge() -> void:
	var level: Level = _add_level()
	var charge: ChargePattern = load(PATTERNS + "knight_charge.tres") as ChargePattern
	var boss: Node2D = _add_boss(level, Vector2i(4, 6))
	var player: Player = _add_player(level, Vector2i(9, 6))
	player.set_physics_process(false)
	var hazard: ChargeHazard = charge.cast(level, boss.global_position, player.global_position, boss, &"test", 1.0,
			PLAYER_HURTBOX, RandomNumberGenerator.new())[0] as ChargeHazard
	var aside: Vector2 = level.cell_center(Vector2i(9, 10))
	check(BossHazard.threat_at(get_tree(), player.global_position, 6.0, 0.0, 2.0, [hazard])
			and not BossHazard.threat_at(get_tree(), aside, 6.0, 0.0, 2.0, [hazard]),
			"the charge's path is shown: in it is danger, beside it none")
	await physics_frames(roundi(charge.warn_time * 0.5 * Engine.physics_ticks_per_second))
	check(boss.global_position.distance_to(level.cell_center(Vector2i(4, 6))) < 1.0, "he waits crouched while the path shows")
	await _seconds(charge.get_duration())
	check(boss.global_position.x > player.global_position.x + 32.0 and player.health.hp < BIG_HP,
			"then he lunges through the player to the wall (at x %.0f) and hurts on the way" % boss.global_position.x)
	await _clean_up([boss, player, level])


func _test_charge_again() -> void:
	var level: Level = _add_level()
	var charge: ChargePattern = load(PATTERNS + "knight_charge_triple.tres") as ChargePattern
	var boss: Node2D = _add_boss(level, Vector2i(4, 6))
	var player: Player = _add_player(level, Vector2i(12, 2))
	player.set_physics_process(false)
	var hazard: ChargeHazard = charge.cast(level, boss.global_position, level.cell_center(Vector2i(16, 6)), boss, &"test", 1.0,
			PLAYER_HURTBOX, RandomNumberGenerator.new())[0] as ChargeHazard
	await _seconds(charge.get_duration())
	check(not is_instance_valid(hazard) or hazard.legs_done == 3, "three charges")
	check(player.health.hp < BIG_HP, "the later charges aim at where the player is (the first missed)")
	await _clean_up([boss, player, level])


func _test_blades() -> void:
	var level: Level = _add_level()
	var fan: BladePattern = load(PATTERNS + "knight_blades.tres") as BladePattern
	var origin: Vector2 = level.cell_center(Vector2i(4, 6))
	var player: Player = _add_player(level, Vector2i(10, 6))
	player.set_physics_process(false)
	var blades: Array[BossHazard] = fan.cast(level, origin, player.global_position, null, &"test", 1.0, PLAYER_HURTBOX,
			RandomNumberGenerator.new())
	var behind: Vector2 = level.cell_center(Vector2i(2, 6))
	check(blades.size() == fan.count and BossHazard.threat_at(get_tree(), player.global_position, 6.0, 0.0, 3.0, blades)
			and not BossHazard.threat_at(get_tree(), behind, 6.0, 0.0, 3.0, blades),
			"%d blades fly out in a fan at the player, nothing behind him" % blades.size())
	await _seconds(fan.get_duration() + 0.8)
	check(player.health.hp < BIG_HP, "a blade hits the player")
	var double: BladePattern = load(PATTERNS + "knight_blades_double.tres") as BladePattern
	var both: Array[BossHazard] = double.cast(level, origin, player.global_position, null, &"test", 1.0, PLAYER_HURTBOX,
			RandomNumberGenerator.new())
	check(both.size() == double.count * 2 and not is_equal_approx(both[0].rotation, both[double.count].rotation)
			and is_equal_approx(both[double.count].start_delay, double.volley_delay),
			"the second phase: a second volley later, turned between the first's blades")
	await _clean_up([player, level])


func _test_blink() -> void:
	var level: Level = _add_level()
	var blink: BlinkPattern = load(PATTERNS + "knight_blink.tres") as BlinkPattern
	var boss: Node2D = _add_boss(level, Vector2i(4, 6))
	var player: Player = _add_player(level, Vector2i(10, 6))
	player.set_physics_process(false)
	var hazard: BlinkHazard = blink.cast(level, boss.global_position, player.global_position, boss, &"test", 1.0,
			PLAYER_HURTBOX, RandomNumberGenerator.new())[0] as BlinkHazard
	check(hazard.spot.x > player.global_position.x + blink.behind_distance - 2.0,
			"he will appear behind the player (x %.0f, the player at %.0f)" % [hazard.spot.x, player.global_position.x])
	await _seconds(blink.get_duration())
	check(boss.global_position.distance_to(hazard.spot) < 1.0 if is_instance_valid(hazard) else boss.global_position.x > player.global_position.x,
			"he forms there")
	check(player.health.hp < BIG_HP, "and cuts all round as he becomes whole")
	await _clean_up([boss, player, level])


func _test_leap() -> void:
	var level: Level = _add_level()
	var leap: LeapPattern = load(PATTERNS + "slime_leap.tres") as LeapPattern
	var boss: Node2D = _add_boss(level, Vector2i(4, 6))
	var player: Player = _add_player(level, Vector2i(10, 6))
	player.set_physics_process(false)
	var hazard: LeapHazard = leap.cast(level, boss.global_position, player.global_position, boss, &"test", 1.0,
			PLAYER_HURTBOX, RandomNumberGenerator.new())[0] as LeapHazard
	check(hazard.spot.distance_to(player.global_position) < 1.0, "the ring marks the player's spot")
	await _seconds(leap.get_duration())
	check(boss.global_position.distance_to(player.global_position) < 1.0 and player.health.hp < BIG_HP,
			"the slime comes down there and the splash hurts")
	var far: LeapHazard = leap.cast(level, boss.global_position, level.cell_center(Vector2i(19, 1)), boss, &"test", 1.0,
			PLAYER_HURTBOX, RandomNumberGenerator.new())[0] as LeapHazard
	check(far.from.distance_to(far.spot) <= leap.max_leap + 1.0, "a leap goes at most %d px" % roundi(leap.max_leap))
	await _clean_up([boss, player, level])


func _test_spit() -> void:
	var level: Level = _add_level()
	var spit: SpitPattern = load(PATTERNS + "slime_spit.tres") as SpitPattern
	var origin: Vector2 = level.cell_center(Vector2i(4, 6))
	var player: Player = _add_player(level, Vector2i(10, 6))
	player.set_physics_process(false)
	var globs: Array[BossHazard] = spit.cast(level, origin, player.global_position, null, &"test", 1.0, PLAYER_HURTBOX,
			RandomNumberGenerator.new())
	check(globs.size() == spit.count and globs[0].global_position.distance_to(player.global_position) < 1.0,
			"%d globs, the first at the player" % globs.size())
	await _seconds(spit.get_duration() + 0.1)
	var splash: int = BIG_HP - player.health.hp
	check(splash > 0 and _zones().size() >= 1, "a glob splashes on the player and leaves a puddle (%d)" % _zones().size())
	await _seconds(1.5)
	check(BIG_HP - player.health.hp > splash, "standing in the puddle burns")
	await _clean_up(_zones() + [player, level])


func _test_ambush() -> void:
	var level: Level = _add_level()
	var ambush: AmbushPattern = load(PATTERNS + "scorpion_ambush.tres") as AmbushPattern
	var boss: Node2D = _add_boss(level, Vector2i(4, 6))
	var player: Player = _add_player(level, Vector2i(8, 6))
	player.set_physics_process(false)
	var hazard: AmbushHazard = ambush.cast(level, boss.global_position, player.global_position, boss, &"test", 1.0,
			PLAYER_HURTBOX, RandomNumberGenerator.new())[0] as AmbushHazard
	await _seconds(0.3)
	check(hazard.step == AmbushHazard.Step.CRAWL and hazard.mound.x > level.cell_center(Vector2i(4, 6)).x
			and BossHazard.threat_at(get_tree(), hazard.mound, 6.0, 0.0, 1.0, [hazard]),
			"the mound crawls after the player, dangerous to be near")
	await _seconds(ambush.get_duration())
	check(boss.global_position.distance_to(player.global_position) < ambush.stop_distance + 2.0 and player.health.hp < BIG_HP,
			"it stops under the player and bursts up there")
	await _clean_up([boss, player, level])


func _test_sting() -> void:
	var level: Level = _add_level()
	var sting: StingPattern = load(PATTERNS + "scorpion_sting.tres") as StingPattern
	var origin: Vector2 = level.cell_center(Vector2i(4, 6))
	var player: Player = _add_player(level, Vector2i(6, 6))
	player.set_physics_process(false)
	var hazard: StingHazard = sting.cast(level, origin, player.global_position, null, &"test", 1.0, PLAYER_HURTBOX,
			RandomNumberGenerator.new())[0] as StingHazard
	check(hazard.spot.distance_to(player.global_position) < 1.0, "the stinger's mark is on the player within reach")
	var far: Vector2 = sting.spot_for(origin, level.cell_center(Vector2i(18, 6)))
	check(origin.distance_to(far) <= sting.reach + 0.5, "a far player: the mark at the tail's reach")
	await _seconds(sting.get_duration())
	check(player.health.hp < BIG_HP and player.is_slowed(), "the sting hurts and its venom slows")
	await _clean_up([player, level])


func _test_spray() -> void:
	var level: Level = _add_level()
	var spray: SprayPattern = load(PATTERNS + "scorpion_spray.tres") as SprayPattern
	var origin: Vector2 = level.cell_center(Vector2i(4, 6))
	var player: Player = _add_player(level, Vector2i(8, 6))
	player.set_physics_process(false)
	var fan: SprayHazard = spray.cast(level, origin, player.global_position, null, &"test", 1.0, PLAYER_HURTBOX,
			RandomNumberGenerator.new())[0] as SprayHazard
	check(fan.covers(player.global_position, 0.0) and not fan.covers(level.cell_center(Vector2i(4, 10)), 0.0)
			and not fan.covers(level.cell_center(Vector2i(2, 6)), 0.0), "the fan opens towards the player, not aside or behind")
	var wall_cut: bool = true
	for corner: Vector2 in fan.fan:
		wall_cut = wall_cut and level.cell_type_at(fan.to_global(corner) - Vector2.from_angle(fan.rotation) * 2.0) != LevelGrid.Cell.WALL
	check(wall_cut, "walls cut it short")
	await _seconds(spray.get_duration())
	check(player.health.hp < BIG_HP, "the flung sand hits")
	await _clean_up([player, level])


func _test_slimelet() -> void:
	var slimelet: EnemyData = load("res://actors/enemies/mold_slimelet.tres") as EnemyData
	var missing: Array[String] = []
	for pose: String in ["idle", "walk", "leap", "hurt"]:
		for dir: String in DIRECTIONS:
			if not slimelet.sprite_frames.has_animation(StringName(pose + "_" + dir)):
				missing.append(pose + "_" + dir)
	check(missing.is_empty() and slimelet.sprite_frames.has_animation(&"death") and slimelet.attack_animation == "leap",
			"the slimelet leaps to bite; its animations are there (missing %s)" % [missing])
	var director: Director = GameManager.make_director()
	check(slimelet.summon_only and not director._can_buy(slimelet, 2), "only the Mold Slime calls slimelets, never the budget")


func _test_data(stats: GuardianData, hp: int) -> void:
	var name: String = String(stats.id)
	check(stats.is_boss and stats.max_hp == hp, "%s: a boss with %d HP" % [name, stats.max_hp])
	var poses: Array[String] = ["idle", "walk", "hurt", "roar", stats.summon_animation, stats.slam_animation, stats.wave_animation]
	for pattern: BossPattern in stats.patterns_phase_one + stats.patterns_phase_two:
		poses.append(pattern.cast_animation)
		if pattern is BlinkPattern:
			poses.append(String((pattern as BlinkPattern).appear_animation))
		if pattern is AmbushPattern:
			poses.append(String((pattern as AmbushPattern).emerge_animation))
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
	var director: Director = GameManager.make_director()
	check(director.catalog.get_by_id(stats.id) != null and director.catalog.get_by_id(stats.summon_id) != null,
			"%s: it and its servants are in the enemy catalog" % name)


func _test_fight(path: String) -> void:
	var stats: GuardianData = load(path) as GuardianData
	var name: String = String(stats.id)
	var level: Level = _add_level()
	var player: Player = _add_player(level, Vector2i(4, 6))
	var boss: Guardian = stats.scene.instantiate() as Guardian
	boss.data = stats
	add_child(boss)
	boss.global_position = level.cell_center(Vector2i(12, 6))
	if stats.body_opacity < 1.0:
		check(is_equal_approx(boss.modulate.a, stats.body_opacity), "%s: drawn see-through (%.1f)" % [name, boss.modulate.a])
	var summons: Array[int] = [0]
	boss.summon_requested.connect(func(_guardian: Guardian, count: int) -> void: summons[0] += count)
	var seen: Dictionary = {}
	await _watch(boss, seen)
	var hurt_first: bool = player.health.hp < BIG_HP
	check(seen.has("pattern_1") and hurt_first and seen.has("held_pose"),
			"%s, first phase: casts its patterns holding its wind-up pose and hurts the player (%d damage; %s)"
			% [name, BIG_HP - player.health.hp, seen.keys()])
	if stats.summon_in_phase_one:
		check(summons[0] > 0, "%s: tears off servants in the first phase already (%d)" % [name, summons[0]])
	boss.health.take_damage(DamageInfo.new(int(boss.health.hp * 0.6), player, &"test"))
	if boss.is_buried():
		# Out of reach: the blow goes into the sand; hit it once it is up.
		await _until(func() -> bool: return not is_instance_valid(boss) or not boss.is_buried(), 8.0)
		boss.health.take_damage(DamageInfo.new(int(boss.health.hp * 0.6), player, &"test"))
	await _watch(boss, seen)
	check(boss.phase == 2 and seen.has("pattern_2") and summons[0] > 0,
			"%s, second phase: roars, casts its second patterns and calls servants (%d)" % [name, summons[0]])
	if name != "mold_slime":
		check(seen.has("buried_hit_absorbed"), "%s: while gone (vanished or under the sand) nothing can hurt it" % name)
	await _clean_up([boss, player, level])


## Plays FIGHT_SECONDS, keeping the player near the boss, and notes what the boss does.
func _watch(boss: Guardian, seen: Dictionary) -> void:
	for frame in roundi(FIGHT_SECONDS * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		if not is_instance_valid(boss):
			return
		if boss.get_pattern() != null:
			seen["pattern_%d" % boss.phase] = true
		if boss.get_pose_frame() >= 0:
			seen["held_pose"] = true
		if boss.is_buried() and not seen.has("buried_hit_absorbed"):
			var hp: int = boss.health.hp
			if not boss.health.take_damage(DamageInfo.new(5, null, &"test")) and boss.health.hp == hp:
				seen["buried_hit_absorbed"] = true


func _until(condition: Callable, seconds: float) -> void:
	for frame in roundi(seconds * Engine.physics_ticks_per_second):
		if condition.call():
			return
		await get_tree().physics_frame


func _seconds(seconds: float) -> void:
	await physics_frames(roundi(seconds * Engine.physics_ticks_per_second))


func _zones() -> Array:
	var found: Array = []
	for node: Node in get_tree().root.find_children("*", "", true, false):
		if node is SpellZone and not node.is_queued_for_deletion():
			found.append(node)
	return found


func _add_level() -> Level:
	var level: Level = Level.new()
	add_child(level)
	level.build(LevelGrid.from_text(ROOM_MAP))
	return level


func _add_boss(level: Level, cell: Vector2i) -> Node2D:
	var boss: Node2D = Node2D.new()
	add_child(boss)
	boss.global_position = level.cell_center(cell)
	return boss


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
