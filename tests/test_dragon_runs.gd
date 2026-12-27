extends TestCase
## Headless test of stage 63: the dragon in ordinary runs. Dragons are
## bought at the camp's nest with ruin shards, each on its own (stage 69), and one (or
## none) is picked there, saved with the progress, and the next run has it (dragon_core on a copy of the config, never in
## the clean series). The merchant sells essence vials and the glade has a spring where
## the dragon drinks one element.

const CAMP_SCENE: String = "res://camp/camp.tscn"
const GAME_SCENE: String = "res://main/main.tscn"
const RUN_SEED: int = 63
const RED: int = 0
const TEAL: int = 1
const WYVERN: int = 2
const PRICE: int = 30
const NEW_PRICE: int = 50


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
	check(not Progress.has_dragon() and not Progress.takes_dragon(), "a new save has no dragon")
	Progress.choose_dragon(TEAL)
	check(not Progress.takes_dragon(), "a dragon that is not bought does not go along")
	Progress.add_shards(PRICE + 1)
	check(Progress.buy_dragon(TEAL, PRICE) and Progress.shards == 1 and Progress.takes_dragon(), "a dragon is bought with shards")
	check(not Progress.buy_dragon(RED, PRICE) and Progress.shards == 1 and not Progress.owns_dragon(RED),
			"the other one costs its own shards; with too few nothing is spent")
	Progress.add_shards(PRICE)
	check(not Progress.buy_dragon(TEAL, PRICE) and Progress.shards == PRICE + 1, "an owned dragon is not paid for twice")
	var stored: Dictionary = JSON.parse_string(JSON.stringify(Progress.to_dictionary()))
	Progress.reset()
	Progress.from_dictionary(stored)
	check(Progress.owned_dragons == ([TEAL] as Array[int]) and Progress.dragon_look == TEAL, "the dragon is saved with the progress")
	Progress.from_dictionary({"shards": 3})
	check(not Progress.has_dragon() and Progress.dragon_look == Progress.NO_DRAGON, "an older save without a dragon loads")
	Progress.from_dictionary({"dragon_hatched": true, "dragon_look": TEAL})
	check(Progress.owns_dragon(RED) and Progress.owns_dragon(TEAL) and Progress.takes_dragon(), "a save with a hatched egg keeps both dragons")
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
	var prices_ok: bool = camp.dragon_config.prices.size() == camp.dragon_config.looks.size()
	for look in camp.dragon_config.looks.size():
		prices_ok = prices_ok and camp.dragon_config.price_of(look) == (PRICE if look <= TEAL else NEW_PRICE)
	check(prices_ok, "the first two dragons cost %d shards, the four others %d" % [PRICE, NEW_PRICE])
	Progress.add_shards(PRICE - 1)
	camp.nest.interact(camp.player)
	var buttons: Array[Button] = camp.choice_screen.get_buttons()
	check(camp.choice_screen.is_open() and buttons.size() == camp.dragon_config.looks.size() + 1 and not buttons[0].disabled
			and buttons[RED + 1].disabled and buttons[TEAL + 1].disabled,
			"with too few shards the nest shows every dragon, but only going alone can be picked")
	camp.choice_screen.close()
	Progress.add_shards(1)
	camp.nest.interact(camp.player)
	buttons = camp.choice_screen.get_buttons()
	await get_tree().process_frame
	var view: Rect2 = camp.get_viewport().get_visible_rect()
	var fits: bool = true
	for button: Button in buttons:
		fits = fits and view.encloses(button.get_global_rect())
	check(buttons.size() == 7 and fits, "going alone and all six dragons fit on the screen")
	check(buttons[WYVERN + 1].disabled and buttons[WYVERN + 1].text.contains(str(NEW_PRICE)), "a dearer one shows its price and stays out of reach")
	check(not buttons[RED + 1].disabled and not buttons[TEAL + 1].disabled, "with enough shards either can be bought, no boss needed")
	var egg: Node2D = camp._nest_picture
	buttons[TEAL + 1].pressed.emit()
	await physics_frames(2)
	check(Progress.shards == 0 and Progress.owns_dragon(TEAL) and not Progress.owns_dragon(RED), "only the picked one is paid for")
	check(not is_instance_valid(egg) and is_instance_valid(camp._nest_picture), "the egg is gone from the nest")
	check(Progress.dragon_look == TEAL and camp.dragon != null and camp.dragon.config.look == TEAL, "the picked dragon flies beside the hero")
	camp.nest.interact(camp.player)
	buttons = camp.choice_screen.get_buttons()
	check(buttons[RED + 1].disabled and not buttons[TEAL + 1].disabled and buttons[TEAL + 1].button_pressed, "the other one still has its price")
	buttons[0].pressed.emit()
	await physics_frames(2)
	check(camp.dragon == null and Progress.owns_dragon(TEAL), "going alone keeps the dragon owned")
	camp._pick_dragon(TEAL)
	await physics_frames(2)
	check(camp.dragon != null and Progress.shards == 0, "an owned one comes along for free")
	Progress.add_shards(NEW_PRICE + 1)
	camp._pick_dragon(WYVERN)
	await physics_frames(2)
	check(Progress.owns_dragon(WYVERN) and Progress.shards == 1 and camp.dragon.config.look == WYVERN, "a dearer one takes its own price")
	camp._pick_dragon(TEAL)
	await physics_frames(2)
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
