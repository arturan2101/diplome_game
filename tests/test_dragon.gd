extends TestCase
## Headless test of the dragon companion's rules (stage 60, DragonEssence and
## DragonConfig): the flag is off in every series and leaves the log as it was; the
## levels and power by fill; the capacity of the four bars and how new essence takes
## from the others; the switch (first level's threshold, order, cooldown) and the
## automatic choice of the fullest bar; the fusion of two full bars (the table's
## recipe, 15 seconds, the switch closed, both bars back to 30), the choice of two among
## three full bars; and which element and how much essence an enemy drops.

const CONFIG: String = "res://combat/dragon/dragon_config.tres"


func run() -> void:
	_test_flag()
	_test_levels()
	_test_capacity()
	_test_switch()
	_test_fusion()
	_test_three_full()
	_test_recipes()
	_test_enemy_essence()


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
