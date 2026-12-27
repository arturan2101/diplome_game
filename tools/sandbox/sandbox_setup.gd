class_name SandboxSetup
extends Resource
## What the proving ground (stage 59, Sandbox) starts with: chosen on its setup screen
## (SandboxSetupScreen), kept for the next visit and for a restart after death. Two
## weapons with rarity and level, the basic skill, up to three elements with levels
## (the pairs and the third tier too), the elements' power, an immortal hero, the
## enemies of the first room's waves and the boss of the second room.
## Only data and the lists to choose from, so it is tested without the scene.

const WEAPONS: Array[WeaponData] = [
	preload("res://combat/weapons/sword.tres"),
	preload("res://combat/weapons/bow.tres"),
	preload("res://combat/weapons/spear.tres"),
	preload("res://combat/weapons/daggers.tres"),
	preload("res://combat/weapons/crossbow.tres"),
	preload("res://combat/weapons/hammer.tres"),
	preload("res://combat/weapons/chakram.tres"),
]
const SKILLS: Array[SkillData] = [
	preload("res://combat/skills/dash.tres"),
	preload("res://combat/skills/block.tres"),
	preload("res://combat/skills/parry.tres"),
	preload("res://combat/skills/teleport.tres"),
	preload("res://combat/skills/shockwave.tres"),
]
const RARITIES: RarityTable = preload("res://combat/weapons/rarity_table.tres")
const SPELL_POOL: SpellPool = preload("res://combat/spells/spell_pool.tres")
const FUSIONS: FusionTable = preload("res://combat/spells/fusions.tres")
const CATALOG: EnemyCatalog = preload("res://actors/enemies/enemy_catalog.tres")
## Element slots (SpellBook.MAX_SLOTS) and weapon slots (Player.WEAPON_SLOT_COUNT).
const SPELL_SLOTS: int = 3
const WEAPON_SLOTS: int = 2
## Choices of the waves' size and of the elements' power.
const WAVE_SIZES: PackedInt32Array = [4, 6, 8, 12, 16]
const SPELL_POWERS: PackedFloat32Array = [1.0, 1.5, 2.0, 3.0, 5.0]
## The enemies ticked at first.
const DEFAULT_ENEMIES: Array[StringName] = [&"skeleton", &"archer", &"beetle", &"golem", &"ghost"]

## The last setup started, kept while the game runs (static: shared by every scene).
static var last: SandboxSetup = null

## Weapon per slot (null = empty; the first slot is never empty), with rarity and level.
@export var weapons: Array[WeaponData] = [WEAPONS[0], null]
@export var rarities: PackedInt32Array = [0, 0]
@export var weapon_levels: PackedInt32Array = [1, 1]
@export var skill: SkillData = SKILLS[0]
## Element per slot (null = empty) and its level (1-3).
@export var spells: Array[SpellData] = [null, null, null]
@export var spell_levels: PackedInt32Array = [1, 1, 1]
@export var spell_power: float = 1.0
@export var immortal: bool = true
## The dragon companion (stage 60): the hero gets no elements of their own (the chosen
## ones are ignored), the dragon breathes, enemies drop essence, and buttons set the bars.
@export var dragon: bool = false
## Which of DragonConfig.looks the dragon wears.
@export var dragon_look: int = 0
## Ids of the enemies the first room's waves are made of, and how many in a wave.
@export var enemy_ids: Array[StringName] = DEFAULT_ENEMIES.duplicate()
@export var wave_size: int = 8
@export var boss_id: StringName = &"guardian"


## The last setup, or a new default one.
static func current() -> SandboxSetup:
	if last == null:
		last = SandboxSetup.new()
	return last


## Every element: the four of the pool, then the pairs and the third tier of the
## fusion table, each once.
static func spell_choices() -> Array[SpellData]:
	var found: Array[SpellData] = []
	for spell_data: SpellData in SPELL_POOL.spells:
		if spell_data != null and not found.has(spell_data):
			found.append(spell_data)
	for recipe: FusionRecipe in FUSIONS.recipes:
		if recipe.result != null and not found.has(recipe.result):
			found.append(recipe.result)
	return found


## The enemies a wave can hold: everyone but the bosses and what only a boss calls.
static func enemy_choices() -> Array[EnemyData]:
	var found: Array[EnemyData] = []
	for enemy_data: EnemyData in CATALOG.enemies:
		if not enemy_data.is_boss and not enemy_data.summon_only:
			found.append(enemy_data)
	return found


static func boss_choices() -> Array[EnemyData]:
	var found: Array[EnemyData] = []
	for enemy_data: EnemyData in CATALOG.enemies:
		if enemy_data.is_boss:
			found.append(enemy_data)
	return found


static func enemy_data(id: StringName) -> EnemyData:
	return CATALOG.get_by_id(id)


## The weapon of a slot with its rarity and level, or null.
func weapon_at(slot: int) -> WeaponData:
	var base: WeaponData = weapons[slot] if slot < weapons.size() else null
	if base == null:
		return null
	var rarity_index: int = clampi(rarities[slot] if slot < rarities.size() else 0, 0, RARITIES.rarities.size() - 1)
	var made: WeaponData = base.with_rarity(RARITIES.rarities[rarity_index]) if not RARITIES.rarities.is_empty() else base
	return made.with_level(weapon_levels[slot] if slot < weapon_levels.size() else 1)


## Gives the player everything chosen: weapons, skill, three element slots with the
## elements at their levels, their power, critical hits (as with the arsenal), and an
## immortal hero keeps 1 hit point at least.
func equip(player: Player) -> void:
	player.critical_hits = true
	for slot in WEAPON_SLOTS:
		var weapon_data: WeaponData = weapon_at(slot)
		if weapon_data != null:
			player.add_weapon(weapon_data)
	player.set_skill(skill)
	player.spell_book.set_slot_count(SPELL_SLOTS)
	# With the dragon the hero has no elements of their own (as in a run with dragon_core).
	for slot in (mini(SPELL_SLOTS, spells.size()) if not dragon else 0):
		var spell_data: SpellData = spells[slot]
		if spell_data == null or player.spell_book.level_of(spell_data.id) > 0:
			continue
		player.spell_book.replace(slot, spell_data)
		for _level in range(1, clampi(spell_levels[slot], 1, SpellData.MAX_LEVEL)):
			player.spell_book.learn(spell_data)
	player.spell_power = spell_power
	player.health.min_hp = 1 if immortal else 0
