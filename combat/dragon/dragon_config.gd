class_name DragonConfig
extends Resource
## Every number of the dragon companion (stage 60, ExperimentConfig.dragon_core), so the
## balance is tuned in combat/dragon/dragon_config.tres without touching code. The
## dragon has four essence bars, one per element of the game (fire, water, air, earth),
## each 0 to max_fill, all four together at most capacity. Fallen enemies drop essence
## of their element; the dragon breathes the element it holds (DragonEssence), with the
## element's own spell, stronger the fuller its bar; two full bars start a fusion: the
## dragon breathes the fused spell of fusions.tres for a while.

## The elements in the order the switch button walks through them, and the spell the
## dragon breathes for each (same order).
@export var elements: Array[StringName] = [&"fire", &"water", &"air", &"earth"]
@export var element_spells: Array[SpellData] = []
## Colours of the bars, the orbs and the placeholder dragon (same order).
@export var element_colors: Array[Color] = [Color(1.0, 0.45, 0.15), Color(0.3, 0.6, 1.0),
		Color(0.75, 0.95, 0.85), Color(0.7, 0.5, 0.25)]
## Which two spells merge into which (the spell system's table).
@export var fusions: FusionTable

@export_group("Bars")
## Fill of one bar, and of all four together; essence over the total takes from the others.
@export var max_fill: float = 100.0
@export var capacity: float = 220.0
## Bars at the start of a run (same order as elements): earth, the first floor's element,
## so the dragon breathes from the first room on.
@export var start_fill: PackedFloat32Array = [0.0, 0.0, 0.0, 34.0]
## A bar breathes at level 1 from the first value, 2 from the second, 3 from the third;
## below the first it does not breathe and cannot be switched to.
@export var level_thresholds: PackedFloat32Array = [34.0, 67.0, 100.0]
## The breath's power (times the hero's spell power) from the first level's fill to a
## full bar: a weak element hits weaker.
@export var power_at_threshold: float = 0.6
@export var power_at_full: float = 1.4
## The breath waits this many times the spell's own cooldown between breaths.
@export var breath_cooldown_scale: float = 1.0

@export_group("Switch")
## Seconds after a switch before the next one.
@export var switch_cooldown: float = 6.0

@export_group("Fusion")
## Seconds of the fusion, the level of the fused spell, and where both bars drop after.
@export var fusion_duration: float = 15.0
@export var fusion_level: int = 1
@export var fusion_reset_fill: float = 30.0
## After a fusion the dragon remembers its spell; the next fusion whose spell pairs with
## the remembered one in the fusion table breathes their merged spell (stage 61).
@export var fusion_chains: bool = true

@export_group("Essence")
## Essence one fallen enemy drops; an elite drops elite_multiplier times as much, a
## boss boss_essence; servants called by a boss drop summon_essence (0 = none, so a
## boss's servants cannot be farmed).
@export var essence_per_kill: float = 12.0
@export var elite_multiplier: float = 2.0
@export var boss_essence: float = 40.0
@export var summon_essence: float = 0.0
## Essence the dragon drinks from the glade's spring (one element of the player's choice,
## once per glade) and from a merchant's vial (stage 63).
@export var spring_essence: float = 60.0
@export var vial_essence: float = 40.0
## The element of an enemy type; types not here take their floor style's element, and
## without floor styles default_element.
@export var enemy_elements: Dictionary = {}
@export var floor_elements: Dictionary = {}
@export var default_element: StringName = &"earth"

@export_group("Look")
## The dragon's flight loops (fly_down, fly_right, fly_up, fly_left; any frame size, the
## body's centre in the middle; the left view is drawn, never a flipped right one).
## null = the placeholder diamond (dragon_size).
@export var frames: SpriteFrames = preload("res://assets/art/characters/dragon/dragon_red_frames.tres")
## Every dragon there is and their names (bought one by one at the camp's nest, stage 69;
## the proving ground picks any). Saves keep the index: add new ones at the end.
@export var looks: Array[SpriteFrames] = [preload("res://assets/art/characters/dragon/dragon_red_frames.tres"),
		preload("res://assets/art/characters/dragon/dragon_teal_frames.tres"),
		preload("res://assets/art/characters/dragon/dragon_wyvern_frames.tres"),
		preload("res://assets/art/characters/dragon/dragon_frill_frames.tres"),
		preload("res://assets/art/characters/dragon/dragon_beast_frames.tres"),
		preload("res://assets/art/characters/dragon/dragon_serpent_frames.tres")]
@export var look_names: PackedStringArray = ["Red dragon", "Teal dragon", "Wyvern", "Flyer", "Beast", "Serpent"]
## Ruin shards each dragon costs at the camp's nest (same order as looks).
@export var prices: PackedInt32Array = [30, 30, 50, 50, 50, 50]
## The look this dragon wears (an index of looks); apply_look() sets it with frames.
@export var look: int = 0
## The element looks of every dragon: the dragon wears the set of the element it breathes
## (stage 61), its plain look (frames) before it breathes any. Same animations and frame
## counts as the plain look, so a swap keeps the current frame. Files by name, loaded when
## first needed (stage 71: six dragons are too many to keep loaded): {look} = look_ids[look],
## {spell} = the element.
@export var element_frames_path: String = "res://assets/art/characters/dragon/dragon_{look}_{spell}_frames.tres"
## The orbs of essence (same order as elements): strips of orb_frames frames played in a
## loop; a missing one is drawn as a glowing circle (stage 63).
@export var orb_textures: Array[Texture2D] = [preload("res://assets/art/pickups/essence_fire.png"),
		preload("res://assets/art/pickups/essence_water.png"), preload("res://assets/art/pickups/essence_air.png"),
		preload("res://assets/art/pickups/essence_earth.png")]
@export var orb_frames: int = 4
@export var orb_fps: float = 8.0
## The flash behind the dragon when it changes to another element (same order), played
## once and flying along with it.
@export var switch_textures: Array[Texture2D] = [preload("res://assets/art/fx/dragon_switch_fire.png"),
		preload("res://assets/art/fx/dragon_switch_water.png"), preload("res://assets/art/fx/dragon_switch_air.png"),
		preload("res://assets/art/fx/dragon_switch_earth.png")]
@export var switch_frames: int = 5
@export var switch_fps: float = 14.0
@export var shadow_color: Color = Color(0.059, 0.055, 0.078, 0.6)
## During a fusion the dragon grows up (stage 63): the grown look of the worn dragon for
## the fused spell, an aura behind it, and a flash as it changes and changes back. Files
## by name, loaded when a fusion first needs them: {look} = look_ids[look], {spell} = the
## fused spell's id. A missing one falls back to the small dragon with fusion_tint.
@export var look_ids: PackedStringArray = ["red", "teal", "wyvern", "frill", "beast", "serpent"]
@export var fusion_frames_path: String = "res://assets/art/characters/dragon/dragon_{look}_fusion_{spell}_frames.tres"
@export var fusion_aura_path: String = "res://assets/art/fx/dragon_aura_{spell}.png"
@export var fusion_flash_path: String = "res://assets/art/fx/fusion_flash_{spell}.png"
@export var fusion_aura_frames: int = 8
@export var fusion_aura_fps: float = 10.0
@export var fusion_flash_frames: int = 5
@export var fusion_flash_fps: float = 14.0
## The look changes under the flash's second frame, this many seconds into it.
@export var fusion_swap_delay: float = 0.07
## Without the grown look the sprite is tinted this much towards the two elements' colours in
## turn.
@export var fusion_tint: float = 0.35
## How it flies about the hero (stage 70): the small dragon and the big one of a fusion
## (twice the hero's size), and the seconds of going over from one to the other.
@export var flight: DragonFlightData = preload("res://combat/dragon/flight_small.tres")
@export var grown_flight: DragonFlightData = preload("res://combat/dragon/flight_big.tres")
@export var growth_time: float = 0.8
## The dragons that go on their paws instead (stage 72, by look_ids), and how: the small
## one and the big one.
@export var walking_looks: Array[StringName] = [&"beast"]
@export var walk: DragonWalkData = preload("res://combat/dragon/walk_small.tres")
@export var grown_walk: DragonWalkData = preload("res://combat/dragon/walk_big.tres")
## The walk loop's pace follows the speed, at most this many times its own.
@export var max_pace: float = 2.2
## The dragon looks where it flies, above this speed (pixels per second); the other axis
## has to be this many times stronger to turn it, and a view stays at least view_time.
## After a breath it looks at the target for look_time.
@export var turn_speed: float = 12.0
@export var turn_ratio: float = 1.4
@export var view_time: float = 0.3
@export var look_time: float = 0.5
## While it carries a ring of wind or a cloud it roams this share of its area, so the
## effect stays about the hero.
@export var carry_roam_scale: float = 0.4
## The placeholder's size; the orbs' size, the distance from the dragon or the hero at
## which they fly to the dragon, their speed, and seconds they stay (0 = until the
## section ends).
@export var dragon_size: float = 6.0
@export var orb_radius: float = 3.0
@export var orb_magnet_radius: float = 56.0
@export var orb_speed: float = 160.0
@export var orb_lifetime: float = 0.0

## Pictures loaded by name so far: {path: Resource or null}.
var _art: Dictionary = {}


## Wears look index (clamped): its plain flight loops and its element sets.
func apply_look(index: int) -> void:
	if looks.is_empty():
		return
	look = clampi(index, 0, looks.size() - 1)
	frames = looks[look]


## True if the worn look goes on its paws.
func walks() -> bool:
	return look < look_ids.size() and walking_looks.has(StringName(look_ids[look]))


## Ruin shards the dragon of this look costs; one without a price of its own costs as much
## as the last in the list.
func price_of(index: int) -> int:
	return prices[clampi(index, 0, prices.size() - 1)] if not prices.is_empty() else 0


func orb_texture_of(index: int) -> Texture2D:
	return orb_textures[index] if index >= 0 and index < orb_textures.size() else null


func switch_texture_of(index: int) -> Texture2D:
	return switch_textures[index] if index >= 0 and index < switch_textures.size() else null


## The flight loops for breathing this element (index): the worn look's set of that
## element, else the plain look (frames), e.g. before the dragon breathes any (-1).
func frames_for(element_index: int) -> SpriteFrames:
	if element_index < 0 or element_index >= elements.size():
		return frames
	var worn: SpriteFrames = _load_art(element_frames_path, elements[element_index]) as SpriteFrames
	return worn if worn != null else frames


## The grown dragon of a fused spell in the worn look, or null when there is no art.
func fusion_frames_for(spell_id: StringName) -> SpriteFrames:
	return _load_art(fusion_frames_path, spell_id) as SpriteFrames


func fusion_aura_for(spell_id: StringName) -> Texture2D:
	return _load_art(fusion_aura_path, spell_id) as Texture2D


func fusion_flash_for(spell_id: StringName) -> Texture2D:
	return _load_art(fusion_flash_path, spell_id) as Texture2D


## The picture of a name pattern, kept once loaded (null when there is no such file).
func _load_art(pattern: String, spell_id: StringName) -> Resource:
	var path: String = pattern.format({"look": look_ids[look] if look < look_ids.size() else "", "spell": spell_id})
	if not _art.has(path):
		_art[path] = load(path) if ResourceLoader.exists(path) else null
	return _art[path]


## Index of an element id in elements, -1 if unknown.
func index_of(element: StringName) -> int:
	return elements.find(element)


func color_of(index: int) -> Color:
	return element_colors[index] if index >= 0 and index < element_colors.size() else Color.WHITE


func spell_of(index: int) -> SpellData:
	return element_spells[index] if index >= 0 and index < element_spells.size() else null


## The first level's fill: the least a bar needs to breathe or be switched to.
func switch_threshold() -> float:
	return level_thresholds[0] if not level_thresholds.is_empty() else 0.0


## The breath level of a bar's fill: 0 below the first threshold, then 1 to 3.
func level_at(fill: float) -> int:
	var level: int = 0
	for threshold: float in level_thresholds:
		if fill >= threshold - 0.001:
			level += 1
	return level


## The breath's power at a fill: power_at_threshold at the first level's fill, growing
## to power_at_full at a full bar; 0 below the first level.
func power_at(fill: float) -> float:
	var low: float = switch_threshold()
	if fill < low - 0.001:
		return 0.0
	var share: float = clampf((fill - low) / maxf(max_fill - low, 0.001), 0.0, 1.0)
	return lerpf(power_at_threshold, power_at_full, share)


## The element essence of this enemy type gives on this floor style: its own, else its
## floor's, else default_element.
func element_for(enemy_id: StringName, floor_style: StringName) -> StringName:
	if enemy_elements.has(enemy_id):
		return enemy_elements[enemy_id]
	if floor_elements.has(floor_style):
		return floor_elements[floor_style]
	return default_element


## Essence one fallen enemy of this data drops (a summoned servant: summon_essence).
func essence_for(enemy_data: EnemyData, summoned: bool = false) -> float:
	if enemy_data == null:
		return 0.0
	if summoned:
		return summon_essence
	if enemy_data.is_boss:
		return boss_essence
	return essence_per_kill * (elite_multiplier if enemy_data.is_elite else 1.0)
