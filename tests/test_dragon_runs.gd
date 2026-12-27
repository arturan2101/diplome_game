extends TestCase
## Headless test of stage 63: the dragon in ordinary runs. The camp's nest holds an egg
## until the first boss has fallen; then a dragon is picked there (or none), saved with
## the progress, and the next run has it (dragon_core on a copy of the config, never in
## the clean series). The merchant sells essence vials and the glade has a spring where
## the dragon drinks one element.

const CAMP_SCENE: String = "res://camp/camp.tscn"
const GAME_SCENE: String = "res://main/main.tscn"
const RUN_SEED: int = 63
const TEAL: int = 1


func run() -> void:
	var saved: Dictionary = Progress.to_dictionary()
	var persist: bool = Progress.persist
	var unlock_all: bool = Progress.unlock_all
	var config: ExperimentConfig = GameManager.config
	var write_was: bool = Telemetry.write_enabled
	Progress.persist = false
	Progress.unlock_all = false
	Progress.reset()
	Telemetry.write_enabled = false
	GameManager.config = GameManager.load_config("full")
	_test_config()
	_test_save()
	await _test_nest()
	await _test_run()
	Progress.unlock_all = unlock_all
	Progress.from_dictionary(saved)
	Progress.persist = persist
	GameManager.config = config
	Telemetry.write_enabled = write_was


func _test_config() -> void:
	var full: ExperimentConfig = GameManager.config
	GameManager.set_dragon_companion(true)
	check(GameManager.config.dragon_core and not full.dragon_core and GameManager.config.series == "full",
			"taking the dragon switches it on in a copy; the shared config stays as is")
	GameManager.set_dragon_companion(false)
	check(not GameManager.config.dragon_core, "leaving it switches it off")
	GameManager.config = GameManager.load_config("clean")
	GameManager.set_dragon_companion(true)
	check(not GameManager.config.dragon_core, "the clean series never gets a dragon")
	GameManager.config = full


func _test_save() -> void:
	check(not Progress.has_dragon() and not Progress.takes_dragon(), "a new save has only the egg")
	Progress.choose_dragon(TEAL)
	check(not Progress.takes_dragon(), "nothing goes along before the egg has hatched")
	check(Progress.hatch_dragon() and not Progress.hatch_dragon() and Progress.takes_dragon(), "the egg hatches once")
	var stored: Dictionary = JSON.parse_string(JSON.stringify(Progress.to_dictionary()))
	Progress.reset()
	Progress.from_dictionary(stored)
	check(Progress.dragon_hatched and Progress.dragon_look == TEAL, "the dragon is saved with the progress")
	Progress.from_dictionary({"shards": 3})
	check(not Progress.has_dragon() and Progress.dragon_look == Progress.NO_DRAGON, "an older save without a dragon loads")
	Progress.reset()


func _add_camp() -> Camp:
	var camp: Camp = (load(CAMP_SCENE) as PackedScene).instantiate() as Camp
	camp.change_scene_on_enter = false
	add_child(camp)
	await physics_frames(3)
	return camp


func _test_nest() -> void:
	var camp: Camp = await _add_camp()
	var reached: Dictionary = camp.level.grid.reachable_floor(camp.marks[Camp.MARK_START])
	check(camp.nest != null and reached.has(camp.marks[Camp.MARK_NEST] + Vector2i.DOWN), "the nest stands in reach")
	camp.nest.interact(camp.player)
	check(not camp.choice_screen.is_open() and camp.dragon == null, "with the egg there is nothing to choose yet")
	camp.queue_free()
	await physics_frames(2)
	Progress.hatch_dragon()
	camp = await _add_camp()
	camp.nest.interact(camp.player)
	var buttons: Array[Button] = camp.choice_screen.get_buttons()
	check(camp.choice_screen.is_open() and buttons.size() == camp.dragon_config.looks.size() + 1,
			"after a boss the nest offers every dragon and going alone")
	buttons[TEAL + 1].pressed.emit()
	await physics_frames(2)
	check(Progress.dragon_look == TEAL and camp.dragon != null and camp.dragon.config.look == TEAL, "the picked dragon flies beside the hero")
	camp.entrance.interact(camp.player)
	check(GameManager.config.dragon_core, "the run that starts here has it")
	camp.queue_free()
	await physics_frames(2)


func _test_run() -> void:
	GameManager.start_run(RUN_SEED)
	var game: Game = (load(GAME_SCENE) as PackedScene).instantiate() as Game
	game.death_screen_enabled = false
	add_child(game)
	await physics_frames(2)
	check(game.dragon != null and game.dragon.config.look == TEAL, "the run's dragon wears the chosen look")
	check(game.get_shop_goods().has(&"essence"), "merchants sell essence vials with the dragon")
	var vial: ShopOffer = ShopOffer.new()
	vial.kind = ShopOffer.Kind.GOODS
	vial.goods = &"essence"
	vial.price = 0
	game._check_goods([vial] as Array[ShopOffer])
	check(vial.goods_element == &"fire" and vial.get_id() == "essence_fire" and vial.is_available(null),
			"a vial holds the element the dragon has least of (%s)" % vial.get_title())
	game._use_goods(vial)
	check(is_equal_approx(game.dragon.essence.fill_of(&"fire"), game.dragon_config.vial_essence), "it fills that element's bar")
	game._start_glade()
	await physics_frames(2)
	var spring: EssenceSpring = game.essence_spring
	check(spring != null and game.level.grid.is_floor(game.level.cell_at(spring.global_position)) and spring.can_interact(game.player),
			"the glade has the spring of the elements")
	check(game.level.grid.reachable_floor(game.layout.entrance).has(game.level.cell_at(spring.global_position)), "it is in reach")
	spring.interact(game.player)
	check(game._spring_choice != null and game._spring_choice.is_open() and game._spring_choice.get_buttons().size() == 4,
			"it asks which of the four elements the dragon drinks")
	game._spring_choice.get_buttons()[1].pressed.emit()
	await physics_frames(2)
	check(is_equal_approx(game.dragon.essence.fill_of(&"water"), game.dragon_config.spring_essence) and spring.is_dry
			and not spring.can_interact(game.player) and not get_tree().paused, "the dragon drinks it, and the spring dries up")
	game.queue_free()
	await physics_frames(2)
	GameManager.set_dragon_companion(false)
	GameManager.start_run(RUN_SEED)
	game = (load(GAME_SCENE) as PackedScene).instantiate() as Game
	game.death_screen_enabled = false
	add_child(game)
	await physics_frames(2)
	game._start_glade()
	await physics_frames(2)
	check(game.dragon == null and game.essence_spring == null and not game.get_shop_goods().has(&"essence"),
			"without the dragon: no spring and no vials")
	game.queue_free()
	await physics_frames(2)
