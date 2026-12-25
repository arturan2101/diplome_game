extends TestCase
## Headless test of the proving ground (stage 59): the lists to choose from, a setup
## equips the player, the setup screen shows a setup and reads it back, and the ground
## itself: a wave comes into the first room, the boss sleeps in the arena, the doors
## seal when the player walks in and open when the boss falls, a new boss waits after
## the player goes back, and the immortal hero keeps 1 hit point.

const SANDBOX_SCENE: String = "res://tools/sandbox/sandbox.tscn"
const PLAYER_SCENE: String = "res://actors/player/player.tscn"
const BIG_HIT: int = 100000


func run() -> void:
	_test_lists()
	await _test_equip()
	await _test_screen()
	await _test_ground()
	await _test_dragon_ground()
	await _test_menu_button()


func _test_lists() -> void:
	var spells: Array[SpellData] = SandboxSetup.spell_choices()
	var ids: Array[StringName] = []
	for spell_data: SpellData in spells:
		ids.append(spell_data.id)
	check(spells.size() == 13 and ids.has(&"fireball") and ids.has(&"vines") and ids.has(&"meteor")
			and ids.has(&"volcanic_lightning"), "every element can be chosen: 4 of the pool, 6 pairs, 3 of the third tier (%s)" % [ids])
	var regular_ok: bool = not SandboxSetup.enemy_choices().is_empty()
	for enemy_data: EnemyData in SandboxSetup.enemy_choices():
		if enemy_data.is_boss or enemy_data.summon_only:
			regular_ok = false
	check(regular_ok, "the waves offer every enemy but the bosses and what only a boss calls")
	var bosses: Array[EnemyData] = SandboxSetup.boss_choices()
	check(bosses.size() == 12 and bosses.all(func(item: EnemyData) -> bool: return item.is_boss), "all twelve bosses can be chosen")


func _test_equip() -> void:
	var setup: SandboxSetup = SandboxSetup.new()
	setup.weapons = [SandboxSetup.WEAPONS[2], SandboxSetup.WEAPONS[4]]
	setup.rarities = PackedInt32Array([2, 1])
	setup.weapon_levels = PackedInt32Array([3, 2])
	setup.skill = SandboxSetup.SKILLS[2]
	var spells: Array[SpellData] = SandboxSetup.spell_choices()
	setup.spells = [spells[0], _spell(spells, &"vines"), _spell(spells, &"meteor")]
	setup.spell_levels = PackedInt32Array([3, 2, 1])
	setup.spell_power = 2.0
	setup.immortal = true
	var player: Player = (load(PLAYER_SCENE) as PackedScene).instantiate() as Player
	add_child(player)
	await physics_frames(1)
	setup.equip(player)
	var carried: Array[WeaponData] = player.get_weapon_slots()
	check(carried.size() == 2 and carried[0].id == &"spear" and carried[0].level == 3
			and carried[0].get_rarity() == SandboxSetup.RARITIES.rarities[2]
			and carried[1].id == &"crossbow" and carried[1].level == 2, "two weapons with their rarity and level")
	check(player.skill != null and player.skill.data == SandboxSetup.SKILLS[2], "the chosen skill")
	var book: SpellBook = player.spell_book
	check(book.slot_count == SandboxSetup.SPELL_SLOTS and book.level_of(spells[0].id) == 3
			and book.level_of(&"vines") == 2 and book.level_of(&"meteor") == 1,
			"three element slots, each element at its level")
	check(is_equal_approx(player.spell_power, 2.0) and player.critical_hits, "the elements' power, critical hits on")
	player.health.take_damage(DamageInfo.new(BIG_HIT, null, &"test", Vector2.ZERO))
	check(player.health.hp == 1 and not player.health.is_dead(), "the immortal hero keeps 1 hit point")
	player.queue_free()
	await physics_frames(1)


func _test_screen() -> void:
	var setup: SandboxSetup = SandboxSetup.new()
	var spells: Array[SpellData] = SandboxSetup.spell_choices()
	setup.weapons = [SandboxSetup.WEAPONS[1], null]
	setup.spells = [null, _spell(spells, &"lightning"), null]
	setup.spell_levels = PackedInt32Array([1, 3, 1])
	setup.boss_id = &"tide_warden"
	setup.enemy_ids = [&"beetle"]
	setup.wave_size = 12
	setup.immortal = false
	setup.dragon = true
	setup.dragon_look = 1
	var screen: SandboxSetupScreen = SandboxSetupScreen.new()
	add_child(screen)
	await physics_frames(1)
	screen.show_setup(setup)
	var read: SandboxSetup = screen.make_setup()
	check(read.weapons[0] == SandboxSetup.WEAPONS[1] and read.weapons[1] == null and read.spells[0] == null
			and read.spells[1].id == &"lightning" and read.spell_levels[1] == 3 and read.boss_id == &"tide_warden"
			and read.enemy_ids == ([&"beetle"] as Array[StringName]) and read.wave_size == 12 and not read.immortal and read.dragon and read.dragon_look == 1,
			"the setup screen shows a setup and reads the same one back")
	screen.get_spell_option(0).select(spells.find(_spell(spells, &"steam")) + 1)
	screen.get_spell_level_option(0).select(2)
	screen.get_enemy_box(&"golem").button_pressed = true
	read = screen.make_setup()
	check(read.spells[0].id == &"steam" and read.spell_levels[0] == 3 and read.enemy_ids.has(&"golem"),
			"choices made on the screen go into the setup")
	screen.queue_free()
	await physics_frames(1)


func _test_ground() -> void:
	var config_before: ExperimentConfig = GameManager.config
	var telemetry_before: bool = Telemetry.write_enabled
	var setup: SandboxSetup = SandboxSetup.new()
	setup.enemy_ids = [&"skeleton"]
	setup.wave_size = 4
	setup.boss_id = &"guardian"
	SandboxSetup.last = setup
	Sandbox.skip_setup = true
	var ground: Sandbox = (load(SANDBOX_SCENE) as PackedScene).instantiate() as Sandbox
	add_child(ground)
	await physics_frames(2)
	check(ground.player != null and ground.level.cell_at(ground.player.global_position) == Sandbox.START_CELL,
			"the ground starts with the setup at once (a restart), the player in the first room")
	var boss: Enemy = ground.get_boss()
	check(boss != null and boss.is_dormant and Sandbox.ARENA.has_point(ground.level.cell_at(boss.global_position)),
			"the boss sleeps in the arena")
	await physics_frames(roundi((0.5 + ground.warning_time + 0.3) * Engine.physics_ticks_per_second))
	var wave: Array[Enemy] = ground.wave_enemies()
	var in_room: bool = wave.all(func(enemy: Enemy) -> bool:
		return Sandbox.WAVE_ROOM.has_point(ground.level.cell_at(enemy.global_position)))
	check(wave.size() == 4 and in_room and wave.all(func(enemy: Enemy) -> bool: return enemy.data.id == &"skeleton"),
			"a wave of the chosen size and enemies comes into the first room (%d)" % wave.size())
	for enemy: Enemy in wave:
		enemy.queue_free()
	ground.player.teleport(ground.level.cell_center(Sandbox.ARENA.position + Vector2i(4, 8)))
	await physics_frames(2)
	var doors: Array[Vector2i] = Sandbox.arena_doors()
	check(ground.is_sealed() and not boss.is_dormant and not ground.level.grid.is_floor(doors[0]),
			"walking into the arena seals the doors and wakes the boss")
	boss.health.take_damage(DamageInfo.new(BIG_HIT, null, &"test", Vector2.ZERO))
	await physics_frames(2)
	check(not ground.is_sealed() and ground.get_boss() == null and ground.level.grid.is_floor(doors[0]),
			"the boss falls: the doors open")
	ground.player.teleport(ground.level.cell_center(Sandbox.START_CELL))
	await physics_frames(2)
	check(ground.get_boss() != null and ground.get_boss() != boss and ground.get_boss().is_dormant,
			"back in the first room, a new boss waits in the arena")
	check(ground.player.health.min_hp == 1, "the immortal hero is on by default")
	ground.queue_free()
	await physics_frames(2)
	check(GameManager.config == config_before and Telemetry.write_enabled == telemetry_before, "leaving the ground puts the series and the logs back")


## With the dragon chosen (stage 60): the dragon flies beside the hero, who has no
## elements; the HUD shows the bars; the buttons set them (two full ones start a
## fusion); a fallen enemy drops essence of its floor's element.
func _test_dragon_ground() -> void:
	var setup: SandboxSetup = SandboxSetup.new()
	setup.enemy_ids = [&"skeleton"]
	setup.wave_size = 4
	setup.spells = [SandboxSetup.spell_choices()[0], null, null]
	setup.dragon = true
	SandboxSetup.last = setup
	Sandbox.skip_setup = true
	var ground: Sandbox = (load(SANDBOX_SCENE) as PackedScene).instantiate() as Sandbox
	add_child(ground)
	await physics_frames(2)
	check(ground.dragon != null and ground.dragon.player == ground.player and ground.player.spell_book.get_known().is_empty()
			and GameManager.config.dragon_core and ground.hud.dragon_panel != null and ground.dragon_panel != null,
			"with the dragon chosen: the dragon, no elements of the hero's own, the bars in the HUD")
	var essence: DragonEssence = ground.dragon.essence
	ground.dragon_panel.get_button(&"air", 1).pressed.emit()
	check(is_equal_approx(essence.fill_of(&"air"), ground.dragon_panel.fill_step), "+25 raises a bar by one step")
	ground.dragon_panel.get_button(&"air", 0).pressed.emit()
	ground.dragon_panel.get_button(&"earth", 0).pressed.emit()
	ground.dragon_panel.get_button(&"fire", 2).pressed.emit()
	check(is_equal_approx(essence.fill_of(&"air"), 0.0) and is_equal_approx(essence.fill_of(&"fire"), ground.dragon.config.max_fill),
			"0 empties a bar, 100 fills it")
	ground.dragon_panel.get_button(&"water", 2).pressed.emit()
	check(essence.is_fusing() and essence.fusion_pair() == ([&"fire", &"water"] as Array[StringName]), "two full bars start a fusion")
	var enemy: Enemy = ground.spawn_enemy(SandboxSetup.enemy_data(&"skeleton"), Sandbox.START_CELL + Vector2i(12, 0))
	ground.level.add_child(enemy)
	await physics_frames(1)
	enemy.health.take_damage(DamageInfo.new(BIG_HIT, null, &"test", Vector2.ZERO))
	await physics_frames(2)
	var orbs: Array[EssenceOrb] = []
	for node: Node in get_tree().get_nodes_in_group(Arrow.GROUP):
		if node is EssenceOrb:
			orbs.append(node as EssenceOrb)
	check(orbs.size() == 1 and orbs[0].element == &"earth", "a fallen skeleton drops earth essence (the ruins' element)")
	ground.queue_free()
	await physics_frames(2)


## The menu's "Proving ground" shows only with everything unlocked (testing).
func _test_menu_button() -> void:
	var unlocked_before: bool = Progress.unlock_all
	Progress.unlock_all = false
	var menu: Control = (load("res://ui/main_menu.tscn") as PackedScene).instantiate() as Control
	add_child(menu)
	await physics_frames(1)
	var button: Button = menu.get_sandbox_button()
	check(button != null and not button.visible, "the proving ground's button is hidden for the players")
	var unlock: CheckBox = menu.find_child("UnlockAll", true, false) as CheckBox
	if unlock != null:
		unlock.button_pressed = true
	check(button != null and button.visible and button.get_parent() == menu.play_button.get_parent(),
			"with everything unlocked it shows under Play")
	menu.queue_free()
	Progress.unlock_all = unlocked_before
	await physics_frames(1)


static func _spell(spells: Array[SpellData], id: StringName) -> SpellData:
	for spell_data: SpellData in spells:
		if spell_data.id == id:
			return spell_data
	return null
