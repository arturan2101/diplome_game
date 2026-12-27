class_name Game
extends Node2D
## One run: asks the director for a plan, has the generator build the section, fills
## the Level with enemies and pickups, and moves on when the player goes through the
## gate. In an ordinary section the gate is open from the start. The last section of
## a depth is an arena: when the player walks into its last room the doors seal, the
## enemies come in one or two waves, and only then do the doors and the gate open.
## The director and the generator never touch the scene tree; this script does.

## Emitted when a section is built and the player stands at its entrance.
signal section_started(plan: SectionPlan, layout: SectionLayout)
## Emitted when the player leaves a section through the gate (not on death).
signal section_finished(plan: SectionPlan, layout: SectionLayout)

const ENEMY_SCENE: PackedScene = preload("res://actors/enemies/enemy.tscn")
const WEAPON_PICKUP_SCENE: PackedScene = preload("res://actors/pickups/weapon_pickup.tscn")
const COIN_SCENE: PackedScene = preload("res://actors/pickups/coin.tscn")
## Extra cells looked at per merchant when a chest drops loot (the 3 x 3 kept free round him).
const LOOT_CELL_SPARE: int = 9
const SHARD_SCENE: PackedScene = preload("res://actors/pickups/shard.tscn")
## The dragon companion's numbers (stage 60, ExperimentConfig.dragon_core).
const DEFAULT_DRAGON_CONFIG: DragonConfig = preload("res://combat/dragon/dragon_config.tres")
const DEFAULT_CHEST_WEAPONS: WeaponPool = preload("res://combat/weapons/chest_weapons.tres")
## With batch 8 (ExperimentConfig.arsenal) chests and the shop also hold the spear, the
## daggers and the crossbow.
const ARSENAL_CHEST_WEAPONS: WeaponPool = preload("res://combat/weapons/chest_weapons_arsenal.tres")
## Stage 64 (ExperimentConfig.arsenal_two): the war hammer and the chakram too.
const ARSENAL_TWO_CHEST_WEAPONS: WeaponPool = preload("res://combat/weapons/chest_weapons_arsenal_two.tres")
const DEFAULT_RARITY_TABLE: RarityTable = preload("res://combat/weapons/rarity_table.tres")
const DEFAULT_BOSS_RARITY_TABLE: RarityTable = preload("res://combat/weapons/boss_rarity_table.tres")
const DEFAULT_WEAPON_LEVEL_TABLE: WeaponLevelTable = preload("res://combat/weapons/level_table.tres")
## How far (cells) a bought weapon lands from the merchant (stage 47).
const BOUGHT_WEAPON_DISTANCE: int = 2
const BOSS_CHEST_SCENE: PackedScene = preload("res://actors/pickups/chest_boss.tscn")
const DEFAULT_SPELL_POOL: SpellPool = preload("res://combat/spells/spell_pool.tres")
const SPELL_PICKUP_SCENE: PackedScene = preload("res://actors/pickups/spell_pickup.tscn")
const SPELL_CHOICE_SCENE: PackedScene = preload("res://ui/spell_choice.tscn")
const GATE_SCENE: PackedScene = preload("res://level/gate.tscn")
const ITEM_SCENES: Dictionary = {
	SectionLayout.ITEM_HEALTH_PACK: preload("res://actors/pickups/health_pack.tscn"),
	SectionLayout.ITEM_COIN: preload("res://actors/pickups/coin.tscn"),
	SectionLayout.ITEM_CHEST: preload("res://actors/pickups/chest.tscn"),
	SectionLayout.ITEM_SHRINE: preload("res://actors/pickups/shrine.tscn"),
	SectionLayout.ITEM_MERCHANT: preload("res://actors/npc/merchant.tscn"),
}
const DEFAULT_SHOP: ShopData = preload("res://shop/shop.tres")
const DEFAULT_FUSIONS: FusionTable = preload("res://combat/spells/fusions.tres")
const DEFAULT_PERKS: PerkTree = preload("res://progression/perks.tres")
## The flash where two spells merge (art: assets/art/fx/fusion_frames.tres).
const MERGE_FRAMES: SpriteFrames = preload("res://assets/art/fx/fusion_frames.tres")
const MERGE_ANIMATION: StringName = &"merge"
const DEFAULT_GLADE: GladeData = preload("res://generation/glade.tres")
const SHOP_SCREEN_SCENE: PackedScene = preload("res://ui/shop_screen.tscn")
## How many past sections the director looks at for "who hurts the player".
const RECENT_SECTIONS: int = 3
## The arena seals when the player is this many tiles inside its last room.
const ARENA_TRIGGER_DEPTH: int = 2
## Where an enemy was spawned (an arena puts strays back there when it seals).
const SPAWN_CELL_META: StringName = &"spawn_cell"
## Marks servants called by the boss: not planned, so not counted in the kill ratio,
## and they crumble when the boss falls.
const SUMMONED_META: StringName = &"summoned"
## Debug-only zoom; the export preset leaves tools/debug out, so it is loaded by path.
const DEBUG_ZOOM_SCRIPT: String = "res://tools/debug/debug_camera_zoom.gd"

@export var level: Level
@export var player: Player
@export var hud: Hud
@export var death_screen: DeathScreen
@export var pause_menu: PauseMenu
## Show the death screen when the player dies. Tests and simulations switch it off.
@export var death_screen_enabled: bool = true
## Weapons chests can hold. Empty = combat/weapons/chest_weapons.tres, or with batch 8
## on combat/weapons/chest_weapons_arsenal.tres.
@export var chest_weapons: WeaponPool
## Chances of common, rare and legendary chest weapons by depth.
## Empty = combat/weapons/rarity_table.tres.
@export var rarity_table: RarityTable
## How many coins fall out of a chest.
@export var chest_coins_min: int = 3
@export var chest_coins_max: int = 6
@export_group("Boss chest (stage 43)")
## Until the first boss falls (ExperimentConfig.boss_chest), the chance of a legendary
## weapon in any chest or shop, whatever the chest luck.
@export_range(0.0, 1.0) var early_legendary_chance: float = 0.01
## Rarities of the weapon in the chest the fallen boss leaves. Empty =
## combat/weapons/boss_rarity_table.tres (rare or legendary).
@export var boss_rarity_table: RarityTable
## Levels of the weapons in chests and shops by depth (with ExperimentConfig.arsenal);
## empty = combat/weapons/level_table.tres.
@export var weapon_level_table: WeaponLevelTable
## The elements' damage (after stage 49): this times the enemies' health growth at the
## depth (EnemyCatalog.hp_multiplier), so a spell keeps its share of an enemy's health.
## Spells only exist with ExperimentConfig.spells_enabled (off in the clean series).
@export var spell_base_power: float = 1.5
## With ExperimentConfig.earned_spell_power (stage 55, step 3d): the share of that depth
## growth the elements still get by themselves (0 = none, 0.5 = half, 1 = all of it).
@export var spell_depth_share: float = 0.0
## The boss chest holds this many times the coins of an ordinary chest.
@export var boss_chest_coin_scale: float = 2.0
## Sound of the boss chest opening (stage 48, batch 15 part 5).
@export var boss_chest_sound: StringName = &"boss_chest_open"
@export_group("")
## Spells of shrines and chest scrolls. Empty = combat/spells/spell_pool.tres.
@export var spell_pool: SpellPool
## Chance that a chest also holds a spell scroll.
@export_range(0.0, 1.0) var chest_spell_chance: float = 0.25
## How many spells a shrine offers.
@export var shrine_offer_count: int = 3
## Screen for choosing spells. Empty = one is created from ui/spell_choice.tscn.
@export var spell_choice: SpellChoice
## The traits of elite enemies (stage 66, ExperimentConfig.elite_traits).
@export var elite_trait_pool: EliteTraitPool = preload("res://actors/enemies/elite_traits/elite_traits.tres")
## The rewards offered after a boss (stage 55, step 3c, ExperimentConfig.boss_rewards).
@export var boss_reward_pool: BossRewardPool = preload("res://progression/boss_rewards.tres")
## The same and the run boons (stage 65, ExperimentConfig.run_boons).
@export var boon_reward_pool: BossRewardPool = preload("res://progression/boss_rewards_boons.tres")
## What merchants sell and for how much. Empty = shop/shop.tres.
@export var shop_data: ShopData
## The shop screen. Empty = one is created from ui/shop_screen.tscn.
@export var shop_screen: ShopScreen
## Which spells merge into which (stage 26). Empty = combat/spells/fusions.tres.
@export var fusion_table: FusionTable
## The dragon companion's numbers (stage 60). Empty = combat/dragon/dragon_config.tres.
@export var dragon_config: DragonConfig
## The camp's permanent skills (stage 35). Empty = progression/perks.tres.
@export var perk_tree: PerkTree
## Floor styles by depth (ExperimentConfig.floor_styles, stage 42). Empty =
## GameManager.floor_style_table() (level/floor_styles.tres, stage 48 styles by the flag).
@export var floor_styles: FloorStyleTable
## The merchant's glade between depths. Empty = generation/glade.tres.
@export var glade_data: GladeData
## The full game's tuning (ExperimentConfig.full_game_tuning): shop prices times this,
## chest coins times this (after stage 54 x1.5 more than before, and the boss chest's
## too), growing by tuned_coin_growth_per_depth a depth like the prices, and a chest
## stays shut while an enemy chasing the player is within chest_lock_radius pixels.
@export var tuned_shop_price: float = 1.5
@export var tuned_chest_coin_scale: float = 0.8625
@export var tuned_boss_chest_coin_scale: float = 1.5
@export var tuned_coin_growth_per_depth: float = 0.2
@export var chest_lock_radius: float = 80.0
## With the glade (spells are bought there), a secret room's chest holds a spell
## scroll with this chance, as a reward for finding it; other chests hold none.
@export_range(0.0, 1.0) var secret_chest_spell_chance: float = 0.5
## While the arena is sealed, this often (seconds) an enemy that ended up outside it
## (knocked through a door in the moment it closed) is put back where it started;
## otherwise nobody could reach it and the arena would never open.
@export var arena_stray_check_interval: float = 1.0

var plan: SectionPlan = null
var layout: SectionLayout = null
var gate: Gate = null

var _director: Director = null
var _builder: SectionBuilder = SectionBuilder.new()
## Enemies, pickups and the gate of the current section; freed with the section.
var _contents: Node2D = null
var _enemies_left: int = 0
var _is_changing_section: bool = false
## Arena: enemies of the waves not spawned yet (index 0 = second wave).
var _pending_waves: Array[Array] = []
## Boss arena with ExperimentConfig.boss_escort_on_seal: the first-wave enemies besides
## the boss, sent in (with spawn warnings) when the doors seal.
var _boss_escort: Array[Dictionary] = []
## The gate was open when a combat room sealed and is dark until the fight is over.
var _gate_held: bool = false
## The secret room of this section has been opened (its crack is floor).
var _secret_open: bool = false
var _is_arena_sealed: bool = false
var _is_arena_cleared: bool = false
var _stray_check_left: float = 0.0
## Spells that can turn up in this run: the whole pool, or with the progress between
## runs only the unlocked ones (stage 36).
var _run_spells: SpellPool = null
## Generator for what chests hold in the current section.
var _loot_rng: RandomNumberGenerator = null
## Scroll whose spell waits for the player to choose a slot.
var _pending_scroll: SpellPickup = null
## Combat rooms of the current section (doors lock, waves with spawn warnings).
var _combat: CombatRoomTracker = null
## True while the player is on the glade between depths (not a section).
var _in_glade: bool = false
## The secret room's cracked wall of this section, if any.
var _secret_wall: BreakableWall = null
## Two spells merged in the shop: the flash plays when the shop closes.
var _merge_pending: bool = false
## A new spell bought with both slots full waits for the player to choose a slot; the
## shop opens again afterwards. Paid only when a slot was chosen.
var _swap_offer: ShopOffer = null
var _swap_merchant: Merchant = null
## The bot playing this run, if any (simulations skip the boss's spell reward).
var _bot: BotPlayer = null
## The screen of a boss's rewards (made in code when first needed).
var boss_reward_choice: BossRewardChoice = null
## The boons taken this run (a child of the player), null without run_boons.
var run_boons: RunBoons = null
## The dragon companion (stage 60, with ExperimentConfig.dragon_core), else null.
var dragon: Dragon = null
## Boss rewards taken this run: shares of spell and of weapon damage (0.25 = +25%).
var _reward_spell_power: float = 0.0
var _reward_weapon_damage: float = 0.0
## Servants the boss called that are still alive, including ones not yet added to the
## section (they are added deferred, so get_enemies() may not show them yet).
var _servants: Array[Enemy] = []
## The glade's spring for the dragon (stage 63) and the choice of its element.
var essence_spring: EssenceSpring = null
var _spring_choice: CampChoiceScreen = null
## Goods bought this run (stage 42): depths a chest's rarity is rolled ahead (lucky
## charms), and rune keys waiting for the next hidden room.
var _bought_chest_luck: int = 0
var _rune_keys: int = 0
## Bosses beaten this run (stage 43: legendary weapons stay rare until the first).
var _bosses_defeated: int = 0
## rarity_table with the legendary chance held down, made on first use.
var _early_rarity_table: RarityTable = null


func _ready() -> void:
	if chest_weapons == null:
		chest_weapons = DEFAULT_CHEST_WEAPONS
		if GameManager.config.arsenal:
			chest_weapons = ARSENAL_TWO_CHEST_WEAPONS if GameManager.config.arsenal_two else ARSENAL_CHEST_WEAPONS
	if rarity_table == null:
		rarity_table = DEFAULT_RARITY_TABLE
	if boss_rarity_table == null:
		boss_rarity_table = DEFAULT_BOSS_RARITY_TABLE
	if weapon_level_table == null:
		weapon_level_table = DEFAULT_WEAPON_LEVEL_TABLE
	if spell_pool == null:
		spell_pool = DEFAULT_SPELL_POOL
	_run_spells = spell_pool.unlocked() if GameManager.config.meta_progression else spell_pool
	if spell_choice == null:
		spell_choice = SPELL_CHOICE_SCENE.instantiate() as SpellChoice
		add_child(spell_choice)
	spell_choice.closed.connect(_on_spell_choice_closed)
	boss_reward_choice = BossRewardChoice.new()
	add_child(boss_reward_choice)
	boss_reward_choice.chosen.connect(apply_boss_reward)
	if GameManager.config.run_boons:
		run_boons = RunBoons.new()
		run_boons.name = "RunBoons"
		run_boons.setup(player)
		run_boons.saved_from_death.connect(func() -> void: hud.show_banner("Second wind!"))
		player.add_child(run_boons)
		hud.bind_boons(run_boons)
	if shop_data == null:
		shop_data = DEFAULT_SHOP
	if GameManager.config.full_game_tuning:
		shop_data = shop_data.duplicate() as ShopData
		shop_data.price_multiplier = tuned_shop_price
	if fusion_table == null:
		fusion_table = DEFAULT_FUSIONS
	if perk_tree == null:
		perk_tree = DEFAULT_PERKS
	if glade_data == null:
		glade_data = DEFAULT_GLADE
	if floor_styles == null:
		floor_styles = GameManager.floor_style_table()
	if shop_screen == null:
		shop_screen = SHOP_SCREEN_SCENE.instantiate() as ShopScreen
		add_child(shop_screen)
	shop_screen.bought.connect(_on_shop_bought)
	shop_screen.closed.connect(_on_shop_closed)
	_combat = CombatRoomTracker.new()
	_combat.name = "CombatRooms"
	_combat.game = self
	_combat.room_sealed.connect(_on_combat_room_sealed)
	_combat.wave_started.connect(_on_combat_wave_started)
	_combat.room_cleared.connect(_on_combat_room_cleared)
	add_child(_combat)
	_director = GameManager.make_director()
	if OS.is_debug_build() and ResourceLoader.exists(DEBUG_ZOOM_SCRIPT):
		var zoom: Node = (load(DEBUG_ZOOM_SCRIPT) as GDScript).new()
		zoom.name = "DebugCameraZoom"
		add_child(zoom)
	_apply_perks()
	player.critical_hits = GameManager.config.arsenal
	player.add_weapon(GameManager.starting_weapon)
	player.set_skill(GameManager.starting_skill)
	hud.bind_player(player)
	if GameManager.config.dragon_core:
		_make_dragon()
	Telemetry.bot_profile = ""
	GameManager.player_died.connect(_on_player_died)
	var bot_profile: BotProfile = BotPlayer.profile_from_command_line()
	if bot_profile != null:
		add_bot(bot_profile)
	_start_section()


func _physics_process(delta: float) -> void:
	if not GameManager.is_run_over:
		GameManager.run_time += delta
		Playtest.add_play_time(delta)
	if is_arena() and not _is_arena_sealed and not _is_arena_cleared and _is_player_inside_arena():
		_seal_arena()
	elif _is_arena_sealed:
		_stray_check_left -= delta
		if _stray_check_left <= 0.0:
			_stray_check_left = arena_stray_check_interval
			_return_arena_strays(false)


## True if the current section ends with a locked arena.
func is_arena() -> bool:
	return layout != null and layout.arena_room >= 0


func is_arena_sealed() -> bool:
	return _is_arena_sealed


## The combat rooms of the current section.
func get_combat_rooms() -> CombatRoomTracker:
	return _combat


## True while the player is on the merchant's glade between depths.
func is_in_glade() -> bool:
	return _in_glade


## Enemy data by type id (from the director's catalog).
func get_enemy_data(id: StringName) -> EnemyData:
	return _director.catalog.get_by_id(id)


## Adds a node to the current section; it is freed with the section.
func add_section_node(node: Node) -> void:
	_contents.add_child(node)


## An enemy of this type on this cell, added to the section and counted like the
## planned ones (combat-room waves come in this way).
func spawn_enemy(enemy_data: EnemyData, cell: Vector2i) -> Enemy:
	var enemy: Enemy = _create_enemy(enemy_data, cell)
	_contents.add_child(enemy)
	return enemy


## Lets a bot play this run (headless simulations and tests). Without a profile it
## is the mid bot. The profile name goes to the log.
func add_bot(profile: BotProfile = null) -> BotPlayer:
	var bot: BotPlayer = BotPlayer.new()
	bot.game = self
	bot.profile = profile
	add_child(bot)
	_bot = bot
	Telemetry.bot_profile = String(bot.profile.id)
	return bot


## Enemies of the current section that are still alive.
func get_enemies() -> Array[Enemy]:
	var enemies: Array[Enemy] = []
	if _contents == null:
		return enemies
	for child: Node in _contents.get_children():
		var enemy: Enemy = child as Enemy
		if enemy != null and not enemy.health.is_dead():
			enemies.append(enemy)
	return enemies


## Pickups of the current section that are still on the ground.
func get_pickups() -> Array[Pickup]:
	var pickups: Array[Pickup] = []
	if _contents == null:
		return pickups
	for child: Node in _contents.get_children():
		var pickup: Pickup = child as Pickup
		if pickup != null and not pickup.is_queued_for_deletion():
			pickups.append(pickup)
	return pickups


## Shrines of the current section, used or not.
func get_shrines() -> Array[Shrine]:
	var shrines: Array[Shrine] = []
	if _contents == null:
		return shrines
	for child: Node in _contents.get_children():
		var shrine: Shrine = child as Shrine
		if shrine != null and not shrine.is_queued_for_deletion():
			shrines.append(shrine)
	return shrines


func _start_section() -> void:
	plan = _director.choose_next(_make_player_state())
	layout = _builder.build(plan, GameManager.make_section_rng(GameManager.section_index))
	_loot_rng = GameManager.make_loot_rng(GameManager.section_index)
	_is_arena_sealed = false
	_is_arena_cleared = false
	_clear_section()
	_apply_floor_style()
	_update_spell_power()
	level.build(layout.grid)
	_contents = Node2D.new()
	_contents.name = "Contents"
	level.add_child(_contents)
	_spawn_gate()
	_spawn_items()
	_spawn_secret()
	_spawn_breakable_cover()
	_spawn_floor_traps()
	_combat.setup(layout)
	_spawn_enemies()
	player.teleport(level.cell_center(layout.entrance))
	if dragon != null:
		dragon.snap_to_player()
	Telemetry.begin_section(plan, layout, player)
	section_started.emit(plan, layout)
	if not is_arena():
		gate.open()
	Sound.play_music(section_music())


## The floor style of the current depth (floor styles on): the level draws with its
## theme from now on; the first section of a new style shows its name.
func _apply_floor_style() -> void:
	if not GameManager.config.floor_styles or floor_styles.themes.is_empty():
		return
	var style: TileTheme = floor_theme_for(GameManager.depth)
	if style == level.theme:
		return
	var first: bool = level.theme == null or level.is_node_ready() and level.grid == null
	level.set_theme(style)
	if not first and style.display_name != "":
		hud.show_banner(style.display_name, style.plate_index)


## The music of the section or glade the player is in: the glade's, else the floor
## style's "<style>_explore" (ruins_explore without floor styles or its own track).
func section_music() -> StringName:
	if _in_glade:
		return &"glade_merchant"
	var style: StringName = level.theme.style_id if GameManager.config.floor_styles and level.theme != null else &"ruins"
	var track: StringName = StringName("%s_explore" % style)
	return track if Sound.has_music(track) else &"ruins_explore"


## The floor style of a depth (depth counted from 0).
func floor_theme_for(depth: int) -> TileTheme:
	return floor_styles.theme_at(depth)


## The merchant's glade between depths: a quiet clearing with the merchant, props and
## the gate; no enemies. Not a section: the section counters and lines do not change.
func _start_glade() -> void:
	_in_glade = true
	var rng: RandomNumberGenerator = GameManager.make_glade_rng(GameManager.depth)
	layout = _builder.build_glade(glade_data, rng)
	_is_arena_sealed = false
	_is_arena_cleared = false
	_clear_section()
	level.build(layout.grid)
	_contents = Node2D.new()
	_contents.name = "Contents"
	level.add_child(_contents)
	_spawn_gate()
	gate.open()
	_combat.setup(layout)
	for entry: Dictionary in layout.items:
		_spawn_item(entry, rng)
	for entry: Dictionary in layout.decor:
		var prop: Sprite2D = Sprite2D.new()
		prop.texture = glade_data.props[int(entry["prop"])]
		# The bottom of the picture stands on the bottom of its cell.
		prop.offset = Vector2(0.0, 8.0 - prop.texture.get_height() * 0.5)
		prop.position = level.to_local(level.cell_center(entry["cell"]))
		_contents.add_child(prop)
	_place_merchant_sign()
	_place_essence_spring()
	player.teleport(level.cell_center(layout.entrance))
	if dragon != null:
		dragon.snap_to_player()
	Telemetry.begin_glade(GameManager.depth)
	if _bot != null:
		for child: Node in _contents.get_children():
			if child is Merchant:
				_trade_as_bot(child as Merchant)
	hud.show_glade(GameManager.depth)
	hud.show_banner("A quiet glade")
	Sound.play_music(section_music())


## The glade's sign beside the merchant, on floor (stage 42).
func _place_merchant_sign() -> void:
	if glade_data.merchant_sign == null:
		return
	for entry: Dictionary in layout.items:
		if entry["id"] != SectionLayout.ITEM_MERCHANT:
			continue
		var cell: Vector2i = entry["cell"] + glade_data.merchant_sign_offset
		if not level.grid.is_floor(cell):
			return
		var sign_post: Sprite2D = Sprite2D.new()
		sign_post.name = "MerchantSign"
		sign_post.texture = glade_data.merchant_sign
		sign_post.offset = Vector2(0.0, 8.0 - sign_post.texture.get_height() * 0.5)
		sign_post.position = level.to_local(level.cell_center(cell))
		_contents.add_child(sign_post)
		return


## With the dragon: the spring of the elements on the glade (stage 63), on a free floor
## cell on the other side of the middle from the merchant. Draws nothing from the glade's
## random stream.
func _place_essence_spring() -> void:
	essence_spring = null
	if dragon == null:
		return
	var middle: Vector2i = layout.room_rects[0].get_center()
	var cells: Array[Vector2i] = level.free_floor_cells_near(level.cell_center(middle + glade_data.spring_offset), 1)
	if cells.is_empty():
		return
	essence_spring = EssenceSpring.new()
	essence_spring.name = "EssenceSpring"
	essence_spring.config = dragon_config
	essence_spring.position = level.to_local(level.cell_center(cells[0]))
	essence_spring.choice_requested.connect(_on_spring_used)
	_contents.add_child(essence_spring)
	if _bot != null:
		# Bots do not open screens: the dragon tops up the bar nearest to full.
		drink_from_spring(dragon.essence.config.elements[_bot_spring_element()])


## The element a bot takes at the spring: the fullest bar still short of full, so the
## next fusion comes sooner.
func _bot_spring_element() -> int:
	var essence: DragonEssence = dragon.essence
	var best: int = essence.emptiest_index()
	for i in essence.element_count():
		if essence.can_take(dragon_config.elements[i]) and essence.fills[i] > essence.fills[best]:
			best = i
	return best


func _on_spring_used(_spring: EssenceSpring) -> void:
	if _spring_choice == null:
		_spring_choice = CampChoiceScreen.new()
		_spring_choice.name = "SpringChoice"
		add_child(_spring_choice)
		_spring_choice.chosen.connect(func(element: Variant) -> void: drink_from_spring(StringName(element)))
	var options: Array[Dictionary] = []
	for i in dragon_config.elements.size():
		var element: StringName = dragon_config.elements[i]
		var spell_data: SpellData = dragon_config.spell_of(i)
		options.append({"text": "%s  %d%%  (+%d)" % [String(element).capitalize(), roundi(dragon.essence.fills[i] / dragon_config.max_fill * 100.0),
				roundi(dragon_config.spring_essence)], "icon": spell_data.icon if spell_data != null else null,
				"value": element, "disabled": not dragon.essence.can_take(element)})
	_spring_choice.open("The spring of the elements", options)


## The dragon drinks this element's essence; the spring dries up.
func drink_from_spring(element: StringName) -> void:
	if dragon == null or essence_spring == null or essence_spring.is_dry or not dragon.essence.can_take(element):
		return
	essence_spring.dry_up()
	dragon.collect(element, dragon_config.spring_essence)


func _make_player_state() -> PlayerState:
	var state: PlayerState = PlayerState.new()
	state.coins = GameManager.coins
	state.glade_purchases = Telemetry.last_glade_purchases.duplicate()
	state.glade_coins_spent = Telemetry.last_glade_spent
	state.section_index = GameManager.section_index
	state.depth = GameManager.depth
	state.hp_fraction = float(player.health.hp) / float(player.health.max_hp)
	state.weapon_count = player.get_weapon_slots().size()
	if player.spell_book != null:
		state.spells = player.spell_book.to_dictionary()
	if GameManager.config.meta_progression:
		state.perks = perk_tree.levels()
	if player.weapon != null:
		state.weapon_rarity = player.weapon.data.get_rarity().id
		state.weapon_multiplier = player.weapon.data.get_damage_multiplier()
	state.is_depth_end = GameManager.is_last_section_of_depth()
	state.rng = GameManager.make_director_rng(GameManager.section_index)
	state.skill = Telemetry.estimator.skill
	for record: Dictionary in Telemetry.history:
		state.results.append(float(record["p"]))
		state.phases.append(StringName(record["phase"]))
	state.recent_damage = Telemetry.recent_damage(RECENT_SECTIONS)
	if dragon != null:
		state.dragon_essence = dragon.essence.to_dictionary()
	if not Telemetry.history.is_empty():
		state.weapon_use = Telemetry.history[Telemetry.history.size() - 1]["weapon_use"]
	return state


func _clear_section() -> void:
	if _contents != null:
		_contents.queue_free()
		_contents = null
	# Arrows still in flight, fireballs and ice belong to the old section.
	for projectile: Node in get_tree().get_nodes_in_group(Arrow.GROUP):
		projectile.queue_free()
	if player != null and player.spell_book != null:
		player.spell_book.cancel_all()
	if dragon != null:
		dragon.cancel()


## Stage 60: the dragon companion beside the hero. With it the hero has no spells of
## their own (player_spells_enabled()): every element goes through the dragon.
func _make_dragon() -> void:
	if dragon_config == null:
		dragon_config = DEFAULT_DRAGON_CONFIG
		# The dragon chosen at the camp's nest (stage 63).
		if GameManager.config.meta_progression and Progress.takes_dragon():
			dragon_config = dragon_config.duplicate() as DragonConfig
			dragon_config.apply_look(Progress.dragon_look)
	dragon = Dragon.new()
	dragon.name = "Dragon"
	dragon.setup(player, dragon_config)
	add_child(dragon)
	if hud != null:
		hud.bind_dragon(dragon)
	Telemetry.track_dragon(dragon)


## True if the hero finds, buys and is offered spells: the spells are on and the dragon
## (which takes every element over) is not.
func player_spells_enabled() -> bool:
	return GameManager.config.spells_enabled and not GameManager.config.dragon_core


## Stage 60: a fallen enemy drops an orb of its element's essence for the dragon (its
## type's element, else its floor's; a boss's servants drop none by default).
func _drop_essence(enemy: Enemy) -> void:
	if dragon == null or enemy.data == null:
		return
	var amount: float = dragon_config.essence_for(enemy.data, enemy.has_meta(SUMMONED_META))
	if amount <= 0.0:
		return
	var style: StringName = level.theme.style_id if GameManager.config.floor_styles and level.theme != null else &""
	# A plain node (no physics body), so it can be added inside a physics callback.
	EssenceOrb.spawn(_contents, enemy.global_position, dragon_config.element_for(enemy.data.id, style), amount, dragon_config)


func _spawn_gate() -> void:
	gate = GATE_SCENE.instantiate() as Gate
	# The boss portal rises from the floor once the boss is beaten (not on the glade,
	# which comes right after the arena while `plan` is still the arena's).
	gate.rises = not _in_glade and plan != null and plan.is_boss
	# The portal is two cells wide: it stands between the exit cell and the one to its right.
	gate.position = level.to_local(level.cell_center(layout.exit) + Vector2(level.theme.tile_size * 0.5, 0.0))
	gate.entered.connect(_on_gate_entered)
	_contents.add_child(gate)


func _spawn_items() -> void:
	for entry: Dictionary in layout.items:
		# The secret room's things appear when it opens.
		if not entry.get("secret", false):
			_spawn_item(entry)


## shop_rng: where a merchant's stock comes from (default: the section's shop stream).
func _spawn_item(entry: Dictionary, shop_rng: RandomNumberGenerator = null) -> void:
	var item: Node2D = (ITEM_SCENES[entry["id"]] as PackedScene).instantiate() as Node2D
	item.position = level.to_local(level.cell_center(entry["cell"]))
	var chest: Chest = item as Chest
	if chest != null:
		# Loot is decided now, in spawn order, so the same seed gives the same chests.
		chest.loot_weapon = _roll_chest_weapon()
		chest.loot_coins = _loot_rng.randi_range(chest_coins_min, chest_coins_max)
		if GameManager.config.full_game_tuning:
			chest.loot_coins = tuned_coins(chest.loot_coins, tuned_chest_coin_scale)
			chest.lock_check = _enemies_chasing_near
			chest.locked_touch.connect(func(_chest: Chest) -> void: hud.show_banner("Enemies nearby"))
		if player_spells_enabled() and _loot_rng.randf() < _chest_spell_chance(entry):
			chest.loot_spell = _run_spells.pick(_loot_rng)
		chest.opened.connect(_on_chest_opened)
	var shrine: Shrine = item as Shrine
	if shrine != null:
		shrine.activated.connect(_on_shrine_activated)
	var merchant: Merchant = item as Merchant
	if merchant != null:
		merchant.wandering = entry.get("secret", false)
		var stock_rng: RandomNumberGenerator = shop_rng if shop_rng != null else GameManager.make_shop_rng(GameManager.section_index)
		merchant.offers = ShopStock.make_offers(shop_data, GameManager.depth, stock_rng,
				chest_weapons, current_rarity_table() if GameManager.config.rarity_enabled else null,
				_run_spells if player_spells_enabled() else null, player.spell_book, merchant.wandering,
				get_shop_fusions(), get_shop_goods(), current_level_table())
		_check_goods(merchant.offers)
		merchant.shop_requested.connect(_on_shop_requested)
	_contents.add_child(item)


## Chance of a spell scroll in this chest. With the glade, spells are bought: only a
## secret room's chest holds one, now and then, as a reward for finding it.
func _chest_spell_chance(entry: Dictionary) -> float:
	if not GameManager.config.merchant_glade:
		return chest_spell_chance
	return secret_chest_spell_chance if entry.get("secret", false) else 0.0


## Obstacles on cover cells that break under melee blows (ExperimentConfig.breakable_cover,
## stage 47); plain gravestones stay.
func _spawn_breakable_cover() -> void:
	if not GameManager.config.breakable_cover:
		return
	var tile: float = float(level.theme.tile_size)
	for obstacle: Dictionary in level.obstacles():
		var cells: Array[Vector2i] = obstacle["cells"]
		var rect: Rect2 = Rect2(level.to_global(Vector2(cells[0]) * tile), Vector2(tile * cells.size(), tile))
		var cover: BreakableCover = BreakableCover.new()
		cover.setup(cells, rect, level.theme.cover_piece_hp)
		cover.broken.connect(_on_cover_broken)
		_contents.add_child(cover)


## The floor style's own traps (stage 48: the fungal puffballs; stage 49: the sand temple's quicksand; stage 54: the
## falling stones of the ruins), placed after the section is built from its own random stream
## (GameManager.make_hazard_rng); the stones are drawn last, so the other traps stay where they were.
func _spawn_floor_traps() -> void:
	if level.theme == null:
		return
	var rng: RandomNumberGenerator = GameManager.make_hazard_rng(GameManager.section_index)
	var trap: SporeTrapData = level.theme.floor_trap
	if trap != null:
		for cell: Vector2i in SporePuff.pick_cells(layout, trap, rng):
			SporePuff.spawn(_contents, level.cell_center(cell), trap)
	var sand: QuicksandData = level.theme.quicksand
	if sand != null:
		for rect: Rect2i in Quicksand.pick_patches(layout, sand, rng):
			Quicksand.spawn(_contents, level, Quicksand.rect_cells(rect), sand)
	var stones: FallingStoneData = level.theme.falling_stones
	if stones != null and GameManager.config.falling_stones:
		for cell: Vector2i in FallingStone.pick_cells(layout, stones, rng):
			FallingStone.spawn(_contents, level.cell_center(cell), stones)


## Coins of a chest in the full game: times scale and growing with the depth (no
## random numbers drawn), at least one.
func tuned_coins(amount: int, scale: float) -> int:
	return maxi(1, roundi(amount * scale * (1.0 + tuned_coin_growth_per_depth * GameManager.depth)))


func _on_cover_broken(cover: BreakableCover) -> void:
	# Deferred: the blow comes in the middle of the weapon's physics query.
	level.set_cells.call_deferred(cover.cells, LevelGrid.Cell.FLOOR)


## The cracked wall in front of the secret room, if the section has one.
func _spawn_secret() -> void:
	if layout.secret.is_empty():
		return
	var wall: BreakableWall = BreakableWall.new()
	wall.setup(layout.secret["crack"], layout.secret["front"])
	# The level's tiles show the crack when its theme has them.
	wall.draw_crack = not level.draws_cracks()
	wall.position = level.to_local(level.cell_center(layout.secret["crack"]))
	wall.broken.connect(_on_secret_wall_broken)
	_contents.add_child(wall)
	_secret_wall = wall
	# Full game: a secret in a combat room (or the arena) waits until the fight is over.
	if GameManager.config.full_game_tuning and _is_fight_room(int(layout.secret.get("room", -1))):
		wall.health.make_invulnerable(INF)
	# A rune key from the merchant opens the next hidden room by itself.
	if _rune_keys > 0:
		_rune_keys -= 1
		_break_with_key.call_deferred(wall)


func _break_with_key(wall: BreakableWall) -> void:
	if not is_instance_valid(wall):
		return
	var key: DamageInfo = DamageInfo.new(wall.health.hp, null, &"rune_key")
	key.ignores_invulnerability = true
	wall.health.take_damage(key)
	hud.show_banner("The rune key opens a hidden room")


## True if the room locks for a fight: a combat room of this section or the arena.
func _is_fight_room(room_index: int) -> bool:
	if room_index < 0:
		return false
	return room_index == layout.arena_room or _combat.get_room(room_index) != null


## The fight of a room is over: its secret wall can break now (and an opened secret
## room is open again).
func _unlock_secret_wall(room_index: int) -> void:
	if is_instance_valid(_secret_wall) and int(layout.secret.get("room", -1)) == room_index:
		_secret_wall.health.end_invulnerability()
	_close_secret_during_fight(room_index, false)


## A secret room already open (a rune key opened it) in a room whose doors seal: its
## hole is walled up like the doors, so the fight has no way out, and opens with them.
func _close_secret_during_fight(room_index: int, sealed: bool) -> void:
	if _secret_open and int(layout.secret.get("room", -1)) == room_index:
		var crack: Array[Vector2i] = [layout.secret["crack"]]
		level.set_cells(crack, LevelGrid.Cell.WALL if sealed else LevelGrid.Cell.FLOOR)


## True if an enemy chasing the player stands within chest_lock_radius of this point.
func _enemies_chasing_near(at: Vector2) -> bool:
	for enemy: Enemy in get_enemies():
		if enemy.is_dormant or enemy.state == Enemy.State.IDLE:
			continue
		if enemy.global_position.distance_to(at) <= chest_lock_radius:
			return true
	return false


func _on_secret_wall_broken(_wall: BreakableWall) -> void:
	Telemetry.record_secret_found()
	Sound.play(&"secret_wall_break")
	hud.show_banner("A hidden room!")
	# Deferred: the hit comes in the middle of the sword's physics query.
	_open_secret.call_deferred()


## The crack and the room become floor (drawn with the room's theme), then its things
## appear, and light falls in through a hole in the ceiling.
func _open_secret() -> void:
	var room: Rect2i = layout.secret["rect"]
	var cells: Array[Vector2i] = [layout.secret["crack"]]
	for y in range(room.position.y, room.end.y):
		for x in range(room.position.x, room.end.x):
			cells.append(Vector2i(x, y))
	level.grid.cracked.erase(layout.secret["crack"])
	# Its theme shows from now on (the cells below are drawn again).
	for region: Dictionary in level.grid.theme_regions:
		region["hidden"] = false
	# A patch of light from above in the middle of the room.
	var middle: Vector2i = room.position + room.size / 2
	for cell: Vector2i in [middle, middle + Vector2i.LEFT, middle + Vector2i.UP, middle + Vector2i(-1, -1)]:
		if room.has_point(cell):
			level.grid.sunlit[cell] = true
	level.set_cells(cells, LevelGrid.Cell.FLOOR)
	_secret_open = true
	for entry: Dictionary in layout.items:
		if entry.get("secret", false):
			_spawn_item(entry)
	var light: LightShaft = LightShaft.new()
	light.position = level.to_local((level.cell_center(room.position) + level.cell_center(room.end - Vector2i.ONE)) * 0.5)
	_contents.add_child(light)


## The goods merchants sell (stage 42), empty when the series has none. The whetstone
## needs weapon levels (ExperimentConfig.arsenal).
func get_shop_goods() -> Array[StringName]:
	var goods: Array[StringName] = []
	if not GameManager.config.shop_goods:
		return goods
	for good: StringName in shop_data.goods:
		if good != &"whetstone" or GameManager.config.arsenal:
			goods.append(good)
	if dragon != null:
		goods.append(&"essence")
	return goods


## The whetstone is off while the weapon in hand is at its top level. The essence vial
## holds the element whose bar is the emptiest as the goods are laid out.
func _check_goods(offers: Array[ShopOffer]) -> void:
	for offer: ShopOffer in offers:
		if offer.kind == ShopOffer.Kind.GOODS and offer.goods == &"whetstone":
			offer.goods_check = func() -> bool: return player.weapon != null and not player.weapon.data.is_max_level()
		elif offer.kind == ShopOffer.Kind.GOODS and offer.goods == &"essence":
			var element: StringName = dragon_config.elements[maxi(dragon.essence.emptiest_index(), 0)]
			offer.goods_element = element
			offer.goods_amount = roundi(dragon_config.vial_essence)
			offer.goods_check = func() -> bool: return dragon.essence.can_take(element)


## What a good does when bought.
func _use_goods(offer: ShopOffer) -> void:
	match offer.goods:
		&"whetstone":
			player.raise_active_weapon_level()
		&"elixir":
			player.health.max_hp += offer.goods_amount
			player.health.heal(offer.goods_amount)
		&"charm":
			_bought_chest_luck += 1
		&"rune_key":
			_rune_keys += 1
		&"essence":
			dragon.collect(offer.goods_element, offer.goods_amount)
		&"dice":
			# New goods from the same merchant, drawn from this section's loot stream.
			var merchant: Merchant = shop_screen.merchant
			var rng: RandomNumberGenerator = RandomNumberGenerator.new()
			rng.seed = _loot_rng.randi()
			merchant.offers = ShopStock.make_offers(shop_data, GameManager.depth, rng, chest_weapons,
					current_rarity_table() if GameManager.config.rarity_enabled else null,
					_run_spells if player_spells_enabled() else null, player.spell_book, merchant.wandering,
					get_shop_fusions(), get_shop_goods(), current_level_table())
			_check_goods(merchant.offers)


## The fusion table merchants use, or null when the series has no merging.
func get_shop_fusions() -> FusionTable:
	if player_spells_enabled() and GameManager.config.spell_fusion:
		return fusion_table
	return null


## A bot does not open the shop, which would pause its run: it buys as it arrives on the
## glade (_trade_as_bot).
func _on_shop_requested(merchant: Merchant) -> void:
	if _bot != null or shop_screen.is_open():
		return
	shop_screen.open(merchant, GameManager.coins, player.spell_book)


func _on_shop_bought(offer: ShopOffer) -> void:
	if offer.sold or not offer.is_available(player.spell_book) or offer.price > GameManager.coins:
		Sound.play(&"shop_denied")
		return
	if offer.kind == ShopOffer.Kind.SPELL and player.spell_book.check_learn(offer.spell) == SpellBook.LearnResult.SLOTS_FULL:
		# Which spell to forget: the shop steps aside for the choice screen.
		_swap_offer = offer
		_swap_merchant = shop_screen.merchant
		shop_screen.close()
		spell_choice.open_replace(offer.spell, player.spell_book)
		return
	if not GameManager.spend_coins(offer.price):
		return
	_hand_over(offer, shop_screen.merchant)
	Sound.play(&"shop_buy")
	shop_screen.refresh(GameManager.coins)


## The bot's shopping on the glade (stage 65): everything it wants and can pay for.
func _trade_as_bot(merchant: Merchant) -> void:
	for _i in merchant.offers.size():
		var offer: ShopOffer = BotTrader.choose(merchant.offers, GameManager.coins, player, _bot)
		if offer == null or not GameManager.spend_coins(offer.price):
			return
		if offer.kind == ShopOffer.Kind.WEAPON:
			# Straight into its hands: it does not come back for what lies on the floor.
			offer.sold = true
			player.pick_up_weapon(offer.weapon)
			Telemetry.record_purchase(offer.get_id(), offer.price)
		else:
			_hand_over(offer, merchant)


## Gives what was paid for and logs it.
func _hand_over(offer: ShopOffer, merchant: Merchant) -> void:
	offer.sold = true
	match offer.kind:
		ShopOffer.Kind.HEAL:
			player.health.heal(offer.heal_amount)
		ShopOffer.Kind.WEAPON:
			var weapon_pickup: WeaponPickup = WEAPON_PICKUP_SCENE.instantiate() as WeaponPickup
			weapon_pickup.weapon_data = offer.weapon
			var cell: Vector2i = _cell_away_from(merchant.global_position, BOUGHT_WEAPON_DISTANCE)
			weapon_pickup.position = level.to_local(level.cell_center(cell))
			_contents.add_child(weapon_pickup)
		ShopOffer.Kind.SPELL, ShopOffer.Kind.SPELL_LEVEL:
			player.spell_book.learn(offer.spell)
		ShopOffer.Kind.FUSION:
			_merge_pending = player.spell_book.fuse(offer.recipe) or _merge_pending
		ShopOffer.Kind.GOODS:
			_use_goods(offer)
	Telemetry.record_purchase(offer.get_id(), offer.price)


## A free floor cell near a spot but at least min_cells from it (a bought weapon lands
## clear of the merchant, so talking to him stays easy); the player's cell if none.
func _cell_away_from(spot: Vector2, min_cells: int) -> Vector2i:
	var center: Vector2i = level.cell_at(spot)
	for cell: Vector2i in level.free_floor_cells_near(spot, 24):
		if maxi(absi(cell.x - center.x), absi(cell.y - center.y)) >= min_cells:
			return cell
	return level.cell_at(player.global_position)


## After a merge the flash plays on the player once the game runs again.
func _on_shop_closed() -> void:
	if not _merge_pending:
		return
	_merge_pending = false
	Sound.play(&"spell_fusion")
	EffectSprite.spawn(_contents if _contents != null else self, player.global_position, MERGE_FRAMES, MERGE_ANIMATION)


## Spawns the first wave; later waves (arena only) wait in _pending_waves.
func _spawn_enemies() -> void:
	_enemies_left = 0
	_servants.clear()
	_pending_waves.clear()
	_boss_escort.clear()
	_gate_held = false
	_secret_open = false
	for _wave in range(1, layout.wave_count()):
		_pending_waves.append([])
	var escort_waits: bool = GameManager.config.boss_escort_on_seal and plan.is_boss and is_arena()
	for entry: Dictionary in layout.enemies:
		# Enemies of a combat room wait until the player walks in.
		if _combat.owns(entry):
			continue
		if int(entry["wave"]) == 0:
			if escort_waits and not _director.catalog.get_by_id(entry["id"]).is_boss:
				_boss_escort.append(entry)
			else:
				_spawn_enemy(entry)
		else:
			_pending_waves[int(entry["wave"]) - 1].append(entry)


func _spawn_enemy(entry: Dictionary) -> void:
	if not level.grid.is_floor(entry["cell"]):
		# Never inside a wall (e.g. a doorway the arena has sealed).
		entry = entry.duplicate()
		entry["cell"] = level.nearest_floor_cell(entry["cell"])
	var enemy_data: EnemyData = _director.catalog.get_by_id(entry["id"])
	var cell: Vector2i = entry["cell"]
	var sleeps: bool = enemy_data.is_boss and layout.arena_room >= 0
	if sleeps:
		# The boss waits in the middle of its arena, clear of the walls.
		cell = level.nearest_floor_cell(layout.room_rects[layout.arena_room].get_center())
	var enemy: Enemy = _create_enemy(enemy_data, cell)
	if sleeps:
		# Asleep until the doors seal: it cannot be lured out or hurt from the doorway.
		enemy.make_dormant()
	var guardian: Guardian = enemy as Guardian
	if guardian != null:
		guardian.summon_requested.connect(_on_summon_requested)
		guardian.phase_changed.connect(_on_boss_phase_changed.bind(guardian))
	_contents.add_child(enemy)


## An enemy of this type on this cell, scaled for the depth, counted as alive.
func _create_enemy(enemy_data: EnemyData, cell: Vector2i) -> Enemy:
	var scene: PackedScene = enemy_data.scene if enemy_data.scene != null else ENEMY_SCENE
	var enemy: Enemy = scene.instantiate() as Enemy
	enemy.data = enemy_data
	# Deeper ruins, tougher enemies.
	enemy.hp_multiplier = _director.catalog.hp_multiplier(GameManager.depth, _director.settings.depth_pressure)
	enemy.damage_multiplier = _director.catalog.damage_multiplier(GameManager.depth, _director.settings.depth_pressure)
	enemy.position = level.to_local(level.cell_center(cell))
	enemy.set_meta(SPAWN_CELL_META, cell)
	if enemy_data.is_elite and GameManager.config.elite_traits:
		EliteTrait.give(enemy, elite_trait_pool.pick(GameManager.make_trait_rng(GameManager.section_index, cell)))
	enemy.defeated.connect(_on_enemy_defeated)
	_enemies_left += 1
	return enemy


func _on_enemy_defeated(enemy: Enemy) -> void:
	GameManager.add_kill()
	if run_boons != null:
		run_boons.on_enemy_killed()
	_drop_shards(enemy)
	_drop_essence(enemy)
	if enemy.has_meta(SUMMONED_META):
		_servants.erase(enemy)
	else:
		Telemetry.record_kill()
	_enemies_left -= 1
	if enemy is Guardian:
		_on_boss_defeated(enemy)
	if _is_arena_sealed and _enemies_left <= 0:
		_advance_arena()


## The camp's permanent skills at the start of a run (progress between runs on): more
## health, weapon damage, speed, healing, coins, the coin magnet and armour. Before the
## weapons are made, so they take the damage bonus.
func _apply_perks() -> void:
	if not GameManager.config.meta_progression:
		return
	player.health.max_hp += roundi(perk_tree.total(PerkData.Effect.MAX_HP))
	player.health.reset()
	player.health.damage_taken_multiplier = maxf(0.0, 1.0 - perk_tree.total(PerkData.Effect.ARMOR))
	player.damage_bonus = 1.0 + perk_tree.total(PerkData.Effect.DAMAGE)
	player.move_speed *= 1.0 + perk_tree.total(PerkData.Effect.MOVE_SPEED)
	player.heal_multiplier = 1.0 + perk_tree.total(PerkData.Effect.HEALING)
	player.coin_magnet_radius = perk_tree.total(PerkData.Effect.COIN_MAGNET)
	player.skill_cooldown_multiplier = maxf(0.0, 1.0 - perk_tree.total(PerkData.Effect.SKILL_COOLDOWN))
	GameManager.add_coins(roundi(perk_tree.total(PerkData.Effect.START_COINS)))
	player.spell_book.set_slot_count(SpellBook.SLOT_COUNT + roundi(perk_tree.total(PerkData.Effect.SPELL_SLOT)))


## Depths a chest's weapon rarity is rolled ahead (permanent skill), 0 without it.
func _chest_luck() -> int:
	var luck: int = _bought_chest_luck
	if GameManager.config.meta_progression:
		luck += roundi(perk_tree.total(PerkData.Effect.CHEST_LUCK))
	return luck


## Ruin shards from elite enemies, the golem and the boss (progress between runs on).
## A fixed number per type, so nothing is drawn from the random streams.
func _drop_shards(enemy: Enemy) -> void:
	if not GameManager.config.meta_progression or enemy.data == null or enemy.data.shard_drop <= 0:
		return
	for i in enemy.data.shard_drop:
		var shard: Shard = SHARD_SCENE.instantiate() as Shard
		var spread: Vector2 = Vector2.RIGHT.rotated(TAU * i / enemy.data.shard_drop) * (6.0 if enemy.data.shard_drop > 1 else 0.0)
		shard.position = _contents.to_local(enemy.global_position) + spread
		_contents.add_child.call_deferred(shard)


## The boss calls servants next to itself, while fewer than its limit are alive.
func _on_summon_requested(guardian: Guardian, count: int) -> void:
	var stats: GuardianData = guardian.data as GuardianData
	var servant: EnemyData = _director.catalog.get_by_id(stats.summon_id)
	if servant == null:
		return
	var wanted: int = mini(count, stats.summon_max_alive - _servants.size())
	if wanted <= 0:
		return
	for cell: Vector2i in level.free_floor_cells_near(guardian.global_position, wanted):
		var summoned: Enemy = _create_enemy(servant, cell)
		summoned.set_meta(SUMMONED_META, true)
		_servants.append(summoned)
		# Deferred: the request may come from inside a physics callback.
		_contents.add_child.call_deferred(summoned)


func _on_boss_phase_changed(_phase: int, boss: Guardian) -> void:
	hud.show_banner("%s calls its servants!" % _boss_name(boss))


## The boss's name for banners ("Ruins Warden", "Tide Warden"...).
func _boss_name(boss: Node) -> String:
	var enemy: Enemy = boss as Enemy
	return enemy.data.display_name if enemy != null and enemy.data != null else "The Warden"


## The servants crumble with the boss; the player may choose a spell as a reward.
func _on_boss_defeated(boss: Node2D) -> void:
	_bosses_defeated += 1
	if GameManager.config.meta_progression and Progress.hatch_dragon():
		hud.show_banner("Something hatched in the camp")
	if GameManager.config.boss_chest:
		spawn_boss_chest(boss.global_position)
	for servant: Enemy in _servants:
		servant.defeated.disconnect(_on_enemy_defeated)
		_enemies_left -= 1
		if servant.is_inside_tree():
			servant.queue_free()
		else:
			# Called this very frame and not added yet: gone as soon as it is.
			servant.tree_entered.connect(servant.queue_free)
	_servants.clear()
	hud.hide_boss()
	# Weapons no longer grow with a boss (after stage 49): chests and merchants sell
	# them at their level.
	hud.show_banner("%s has fallen" % _boss_name(boss))
	# With the glade, spells are bought from its merchant instead.
	if _bot == null and player_spells_enabled() and not GameManager.config.merchant_glade:
		spell_choice.open_offers.call_deferred(_run_spells.offer(shrine_offer_count, _loot_rng), player.spell_book)
	if GameManager.config.boss_rewards:
		_offer_boss_rewards()


## The boss's rewards (stage 55, step 3c): the player chooses one on the screen, a bot
## takes one by itself.
func _offer_boss_rewards() -> void:
	var pool: BossRewardPool = boon_reward_pool if run_boons != null else boss_reward_pool
	var offers: Array[BossRewardData] = pool.offer(GameManager.rng) if pool != null else []
	if offers.is_empty():
		return
	if _bot != null:
		apply_boss_reward(_bot.choose_boss_reward(offers))
	else:
		# Deferred: the boss falls in the middle of a physics callback.
		boss_reward_choice.open.call_deferred(offers)


## Gives a boss's reward for the rest of the run and logs it. Rewards of a kind add up;
## with the camp's skills they multiply.
func apply_boss_reward(reward: BossRewardData) -> void:
	if reward == null:
		return
	match reward.kind:
		BossRewardData.Kind.SPELL_DAMAGE:
			_reward_spell_power += reward.amount
			_update_spell_power()
		BossRewardData.Kind.WEAPON_DAMAGE:
			_reward_weapon_damage += reward.amount
			var perk: float = perk_tree.total(PerkData.Effect.DAMAGE) if GameManager.config.meta_progression and perk_tree != null else 0.0
			player.set_damage_bonus((1.0 + perk) * (1.0 + _reward_weapon_damage))
		BossRewardData.Kind.MAX_HP:
			player.health.max_hp += roundi(reward.amount)
			player.health.heal(roundi(reward.amount))
		_:
			if run_boons != null:
				run_boons.take(reward)
	Telemetry.record_boss_reward(String(reward.id))
	hud.show_banner(reward.title)


## The player used a shrine: choose one of a few random spells. Bots do not use
## spells, and the screen would pause their run, so a bot gets nothing.
func _on_shrine_activated(_shrine: Shrine) -> void:
	# With the dragon the hero learns no spells (stage 60).
	if _bot != null or not player_spells_enabled():
		return
	spell_choice.open_offers(_run_spells.offer(shrine_offer_count, _loot_rng), player.spell_book)


## A scroll was taken with both spell slots full: ask which spell to forget.
func _on_scroll_slots_full(scroll: SpellPickup) -> void:
	if _bot != null:
		return
	_pending_scroll = scroll
	spell_choice.open_replace(scroll.spell_data, player.spell_book)


## The scroll is used up once its spell is learned; kept if the player changed their mind.
## A spell from the shop is paid once its slot was chosen, then the shop opens again.
func _on_spell_choice_closed(learned: SpellData) -> void:
	if _swap_offer != null:
		var offer: ShopOffer = _swap_offer
		var merchant: Merchant = _swap_merchant
		_swap_offer = null
		_swap_merchant = null
		if learned == offer.spell and GameManager.spend_coins(offer.price):
			offer.sold = true
			Telemetry.record_purchase(offer.get_id(), offer.price)
		if is_instance_valid(merchant):
			shop_screen.open(merchant, GameManager.coins, player.spell_book)
		return
	if learned != null and is_instance_valid(_pending_scroll) and _pending_scroll.spell_data == learned:
		_pending_scroll.queue_free()
	_pending_scroll = null


## The player's spell power for the current depth (spell_base_power times the enemies'
## health growth there, or only spell_depth_share of it with earned_spell_power), times
## the camp's "Elemental might" (stage 55, step 3b) and the boss rewards (step 3c).
func _update_spell_power() -> void:
	var growth: float = _director.catalog.hp_multiplier(GameManager.depth, _director.settings.depth_pressure) - 1.0
	if GameManager.config.earned_spell_power:
		growth *= spell_depth_share
	player.spell_power = spell_base_power * (1.0 + growth) * (1.0 + _perk_spell_power()) * (1.0 + _reward_spell_power)


## The camp's spell power bonus (0.2 = +20%), 0 without the progress between runs.
func _perk_spell_power() -> float:
	if not GameManager.config.meta_progression or perk_tree == null:
		return 0.0
	return perk_tree.total(PerkData.Effect.SPELL_POWER)


## A random weapon from the chest pool with a random rarity and level for the current
## depth (the chest luck rolls both ahead).
func _roll_chest_weapon() -> WeaponData:
	var base: WeaponData = chest_weapons.pick(_loot_rng)
	if base == null or not GameManager.config.rarity_enabled:
		return base
	var rarity: WeaponRarity = current_rarity_table().pick(GameManager.depth + _chest_luck(), _loot_rng)
	var weapon: WeaponData = base.with_rarity(rarity) if rarity != null else base
	return _with_found_level(weapon, GameManager.depth + _chest_luck())


## The weapon at a level rolled for this depth (after stage 49: weapons are found at
## their level instead of growing with every boss); unchanged without levels.
func _with_found_level(weapon: WeaponData, depth: int) -> WeaponData:
	var levels: WeaponLevelTable = current_level_table()
	if weapon == null or levels == null:
		return weapon
	var found: int = levels.pick(depth, _loot_rng)
	return weapon.with_level(found) if found > 1 else weapon


## The level table chests and merchants use, or null when the series has no weapon
## levels (ExperimentConfig.arsenal off).
func current_level_table() -> WeaponLevelTable:
	return weapon_level_table if GameManager.config.arsenal else null


## The rarity table chests and merchants use now: until the first boss falls
## (ExperimentConfig.boss_chest) the legendary chance is held at early_legendary_chance,
## so chest luck cannot bring legendaries to the first floors.
func current_rarity_table() -> RarityTable:
	var config: ExperimentConfig = GameManager.config
	if not config.boss_chest or not config.boss_enabled or _bosses_defeated > 0:
		return rarity_table
	if _early_rarity_table == null:
		_early_rarity_table = rarity_table.limited(&"legendary", early_legendary_chance)
	return _early_rarity_table


## The chest the fallen boss leaves (ExperimentConfig.boss_chest): on free floor next to
## where it fell, with a rare or legendary weapon and more coins. Returns the chest.
func spawn_boss_chest(at: Vector2) -> Chest:
	var cells: Array[Vector2i] = level.free_floor_cells_near(at, 12)
	var gate_cells: Array[Vector2i] = SectionBuilder.gate_footprint(layout.exit) if layout != null else []
	var spot: Vector2i = level.cell_at(at)
	for cell: Vector2i in cells:
		if not cell in gate_cells:
			spot = cell
			break
	var chest: Chest = BOSS_CHEST_SCENE.instantiate() as Chest
	chest.position = level.to_local(level.cell_center(spot))
	var base: WeaponData = chest_weapons.pick(_loot_rng)
	var rarity: WeaponRarity = boss_rarity_table.pick(0, _loot_rng) if GameManager.config.rarity_enabled else null
	chest.loot_weapon = _with_found_level(base.with_rarity(rarity) if base != null and rarity != null else base,
			GameManager.depth)
	chest.loot_coins = roundi(_loot_rng.randi_range(chest_coins_min, chest_coins_max) * boss_chest_coin_scale)
	if GameManager.config.full_game_tuning:
		chest.loot_coins = tuned_coins(chest.loot_coins, tuned_boss_chest_coin_scale)
	chest.collect_sound = boss_chest_sound
	chest.opened.connect(_on_chest_opened)
	# Deferred: the boss falls inside a physics callback.
	_contents.add_child.call_deferred(chest)
	return chest


## The weapon falls next to the opened chest (taken with the interact button), then
## the spell scroll if there is one, and the coins around them.
func _on_chest_opened(chest: Chest) -> void:
	var scrolls: int = 1 if chest.loot_spell != null else 0
	var cells: Array[Vector2i] = loot_cells(chest.global_position, chest.loot_coins + 1 + scrolls)
	if cells.is_empty():
		return
	if chest.loot_weapon != null:
		var weapon_pickup: WeaponPickup = WEAPON_PICKUP_SCENE.instantiate() as WeaponPickup
		weapon_pickup.weapon_data = chest.loot_weapon
		weapon_pickup.position = level.to_local(level.cell_center(cells[0]))
		_contents.add_child.call_deferred(weapon_pickup)
	var first_coin: int = 1
	if chest.loot_spell != null and cells.size() > 1:
		var scroll: SpellPickup = SPELL_PICKUP_SCENE.instantiate() as SpellPickup
		scroll.spell_data = chest.loot_spell
		scroll.position = level.to_local(level.cell_center(cells[1]))
		scroll.slots_full.connect(_on_scroll_slots_full)
		_contents.add_child.call_deferred(scroll)
		first_coin = 2
	for i in range(first_coin, cells.size()):
		var coin: Coin = COIN_SCENE.instantiate() as Coin
		coin.position = level.to_local(level.cell_center(cells[i]))
		# Deferred: adding areas while a physics callback runs is not allowed.
		_contents.add_child.call_deferred(coin)


## Free floor cells for a chest's loot, nearest first, but never on or next to a
## merchant: standing by both, the player gets the merchant's button and cannot take the
## weapon or the scroll (the secret room's merchant, after stage 55).
func loot_cells(at: Vector2, count: int) -> Array[Vector2i]:
	var merchants: Array[Vector2i] = []
	for child: Node in _contents.get_children():
		if child is Merchant:
			merchants.append(level.cell_at((child as Merchant).global_position))
	var cells: Array[Vector2i] = []
	for cell: Vector2i in level.free_floor_cells_near(at, count + LOOT_CELL_SPARE * merchants.size()):
		var by_merchant: bool = false
		for spot: Vector2i in merchants:
			if maxi(absi(cell.x - spot.x), absi(cell.y - spot.y)) <= 1:
				by_merchant = true
		if not by_merchant and cells.size() < count:
			cells.append(cell)
	return cells


func _is_player_inside_arena() -> bool:
	var room: Rect2i = layout.room_rects[layout.arena_room].grow(-ARENA_TRIGGER_DEPTH)
	return room.has_point(level.cell_at(player.global_position))


func _seal_arena() -> void:
	_is_arena_sealed = true
	level.set_cells(layout.arena_doors, LevelGrid.Cell.WALL)
	_close_secret_during_fight(layout.arena_room, true)
	_return_arena_strays(true)
	_stray_check_left = arena_stray_check_interval
	var boss: Guardian = _find_boss()
	if boss != null:
		boss.awaken()
		hud.show_boss(boss)
		hud.show_banner("%s awakens" % _boss_name(boss))
		Sound.play_music((boss.data as GuardianData).boss_music)
	else:
		hud.show_banner("The doors are sealed")
		Sound.play_music(&"combat")
	_send_boss_escort()
	if _enemies_left <= 0:
		_advance_arena()


## The boss's escort comes in as the doors seal: a spawn warning on each planned cell
## (moved away from the player like a combat room's wave), then the enemy. Each warning
## counts as alive, so the arena cannot open before they have come and died.
func _send_boss_escort() -> void:
	if _boss_escort.is_empty():
		return
	Sound.play(&"enemy_spawn")
	var used: Dictionary = {}
	for entry: Dictionary in _boss_escort:
		var cell: Vector2i = _combat.pick_spawn_cell(layout.room_rects[layout.arena_room], entry["cell"], used)
		used[cell] = true
		var marker: SpawnMarker = CombatRoomTracker.MARKER_SCENE.instantiate() as SpawnMarker
		marker.cell = cell
		marker.start(_combat.warning_time)
		marker.expired.connect(_on_escort_marker_expired.bind(entry))
		add_section_node(marker)
		_contents.move_child(marker, 0)
		marker.global_position = level.cell_center(cell)
		_enemies_left += 1
	_boss_escort.clear()


func _on_escort_marker_expired(marker: SpawnMarker, entry: Dictionary) -> void:
	_enemies_left -= 1
	var placed: Dictionary = entry.duplicate()
	placed["cell"] = marker.cell
	_spawn_enemy(placed)


## An arena enemy that chased the player out (or stands in a doorway) would be shut out
## for good: put it back where it started, inside the room. on_floor_too: also one that
## stands inside on something other than plain floor (only at the moment of sealing, so
## the later checks never move an enemy that is merely on spikes inside).
func _return_arena_strays(on_floor_too: bool) -> void:
	var inside: Rect2i = layout.room_rects[layout.arena_room].grow(-1)
	for enemy: Enemy in get_enemies():
		# A ghost passes walls and comes back by itself.
		if not on_floor_too and (enemy.state == Enemy.State.FALLING or enemy is Ghost):
			continue
		var cell: Vector2i = level.cell_at(enemy.global_position)
		if not inside.has_point(cell) or (on_floor_too and not level.grid.is_floor(cell)):
			enemy.global_position = level.cell_center(enemy.get_meta(SPAWN_CELL_META, layout.exit))


func _on_combat_room_sealed(room: CombatRoom) -> void:
	_close_secret_during_fight(room.index, true)
	hud.show_banner("The doors are sealed")
	Sound.play_music(&"combat")
	# No way out through an open portal in (or near) the room while the fight is on.
	if gate != null and gate.is_open:
		gate.close()
		_gate_held = true


func _on_combat_wave_started(_room: CombatRoom, wave: int) -> void:
	if wave > 0:
		hud.show_banner("Another wave!")
		Sound.play(&"enemy_spawn")


func _on_combat_room_cleared(room: CombatRoom) -> void:
	_unlock_secret_wall(room.index)
	hud.show_banner("The way is open")
	Sound.play_music(section_music())
	if _gate_held and not _combat.is_fighting():
		_gate_held = false
		gate.open()


func _find_boss() -> Guardian:
	for enemy: Enemy in get_enemies():
		if enemy is Guardian:
			return enemy as Guardian
	return null


## Next wave, or, when all waves are dead, open the doors and the gate.
func _advance_arena() -> void:
	# A wave without enemies (fewer spawns than waves) is skipped: nobody in it could die
	# and call this again, and the doors would never open.
	while not _pending_waves.is_empty() and _pending_waves[0].is_empty():
		_pending_waves.pop_front()
	if not _pending_waves.is_empty():
		var wave: Array = _pending_waves.pop_front()
		hud.show_banner("Another wave!")
		Sound.play(&"enemy_spawn")
		for entry: Dictionary in wave:
			_spawn_enemy.call_deferred(entry)
		return
	_is_arena_sealed = false
	_is_arena_cleared = true
	_unlock_secret_wall(layout.arena_room)
	level.set_cells(layout.arena_doors, LevelGrid.Cell.FLOOR)
	gate.open()
	Sound.play(&"gate_open")
	Sound.play_music(section_music())
	hud.show_banner("The way down is open")


func _on_gate_entered(_player: Player) -> void:
	if _is_changing_section or GameManager.is_run_over:
		return
	_is_changing_section = true
	player.set_controls_enabled(false)
	Sound.play(&"portal_enter")
	await hud.fade_out()
	if _in_glade:
		# Off the glade into the first section of the new depth (already counted).
		Telemetry.end_glade()
		_in_glade = false
		hud.show_section(GameManager.section_index, GameManager.depth)
		_start_section()
	else:
		var after_arena: bool = is_arena()
		Telemetry.end_section(false)
		section_finished.emit(plan, layout)
		if Playtest.is_block_over():
			# A playtest block ends at the first gate after its time: survey instead of a new section.
			Playtest.finish_block()
			return
		GameManager.advance_section()
		# Between depths: the merchant's glade.
		if after_arena and GameManager.config.merchant_glade:
			_start_glade()
		else:
			_start_section()
	await hud.fade_in()
	player.set_controls_enabled(true)
	_is_changing_section = false


func _on_player_died(_killing_blow: DamageInfo) -> void:
	Telemetry.end_section(true)
	Sound.play_music(&"death_jingle")
	if not death_screen_enabled or death_screen == null:
		return
	await get_tree().create_timer(GameManager.DEATH_SCREEN_DELAY).timeout
	if Playtest.is_block_over():
		Playtest.finish_block()
		return
	# In a playtest the block goes on with a new run; the way to the menu is hidden.
	death_screen.menu_enabled = not Playtest.is_active
	death_screen.show_summary(GameManager.get_run_summary())
