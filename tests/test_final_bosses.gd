extends TestCase
## Headless test for stage 55, step 6: the new final bosses of the flooded and fire floors
## (Abyss Siren, ...). Their data: 650 HP, their floor, every animation their attacks
## play in four directions plus death. Then each fights a player that cannot die in a
## small room: in the first phase it casts its patterns and its special attack and hurts
## the player; below half HP it roars into the second phase, casts the second phase's
## patterns and calls its servants.

const BOSSES: Dictionary = {
	"res://actors/enemies/abyss_siren.tres": &"flooded",
}
const PLAYER_SCENE: String = "res://actors/player/player.tscn"
const BIG_HP: int = 100000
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
	for path: String in BOSSES:
		_test_data(load(path) as GuardianData, BOSSES[path])
		await _test_fight(path)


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
