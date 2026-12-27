extends Node
## Progress kept between runs (stage 33), registered as the autoload "Progress": ruin
## shards (dropped by elite enemies, the golem and the boss, spent only in the camp),
## the permanent skills bought with them, and the spells unlocked for the runs. Saved
## to SAVE_PATH as JSON after every change.
## For testing the whole game, unlock_all (on in debug builds) makes every spell
## unlocked and every skill bought to its top; nothing is saved for it.
## Tests and simulations turn persist off, so runs never leak into each other.

## Shards changed (new total).
signal shards_changed(shards: int)
## A skill was bought or a spell unlocked.
signal progress_changed

const SAVE_PATH: String = "user://progress.json"
const SAVE_VERSION: int = 1
const NO_DRAGON: int = -1
## What a save of stage 63 with a hatched egg owns now: there both dragons came with it.
const HATCHED_DRAGONS: Array[int] = [0, 1]

## Ruin shards owned.
var shards: int = 0
## Shards picked up in the current run (shown on the death screen).
var run_shards: int = 0
## Permanent skills: {skill id: level}.
var perks: Dictionary = {}
## Spells unlocked for the runs, by id.
var unlocked_spells: Array[StringName] = []
## Skins bought at the camp's mirror (stage 56), by id, and the one worn (&"" = the
## hero's own look).
var owned_skins: Array[StringName] = []
var skin_id: StringName = &""
## The dragon companions bought at the camp's nest (stage 69), by look (an index of
## DragonConfig.looks), and the one that goes along (NO_DRAGON = the hero goes alone,
## with spells of their own).
var owned_dragons: Array[int] = []
var dragon_look: int = NO_DRAGON
## Everything unlocked and bought, for testing; default: on in debug builds.
var unlock_all: bool = OS.is_debug_build()
## Write changes to SAVE_PATH. Off in tests and simulations.
var persist: bool = true
## Where the save lives (tests point it elsewhere).
var save_path: String = SAVE_PATH


func _ready() -> void:
	load_progress()
	GameManager.run_started.connect(_on_run_started)


func add_shards(amount: int) -> void:
	if amount <= 0:
		return
	shards += amount
	run_shards += amount
	shards_changed.emit(shards)
	save_progress()


## Takes the shards if there are enough. Returns false (and takes nothing) if not.
func spend_shards(amount: int) -> bool:
	if amount < 0 or amount > shards:
		return false
	shards -= amount
	shards_changed.emit(shards)
	save_progress()
	return true


func is_spell_unlocked(spell_id: StringName) -> bool:
	return unlock_all or unlocked_spells.has(spell_id)


func unlock_spell(spell_id: StringName) -> void:
	if unlocked_spells.has(spell_id):
		return
	unlocked_spells.append(spell_id)
	progress_changed.emit()
	save_progress()


## True if the skin is free, bought, or everything is unlocked for testing.
func owns_skin(skin: SkinData) -> bool:
	return skin != null and (skin.price <= 0 or unlock_all or owned_skins.has(skin.id))


## Buys a skin with shards. False (nothing spent) if it is owned or there are too few.
func buy_skin(skin: SkinData) -> bool:
	if skin == null or owns_skin(skin) or not spend_shards(skin.price):
		return false
	owned_skins.append(skin.id)
	progress_changed.emit()
	save_progress()
	return true


func wear_skin(id: StringName) -> void:
	skin_id = id
	progress_changed.emit()
	save_progress()


## True once any dragon can be taken along (bought, or everything is unlocked).
func has_dragon() -> bool:
	return unlock_all or not owned_dragons.is_empty()


## True if the dragon of this look is bought, or everything is unlocked for testing.
func owns_dragon(look: int) -> bool:
	return look > NO_DRAGON and (unlock_all or owned_dragons.has(look))


## Buys a dragon with shards. False (nothing spent) if it is owned or there are too few.
func buy_dragon(look: int, price: int) -> bool:
	if look <= NO_DRAGON or owns_dragon(look) or not spend_shards(price):
		return false
	owned_dragons.append(look)
	progress_changed.emit()
	save_progress()
	return true


## Which dragon goes along on the next runs (NO_DRAGON = none).
func choose_dragon(look: int) -> void:
	dragon_look = maxi(look, NO_DRAGON)
	progress_changed.emit()
	save_progress()


## True when a dragon goes along on the next run.
func takes_dragon() -> bool:
	return owns_dragon(dragon_look)


## Level of a permanent skill; with unlock_all its top level (max_level).
func perk_level(perk_id: StringName, max_level: int = 1) -> int:
	if unlock_all:
		return max_level
	return int(perks.get(perk_id, 0))


func set_perk_level(perk_id: StringName, level: int) -> void:
	perks[perk_id] = level
	progress_changed.emit()
	save_progress()


## Forgets everything (a new save).
func reset() -> void:
	shards = 0
	run_shards = 0
	perks = {}
	unlocked_spells = []
	owned_skins = []
	skin_id = &""
	owned_dragons = []
	dragon_look = NO_DRAGON
	shards_changed.emit(shards)
	progress_changed.emit()
	save_progress()


func to_dictionary() -> Dictionary:
	var spells: Array[String] = []
	for spell_id: StringName in unlocked_spells:
		spells.append(String(spell_id))
	var perk_levels: Dictionary = {}
	for perk_id: Variant in perks:
		perk_levels[String(perk_id)] = int(perks[perk_id])
	var skins: Array[String] = []
	for owned: StringName in owned_skins:
		skins.append(String(owned))
	return {"version": SAVE_VERSION, "shards": shards, "perks": perk_levels, "spells": spells,
			"skins": skins, "skin": String(skin_id),
			"dragons": owned_dragons.duplicate(), "dragon_look": dragon_look}


func from_dictionary(data: Dictionary) -> void:
	shards = maxi(0, int(data.get("shards", 0)))
	perks = {}
	var perk_levels: Variant = data.get("perks", {})
	if perk_levels is Dictionary:
		for perk_id: Variant in perk_levels:
			perks[StringName(str(perk_id))] = int(perk_levels[perk_id])
	unlocked_spells = []
	var spells: Variant = data.get("spells", [])
	if spells is Array:
		for spell_id: Variant in spells:
			unlocked_spells.append(StringName(str(spell_id)))
	# Stage 56 (older saves have none).
	owned_skins = []
	var skins: Variant = data.get("skins", [])
	if skins is Array:
		for owned: Variant in skins:
			owned_skins.append(StringName(str(owned)))
	skin_id = StringName(str(data.get("skin", "")))
	# Stage 69; a save of stage 63 has "dragon_hatched" instead, older ones have neither.
	owned_dragons = []
	var dragons: Variant = data.get("dragons", [])
	if dragons is Array:
		for look: Variant in dragons:
			owned_dragons.append(int(look))
	if not data.has("dragons") and bool(data.get("dragon_hatched", false)):
		owned_dragons.assign(HATCHED_DRAGONS)
	dragon_look = maxi(int(data.get("dragon_look", NO_DRAGON)), NO_DRAGON)


func save_progress() -> void:
	if not persist:
		return
	var file: FileAccess = FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		push_warning("Progress: cannot write %s" % save_path)
		return
	file.store_string(JSON.stringify(to_dictionary(), "\t"))


func load_progress() -> void:
	if not FileAccess.file_exists(save_path):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if parsed is Dictionary:
		from_dictionary(parsed)
	else:
		push_warning("Progress: %s is not a valid save, starting over" % save_path)


func _on_run_started() -> void:
	run_shards = 0
