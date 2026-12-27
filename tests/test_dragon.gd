extends TestCase
## Headless test of the dragon companion's rules (stage 60, DragonEssence and
## DragonConfig): the flag is off in every series and leaves the log as it was; the
## levels and power by fill; the capacity of the four bars and how new essence takes
## from the others; the switch (first level's threshold, order, cooldown) and the
## automatic choice of the fullest bar; the fusion of two full bars (the table's
## recipe, 15 seconds, the switch closed, both bars back to 30), the choice of two among
## three full bars; and which element and how much essence an enemy drops. Step 2: the
## dragon breathes from itself at the nearest enemy, harder on a fuller bar; orbs fly to
## it; in a run with the flag the hero has no spells and fallen enemies drop orbs.
## Stage 61: a full bar gives no essence (two bars reach 100 while the others are
## filled), and the fusion memory chains two fusions into a second-tier spell.

const CONFIG: String = "res://combat/dragon/dragon_config.tres"
const PLAYER_SCENE: String = "res://actors/player/player.tscn"
const GAME_SCENE: String = "res://main/main.tscn"
const HP: int = 1000
const RUN_SEED: int = 60


func run() -> void:
	_test_flag()
	_test_levels()
	_test_capacity()
	_test_switch()
	_test_fusion()
	_test_three_full()
	_test_full_bar_kept()
	_test_chain()
	_test_chain_off()
	_test_recipes()
	_test_enemy_essence()
	await _test_breath()
	await _test_orbs()
	await _test_look()
	await _test_growth()
	await _test_game()


## A copy of the config without starting essence (tests set the bars themselves).
func _empty_config() -> DragonConfig:
	var config: DragonConfig = (load(CONFIG) as DragonConfig).duplicate() as DragonConfig
	config.start_fill = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
	return config


func _test_flag() -> void:
	var off: bool = true
	for series: String in ["full", "clean", "clean_soft"]:
		var config: ExperimentConfig = GameManager.load_config(series)
		if config.dragon_core or config.to_dictionary().has("dragon_core"):
			off = false
	var playtest: ExperimentConfig = (load("res://experiment/playtest.tres") as PlaytestSettings).config
	if playtest == null or playtest.dragon_core:
		off = false
	check(off, "the dragon is off in every series, and the log's switches do not mention it")
	var on: ExperimentConfig = GameManager.load_config("full").duplicate() as ExperimentConfig
	on.dragon_core = true
	check(on.to_dictionary().get("dragon_core", false) == true, "with the dragon on, the log's switches say so")


func _test_levels() -> void:
	var config: DragonConfig = load(CONFIG) as DragonConfig
	var ids: Array[StringName] = []
	for spell_data: SpellData in config.element_spells:
		ids.append(spell_data.id)
	check(config.elements == ([&"fire", &"water", &"air", &"earth"] as Array[StringName])
			and ids == ([&"fireball", &"water", &"whirlwind", &"stone_spikes"] as Array[StringName]),
			"four bars, one per element of the game, each breathing its own spell")
	check(config.level_at(33.0) == 0 and config.level_at(34.0) == 1 and config.level_at(66.0) == 1
			and config.level_at(67.0) == 2 and config.level_at(100.0) == 3, "levels: 34 the first, 67 the second, 100 the third")
	check(config.power_at(20.0) == 0.0 and is_equal_approx(config.power_at(34.0), config.power_at_threshold)
			and is_equal_approx(config.power_at(100.0), config.power_at_full) and config.power_at(80.0) > config.power_at(50.0),
			"the breath grows with the fill: a weak element hits weaker")
	var start: DragonEssence = DragonEssence.new(config)
	check(start.breath_element() == &"earth" and int(start.breath()["level"]) == 1,
			"a run starts with earth at the first level, so the dragon breathes from the first room")


func _test_capacity() -> void:
	var essence: DragonEssence = DragonEssence.new(_empty_config())
	essence.add_essence(&"fire", 90.0)
	essence.add_essence(&"water", 90.0)
	var added: float = essence.add_essence(&"air", 60.0)
	check(is_equal_approx(added, 60.0) and is_equal_approx(essence.total(), 220.0)
			and is_equal_approx(essence.fill_of(&"fire"), 80.0) and is_equal_approx(essence.fill_of(&"water"), 80.0),
			"over the capacity, new essence takes from the other bars in proportion (%s)" % [essence.to_dictionary()])
	var full: DragonEssence = DragonEssence.new(_empty_config())
	check(is_equal_approx(full.add_essence(&"earth", 130.0), 100.0) and full.add_essence(&"earth", 10.0) == 0.0,
			"a bar holds 100 at most; essence into a full bar is lost")
	check(full.add_essence(&"nothing", 10.0) == 0.0, "an unknown element adds nothing")


func _test_switch() -> void:
	var essence: DragonEssence = DragonEssence.new(_empty_config())
	var switches: Array[StringName] = []
	essence.switched.connect(func(element: StringName) -> void: switches.append(element))
	check(essence.breath_index() == -1 and essence.breath().is_empty() and not essence.can_switch(),
			"below the first level the dragon does not breathe")
	essence.add_essence(&"air", 40.0)
	essence.add_essence(&"fire", 50.0)
	essence.add_essence(&"water", 33.0)
	check(essence.breath_element() == &"air", "the first bar to reach the first level is taken and kept")
	check(essence.try_switch() and essence.breath_element() == &"fire", "the switch moves to the next element in order with 34 or more")
	check(not essence.try_switch() and is_equal_approx(essence.switch_time_left(), essence.config.switch_cooldown),
			"then it waits 6 seconds")
	essence.update(essence.config.switch_cooldown)
	check(essence.try_switch() and essence.breath_element() == &"air", "after the wait it switches again, skipping a bar under 34 (water 33)")
	check(switches == ([&"fire", &"air"] as Array[StringName]), "every switch is reported (for the log)")
	essence.set_fill(&"air", 10.0)
	check(essence.breath_element() == &"fire", "when the held bar falls under the first level, the fullest is taken")
	var breath: Dictionary = essence.breath()
	check((breath["spell"] as SpellData).id == &"fireball" and int(breath["level"]) == 1
			and is_equal_approx(float(breath["power"]), essence.config.power_at(50.0)), "the breath: the element's spell at its bar's level and power")


func _test_fusion() -> void:
	var essence: DragonEssence = DragonEssence.new(_empty_config())
	var events: Array[String] = []
	essence.fusion_started.connect(func(a: StringName, b: StringName) -> void: events.append("start %s %s" % [a, b]))
	essence.fusion_ended.connect(func(a: StringName, b: StringName) -> void: events.append("end %s %s" % [a, b]))
	essence.set_fill(&"fire", 100.0)
	check(not essence.is_fusing(), "one full bar is not a fusion")
	essence.set_fill(&"water", 100.0)
	check(essence.is_fusing() and essence.fusion_pair() == ([&"fire", &"water"] as Array[StringName])
			and is_equal_approx(essence.fusion_time_left(), 15.0), "two full bars start a 15-second fusion")
	var breath: Dictionary = essence.breath()
	check((breath["spell"] as SpellData).id == &"steam" and int(breath["level"]) == essence.config.fusion_level,
			"the dragon breathes the fused spell of the table (fire + water = steam)")
	essence.update(essence.config.switch_cooldown)
	check(not essence.can_switch() and not essence.try_switch(), "no switching during a fusion")
	check(essence.add_essence(&"fire", 10.0) == 0.0 and is_equal_approx(essence.fill_of(&"fire"), 100.0),
			"the fusing bars stay full")
	essence.add_essence(&"air", 30.0)
	check(is_equal_approx(essence.fill_of(&"air"), 20.0) and is_equal_approx(essence.total(), 220.0),
			"essence of another element takes only from the bars not fusing")
	essence.update(15.0 - essence.config.switch_cooldown - 0.1)
	check(essence.is_fusing(), "the fusion lasts its 15 seconds")
	essence.update(0.2)
	check(not essence.is_fusing() and is_equal_approx(essence.fill_of(&"fire"), 30.0) and is_equal_approx(essence.fill_of(&"water"), 30.0),
			"after the fusion both bars drop to 30")
	check(events == (["start fire water", "end fire water"] as Array[String]), "the start and the end of a fusion are reported")


## Three full bars at once (a bigger capacity in the config): the two that received
## essence last fuse.
func _test_three_full() -> void:
	var config: DragonConfig = _empty_config()
	config.capacity = 400.0
	var essence: DragonEssence = DragonEssence.new(config)
	essence.fills = PackedFloat32Array([100.0, 100.0, 99.0, 0.0])
	essence._received = PackedInt64Array([1, 3, 2, 0])
	essence._receive_count = 3
	essence.add_essence(&"air", 1.0)
	check(essence.fusion_pair() == ([&"water", &"air"] as Array[StringName]) and essence.fusion_recipe().result.id == &"lightning",
			"of three full bars, the two that received essence last fuse (air + water = lightning)")


## A full bar keeps its fill: the second bar grows at the cost of the bars not full,
## so two bars reach 100 even when the other two hold essence.
func _test_full_bar_kept() -> void:
	var essence: DragonEssence = DragonEssence.new(_empty_config())
	essence.set_fill(&"fire", 100.0)
	essence.set_fill(&"water", 60.0)
	essence.set_fill(&"air", 60.0)
	var added: float = essence.add_essence(&"water", 40.0)
	check(is_equal_approx(added, 40.0) and is_equal_approx(essence.fill_of(&"fire"), 100.0)
			and is_equal_approx(essence.fill_of(&"air"), 20.0) and essence.is_fusing(),
			"over the capacity a full bar gives nothing: water reaches 100 from air, fire stays full and they fuse (%s)" % [essence.to_dictionary()])
	var spread: DragonEssence = DragonEssence.new(_empty_config())
	spread.set_fill(&"fire", 100.0)
	spread.set_fill(&"air", 30.0)
	spread.set_fill(&"earth", 30.0)
	spread.set_fill(&"water", 60.0)
	spread.add_essence(&"water", 20.0)
	check(is_equal_approx(spread.fill_of(&"fire"), 100.0) and is_equal_approx(spread.fill_of(&"air"), 20.0)
			and is_equal_approx(spread.fill_of(&"earth"), 20.0), "the bars not full give in proportion, as before (%s)" % [spread.to_dictionary()])


## Fire + earth (lava) is remembered; then water + air (lightning) chains with it into
## volcanic lightning, which spends the memory. A fusion that pairs with nothing in
## the table is plain and becomes the new memory.
func _test_chain() -> void:
	var essence: DragonEssence = DragonEssence.new(_empty_config())
	var duration: float = essence.config.fusion_duration
	essence.set_fill(&"fire", 100.0)
	essence.set_fill(&"earth", 100.0)
	check(essence.fusion_spell().id == &"lava" and not essence.is_chained_fusion() and essence.fusion_memory() == null,
			"the first fusion is plain (fire + earth = lava), nothing remembered yet")
	essence.update(duration + 0.1)
	check(not essence.is_fusing() and essence.fusion_memory() != null and essence.fusion_memory().id == &"lava",
			"after the fusion the dragon remembers lava")
	essence.set_fill(&"water", 100.0)
	essence.set_fill(&"air", 100.0)
	var breath: Dictionary = essence.breath()
	check(essence.is_chained_fusion() and (breath["spell"] as SpellData).id == &"volcanic_lightning"
			and essence.fusion_memory() == null, "water + air (lightning) after lava chains into volcanic lightning and spends the memory")
	check(essence.fusion_recipe().result.id == &"lightning", "the pair's own recipe stays lightning")
	essence.update(duration + 0.1)
	check(essence.fusion_memory() == null, "a chain is not remembered")
	essence.set_fill(&"fire", 100.0)
	essence.set_fill(&"water", 100.0)
	essence.update(duration + 0.1)
	essence.set_fill(&"air", 100.0)
	essence.set_fill(&"earth", 100.0)
	check(essence.fusion_spell().id == &"sandstorm" and not essence.is_chained_fusion() and essence.fusion_memory().id == &"steam",
			"steam then sandstorm pair with nothing: the fusion is plain, steam stays remembered until it ends")
	essence.update(duration + 0.1)
	check(essence.fusion_memory().id == &"sandstorm", "a plain fusion replaces the memory")


func _test_chain_off() -> void:
	var config: DragonConfig = _empty_config()
	config.fusion_chains = false
	var essence: DragonEssence = DragonEssence.new(config)
	essence.set_fill(&"fire", 100.0)
	essence.set_fill(&"earth", 100.0)
	essence.update(config.fusion_duration + 0.1)
	essence.set_fill(&"water", 100.0)
	essence.set_fill(&"air", 100.0)
	check(essence.fusion_memory() == null and essence.fusion_spell().id == &"lightning" and not essence.is_chained_fusion(),
			"with fusion_chains off nothing is remembered and every fusion is plain")


func _test_recipes() -> void:
	var essence: DragonEssence = DragonEssence.new(_empty_config())
	var expected: Dictionary = {"fire+water": &"steam", "fire+air": &"plasma", "fire+earth": &"lava",
			"water+air": &"lightning", "water+earth": &"vines", "air+earth": &"sandstorm"}
	var found: Dictionary = {}
	var elements: Array[StringName] = essence.config.elements
	for i in elements.size():
		for j in range(i + 1, elements.size()):
			var recipe: FusionRecipe = essence.recipe_for(i, j)
			found["%s+%s" % [elements[i], elements[j]]] = recipe.result.id if recipe != null else &""
	check(found == expected, "every pair of elements fuses by combat/spells/fusions.tres (%s)" % [found])


func _test_enemy_essence() -> void:
	var config: DragonConfig = load(CONFIG) as DragonConfig
	check(config.element_for(&"ember_imp", &"ruins") == &"fire" and config.element_for(&"ghost", &"flooded") == &"air",
			"an enemy type with its own element gives that element on any floor")
	check(config.element_for(&"skeleton", &"flooded") == &"water" and config.element_for(&"skeleton", &"fire") == &"fire"
			and config.element_for(&"skeleton", &"") == &"earth", "other enemies give their floor's element, earth without floor styles")
	var skeleton: EnemyData = load("res://actors/enemies/skeleton.tres") as EnemyData
	var elite: EnemyData = load("res://actors/enemies/skeleton_shield.tres") as EnemyData
	var boss: EnemyData = load("res://actors/enemies/guardian.tres") as EnemyData
	check(is_equal_approx(config.essence_for(skeleton), config.essence_per_kill)
			and is_equal_approx(config.essence_for(elite), config.essence_per_kill * (config.elite_multiplier if elite.is_elite else 1.0))
			and is_equal_approx(config.essence_for(boss), config.boss_essence) and config.essence_for(skeleton, true) == config.summon_essence,
			"essence: an enemy 12, an elite twice, a boss 40, a boss's servant none")


func _add_enemy(at: Vector2) -> Enemy:
	var data: EnemyData = TestFactory.melee_enemy_data(&"dragon_test")
	data.max_hp = HP
	var enemy: Enemy = TestFactory.enemy(data)
	add_child(enemy)
	enemy.global_position = at
	await physics_frames(1)
	return enemy


## A hero with a dragon at a spot, the bars set to these fills.
func _add_hero(at: Vector2, fills: PackedFloat32Array) -> Dragon:
	var player: Player = (load(PLAYER_SCENE) as PackedScene).instantiate() as Player
	add_child(player)
	player.global_position = at
	var dragon: Dragon = Dragon.new()
	dragon.setup(player, _empty_config())
	dragon.essence.fills = fills
	add_child(dragon)
	await physics_frames(1)
	return dragon


func _test_breath() -> void:
	var origin: Vector2 = Vector2(2000.0, 2000.0)
	var dragon: Dragon = await _add_hero(origin, PackedFloat32Array([0.0, 0.0, 0.0, 40.0]))
	var enemy: Enemy = await _add_enemy(origin + Vector2(40.0, 0.0))
	await physics_frames(3)
	var spikes: Spell = dragon.get_spell(dragon.config.spell_of(dragon.config.index_of(&"earth")))
	check(spikes != null and spikes.origin_node == dragon and spikes.caster == dragon.player and not spikes.is_ready(),
			"the dragon breathes its earth bar's spell by itself, from itself, with the hero as caster")
	check(enemy.health.hp < HP, "the breath hurts the nearest enemy (%d)" % (HP - enemy.health.hp))
	var weak: int = HP - enemy.health.hp
	check(is_equal_approx(spikes.power_scale, dragon.config.power_at(40.0)) and spikes.level == 1,
			"a bar at 40 breathes at level 1 with its power")
	var scaled: float = spikes.data.cooldown_at(1) * dragon.config.breath_cooldown_scale
	check(spikes._cooldown_left <= scaled + 0.001 and spikes._cooldown_left > scaled - 0.2,
			"the breath's cooldown is the spell's times breath_cooldown_scale (%.2f of %.2f)" % [spikes._cooldown_left, scaled])
	dragon.essence.fills = PackedFloat32Array([0.0, 0.0, 0.0, 100.0])
	spikes._cooldown_left = 0.0
	var before: int = enemy.health.hp
	await physics_frames(3)
	check(spikes.level == 3 and before - enemy.health.hp > weak, "a full bar breathes at level 3 and hits harder (%d > %d)" % [before - enemy.health.hp, weak])
	var far: Dragon = await _add_hero(origin + Vector2(0.0, 600.0), PackedFloat32Array([0.0, 0.0, 0.0, 10.0]))
	await physics_frames(2)
	check(far.get_spell(far.config.spell_of(3)) == null, "under the first level the dragon does not breathe")
	for node: Node in [dragon.player, dragon, enemy, far.player, far]:
		node.queue_free()
	for node: Node in get_tree().get_nodes_in_group(Arrow.GROUP):
		node.queue_free()
	await physics_frames(2)


func _test_orbs() -> void:
	var origin: Vector2 = Vector2(3000.0, 2000.0)
	var dragon: Dragon = await _add_hero(origin, PackedFloat32Array([0.0, 0.0, 0.0, 0.0]))
	await physics_frames(10)
	var near: EssenceOrb = EssenceOrb.spawn(self, dragon.global_position + Vector2(30.0, 0.0), &"fire", 12.0, dragon.config)
	var far: EssenceOrb = EssenceOrb.spawn(self, dragon.global_position + Vector2(300.0, 0.0), &"water", 12.0, dragon.config)
	await physics_frames(20)
	check(not is_instance_valid(near) and is_equal_approx(dragon.essence.fill_of(&"fire"), 12.0),
			"an orb near the dragon flies to it and fills its element's bar")
	check(is_instance_valid(far) and not far.is_flying() and dragon.essence.fill_of(&"water") == 0.0,
			"an orb far from the dragon waits")
	# Stage 62: no room for it, so it waits instead of being wasted.
	dragon.essence.set_fill(&"fire", dragon.config.max_fill)
	var waiting: EssenceOrb = EssenceOrb.spawn(self, dragon.global_position + Vector2(20.0, 0.0), &"fire", 12.0, dragon.config)
	await physics_frames(20)
	check(is_instance_valid(waiting) and not waiting.is_flying(), "an orb of a full bar's element waits on the floor")
	dragon.essence.set_fill(&"fire", 40.0)
	await physics_frames(20)
	check(not is_instance_valid(waiting) and is_equal_approx(dragon.essence.fill_of(&"fire"), 52.0),
			"it is taken once the bar has room")
	for node: Node in [dragon.player, dragon, far]:
		node.queue_free()
	await physics_frames(2)


## Stage 63: during a fusion the dragon grows up (the grown look of the fused spell and
## its aura), and shrinks back after it; every look and fused spell has its art.
func _test_growth() -> void:
	var all_art: bool = true
	for look: int in _empty_config().looks.size():
		var worn: DragonConfig = _empty_config()
		worn.apply_look(look)
		for recipe: FusionRecipe in worn.fusions.recipes:
			var grown: SpriteFrames = worn.fusion_frames_for(recipe.result.id)
			if grown == null or not grown.has_animation(Dragon.FLY_LEFT) or worn.fusion_aura_for(recipe.result.id) == null \
					or worn.fusion_flash_for(recipe.result.id) == null:
				all_art = false
	check(all_art, "every dragon has a grown look, an aura and a flash for every fused spell")
	var dragon: Dragon = await _add_hero(Vector2(3000.0, 3000.0), PackedFloat32Array([0.0, 0.0, 0.0, 0.0]))
	dragon.essence.set_fill(&"fire", 100.0)
	dragon.essence.set_fill(&"earth", 100.0)
	await physics_frames(12)
	check(dragon.is_grown() and dragon.sprite.sprite_frames == dragon.config.fusion_frames_for(&"lava")
			and dragon.get_node_or_null("Aura") != null, "in a fusion the dragon wears the grown look and the aura of its spell")
	dragon.essence.update(dragon.config.fusion_duration)
	await physics_frames(12)
	check(not dragon.is_grown() and dragon.sprite.sprite_frames != dragon.config.fusion_frames_for(&"lava")
			and dragon.get_node_or_null("Aura") == null, "after the fusion it is small again")
	for node: Node in [dragon.player, dragon]:
		node.queue_free()
	await physics_frames(2)


func _test_game() -> void:
	var write_was: bool = Telemetry.write_enabled
	Telemetry.write_enabled = false
	var config: ExperimentConfig = GameManager.load_config("full").duplicate() as ExperimentConfig
	config.dragon_core = true
	GameManager.config = config
	GameManager.start_run(RUN_SEED)
	var game: Game = (load(GAME_SCENE) as PackedScene).instantiate() as Game
	game.death_screen_enabled = false
	add_child(game)
	await physics_frames(2)
	check(game.dragon != null and game.dragon.player == game.player and not game.player_spells_enabled()
			and game.player.spell_book.get_known().is_empty(), "with the flag the run has the dragon and the hero no spells of their own")
	var enemy: Enemy = game.spawn_enemy(load("res://actors/enemies/ember_imp.tres") as EnemyData,
			game.level.cell_at(game.player.global_position) + Vector2i(30, 30))
	await physics_frames(1)
	enemy.health.take_damage(DamageInfo.new(100000, null, &"test", Vector2.ZERO))
	await physics_frames(2)
	var orbs: Array[EssenceOrb] = []
	for node: Node in get_tree().get_nodes_in_group(Arrow.GROUP):
		if node is EssenceOrb:
			orbs.append(node as EssenceOrb)
	check(orbs.size() == 1 and orbs[0].element == &"fire" and is_equal_approx(orbs[0].amount, game.dragon_config.essence_per_kill),
			"a fallen ember imp drops an orb of fire essence")
	check(game.hud.dragon_panel != null and game.hud.dragon_panel.dragon == game.dragon and game.hud.dragon_panel.is_visible_in_tree(),
			"the HUD shows the dragon's bars")
	check(game.hud.dragon_button != null and game.hud.dragon_button.action == DragonEssence.SWITCH_ACTION
			and InputMap.has_action(DragonEssence.SWITCH_ACTION), "the HUD has the switch button on the dragon_switch action")
	var essence: DragonEssence = game.dragon.essence
	essence.set_fill(&"fire", 50.0)
	Input.action_press(DragonEssence.SWITCH_ACTION)
	await physics_frames(1)
	Input.action_release(DragonEssence.SWITCH_ACTION)
	await physics_frames(1)
	check(essence.breath_element() == &"fire" and game.hud.dragon_panel.status_text() == "Switch %ds" % ceili(game.dragon_config.switch_cooldown),
			"the switch action moves the breath to the next element and the HUD shows the cooldown")
	await _test_telemetry(game)
	await _test_bot(game)
	game.queue_free()
	await physics_frames(2)
	GameManager.config = GameManager.load_config("full")
	var plain: Game = (load(GAME_SCENE) as PackedScene).instantiate() as Game
	plain.death_screen_enabled = false
	add_child(plain)
	await physics_frames(2)
	check(plain.dragon == null and plain.player_spells_enabled() and get_tree().get_nodes_in_group(Dragon.GROUP).is_empty(),
			"without the flag there is no dragon and the hero's spells are as before")
	plain.queue_free()
	Telemetry.write_enabled = write_was
	GameManager.config = GameManager.DEFAULT_CONFIG
	await physics_frames(3)


## The section line gets a "dragon" part (bars on entry and exit, pickups by element,
## switches, fusions, timed events); breaths count as spell uses and damage; the
## director's PlayerState carries the bars.
func _test_telemetry(game: Game) -> void:
	var dragon: Dragon = game.dragon
	var essence: DragonEssence = dragon.essence
	dragon.collect(&"water", 12.0)
	essence.update(game.dragon_config.switch_cooldown + 0.1)
	essence.try_switch()
	essence.set_fill(&"earth", 0.0)
	essence.set_fill(&"fire", game.dragon_config.max_fill)
	essence.set_fill(&"water", game.dragon_config.max_fill)
	check(essence.is_fusing(), "two full bars start a fusion in the game")
	essence.update(game.dragon_config.fusion_duration + 0.1)
	dragon.breath_cast.emit(&"dragon_test")
	dragon.breath_damage.emit(&"dragon_test", 7)
	var state: PlayerState = game._make_player_state()
	check(state.dragon_essence == essence.to_dictionary() and not state.dragon_essence.is_empty(),
			"the director's PlayerState carries the four bars")
	var record: Dictionary = Telemetry.end_section(false)
	check(record.has("dragon") and bool(record["config"].get("dragon_core", false)), "the section line has the dragon part and the flag")
	if not record.has("dragon"):
		return
	var part: Dictionary = record["dragon"]
	var types: Array[String] = []
	var timed: bool = true
	for event: Dictionary in part["events"]:
		types.append(String(event["type"]))
		timed = timed and event.has("t")
	check(part["entry"] == {"fire": 0.0, "water": 0.0, "air": 0.0, "earth": 34.0} and part["exit"] == essence.to_dictionary(),
			"the dragon part keeps the bars on entry and exit")
	check(is_equal_approx(float(part["pickups"].get("water", 0.0)), game.dragon_config.max_fill) and int(part["switches"]) == types.count("switch")
			and int(part["switches"]) >= 1 and int(part["fusions"]) == 1, "pickups by element, switches and fusions are counted")
	check(types.has("pickup") and types.has("switch") and types.has("fusion_start") and types.has("fusion_end") and timed,
			"every dragon event is logged with its time")
	var start: Dictionary = {}
	for event: Dictionary in part["events"]:
		if event["type"] == "fusion_start":
			start = event
	check(start.get("spell", "") == "steam" and start.get("chain", true) == false,
			"a fusion's start logs its spell and whether it chained (%s)" % [start])
	check(int(record["spell_uses"].get("dragon_test", 0)) == 1 and int(record["spell_damage"].get("dragon_test", 0)) == 7,
			"the dragon's breaths count as spell uses and spell damage")
	check(JSON.parse_string(JSON.stringify(record)) is Dictionary, "the line with the dragon part is valid JSON")


## The bot keeps the strongest element: with the switch ready and a fuller bar it
## presses the switch.
func _test_bot(game: Game) -> void:
	var essence: DragonEssence = game.dragon.essence
	essence.update(game.dragon_config.switch_cooldown + 0.1)
	for element: StringName in game.dragon_config.elements:
		essence.set_fill(element, 0.0)
	essence.set_fill(&"earth", 40.0)
	essence.set_fill(&"fire", 80.0)
	var held: StringName = essence.breath_element()
	var bot: BotPlayer = game.add_bot()
	await physics_frames(4)
	check(held == &"earth" and essence.breath_element() == &"fire", "the bot switches to the fuller bar")
	await physics_frames(2)
	var switched_to: StringName = essence.breath_element()
	essence.update(game.dragon_config.switch_cooldown + 0.1)
	await physics_frames(4)
	check(switched_to == &"fire" and essence.breath_element() == &"fire", "the bot keeps the strongest element")
	bot.queue_free()
	await physics_frames(1)


## The dragon wears its flight loops: the view follows the hero's facing (a real left
## view, never a flipped right one), the dragon stays under the hero.
func _test_look() -> void:
	check(Dragon.animation_for(Vector2.LEFT) == Dragon.FLY_LEFT and Dragon.animation_for(Vector2.RIGHT) == Dragon.FLY_RIGHT
			and Dragon.animation_for(Vector2.UP) == Dragon.FLY_UP and Dragon.animation_for(Vector2(0.3, 0.9)) == Dragon.FLY_DOWN,
			"the stronger axis of the facing picks one of the four views")
	var config: DragonConfig = load(CONFIG) as DragonConfig
	var frames_ok: bool = config.frames != null and config.looks.size() == config.look_names.size() and config.looks.size() == config.look_ids.size()
	for look: SpriteFrames in config.looks:
		for animation: StringName in [Dragon.FLY_DOWN, Dragon.FLY_RIGHT, Dragon.FLY_UP, Dragon.FLY_LEFT]:
			frames_ok = frames_ok and look.has_animation(animation) and look.get_frame_count(animation) > 0
	check(frames_ok, "every dragon look has the four flight loops")
	var sets_ok: bool = true
	for at in config.looks.size() * config.elements.size():
		var worn: DragonConfig = config.duplicate() as DragonConfig
		worn.apply_look(at / config.elements.size())
		var element_set: SpriteFrames = worn.frames_for(at % config.elements.size())
		sets_ok = sets_ok and element_set != worn.frames
		for animation: StringName in [Dragon.FLY_DOWN, Dragon.FLY_RIGHT, Dragon.FLY_UP, Dragon.FLY_LEFT]:
			sets_ok = (sets_ok and element_set.has_animation(animation)
					and element_set.get_frame_count(animation) == worn.frames.get_frame_count(animation))
	check(sets_ok, "every look has a set per element with the plain look's loops and frame counts")
	var teal: DragonConfig = config.duplicate() as DragonConfig
	teal.apply_look(1)
	check(teal.frames == config.looks[1] and teal.frames_for(-1) == config.looks[1]
			and teal.frames_for(2) == load("res://assets/art/characters/dragon/dragon_teal_air_frames.tres"),
			"a look: its plain loops before any breath, its element's set (teal air) when breathing")
	var dragon: Dragon = await _add_hero(Vector2(4000.0, 2000.0), PackedFloat32Array([0.0, 0.0, 0.0, 0.0]))
	dragon.flight.velocity = Vector2(-60.0, 0.0)
	dragon.flight.position.x += 60.0
	await physics_frames(2)
	check(dragon.sprite != null and dragon.sprite.animation == Dragon.FLY_LEFT and not dragon.sprite.flip_h and dragon.sprite.is_playing(),
			"flying left, the dragon plays its left view, not flipped")
	check(dragon.z_index < dragon.player.z_index, "the dragon is drawn under the hero")
	check(dragon.sprite.sprite_frames == dragon.config.frames, "breathing nothing, the dragon wears its plain look")
	await physics_frames(3)
	var frame: int = dragon.sprite.frame
	dragon.essence.set_fill(&"water", 50.0)
	await physics_frames(1)
	check(dragon.sprite.sprite_frames == dragon.config.frames_for(1) and dragon.sprite.animation == Dragon.FLY_LEFT
			and dragon.sprite.is_playing() and absi(dragon.sprite.frame - frame) <= 1,
			"breathing water, it wears the water look and keeps its view and frame")
	for node: Node in [dragon.player, dragon]:
		node.queue_free()
	await physics_frames(2)

