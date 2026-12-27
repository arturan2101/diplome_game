class_name Hud
extends CanvasLayer
## Heads-up display of a run: health, weapon slots, skill cooldown, coins, depth,
## icons on the touch buttons, and a black fade used between sections. Every button
## here is a TouchScreenButton that presses an Input Map action (attack, swap_weapon,
## skill, pause), so several fingers can use them at the same time.
## Reads GameManager through its signals and the player through its nodes.

@export var hp_bar: ProgressBar
@export var hp_label: Label
@export var coins_label: Label
@export var depth_label: Label
## One icon per weapon slot, in slot order.
@export var weapon_icons: Array[TextureRect] = []
@export var skill_icon: TextureRect
## Dark overlay on the skill icon; its height shows the cooldown left.
@export var skill_cooldown: Control
## Icons drawn on the touch buttons.
@export var attack_button_icon: Sprite2D
@export var swap_button_icon: Sprite2D
@export var skill_button_icon: Sprite2D
## Spell slots, in slot order: icons in the top panel (with a cooldown overlay and the
## spell level) and the touch buttons with their icons. Empty slots are hidden.
@export var spell_icons: Array[TextureRect] = []
@export var spell_cooldowns: Array[Control] = []
@export var spell_levels: Array[Label] = []
@export var spell_buttons: Array[TouchScreenButton] = []
@export var spell_button_icons: Array[Sprite2D] = []
## Alpha of a spell button's icon while the spell cools down.
@export var cooling_spell_alpha: float = 0.35
## Where extra spell slots go (a permanent skill): the icon next to the last one, the
## touch button here.
@export var extra_spell_icon_step: Vector2 = Vector2(28.0, 0.0)
@export var extra_spell_button_positions: Array[Vector2] = [Vector2(444.0, 200.0)]
## Gold marks of the spell level under each spell icon: a strip with one mark picture
## per level (art). Without it the level is written as a number.
@export var level_pips: Texture2D = preload("res://assets/art/fx/level_pips.png")
@export var level_pip_size: Vector2 = Vector2(16.0, 4.0)
@export var level_pip_gap: float = 1.0
## Icon of the ruin shards counter.
@export var shard_icon: Texture2D = preload("res://assets/sprites/shard.tres")
## Hint above the Take button ("Take Rare Bow", the name in the rarity colour) and the
## button itself; both appear only while there is something to take.
@export var interact_prompt: RichTextLabel
@export var interact_button: TouchScreenButton
## Card of the weapon on the floor next to the player (stage 39), created in code: its
## top-right corner sits this far from the top-right of the screen, under the coins and
## shards and above the touch buttons, so it never covers the player in the middle.
@export var weapon_card_margin: Vector2 = Vector2(8.0, 48.0)
## Health bar of the boss with its name, shown during the boss fight.
@export var boss_bar: ProgressBar
@export var boss_label: Label
## Text over the screen for a moment (the arena locking, the gate opening).
@export var banner: Label
@export var banner_time: float = 1.6
## Stone plates behind a floor style's name (stage 42): a strip of plates stacked one
## above the other, each plate_size; drawn plate_scale times bigger (a whole number keeps
## the pixels sharp), its text field (plate_text_centre) behind the banner's text.
@export var floor_plates: Texture2D = preload("res://assets/art/ui/floor_plates.png")
@export var plate_size: Vector2 = Vector2(64.0, 16.0)
@export var plate_scale: float = 5.0
@export var plate_text_centre: Vector2 = Vector2(31.5, 7.5)
## Full-screen rectangle faded in and out between sections.
@export var fade: ColorRect
## Seconds one fade takes.
@export var fade_time: float = 0.25
## Tint of the weapon slot that is not in hand.
## Where the dragon's bars stand when the dragon is on (the spell slots stay hidden then).
@export var dragon_panel_position: Vector2 = Vector2(104.0, 26.0)
@export var dragon_switch_icon: Texture2D = preload("res://assets/art/ui/icon_dragon_switch.png")
## Alpha of the dragon's switch button while the switch is not possible.
@export var dragon_button_idle_alpha: float = 0.3
## Where the row of the run's boons starts (stage 67), under the weapons.
@export var boon_row_position: Vector2 = Vector2(8.0, 54.0)
@export var inactive_slot_color: Color = Color(1.0, 1.0, 1.0, 0.35)
## Bar under each weapon slot in the colour of the weapon's rarity: height and gap, pixels.
@export var rarity_bar_height: float = 2.0
@export var rarity_bar_gap: float = 1.0

var _player: Player = null
## The dragon companion's bars and switch button (stage 60), null without the dragon.
var dragon_panel: DragonPanel = null
var dragon_button: TouchScreenButton = null
var _dragon: Dragon = null
var _dragon_button_alpha: float = 1.0
## One rarity bar per weapon icon, same order.
var _rarity_bars: Array[ColorRect] = []
## Level marks under the spell icons, in slot order (empty without level_pips).
var _spell_pips: Array[TextureRect] = []
## Level marks under the weapon icons, under the rarity bar (only with weapon levels,
## ExperimentConfig.arsenal), in slot order.
var _weapon_pips: Array[TextureRect] = []
## Ruin shards owned (progress between runs on): icon and number under the coins.
var _shards_label: Label = null
## Card of the weapon lying next to the player, and that weapon (null = none near).
var weapon_card: WeaponCard = null
var _card_target: WeaponPickup = null
## The plate behind the banner (created when first needed).
var _plate: TextureRect = null
var _boon_row: HBoxContainer = null


func _ready() -> void:
	GameManager.coins_changed.connect(_on_coins_changed)
	GameManager.section_changed.connect(_on_section_changed)
	_on_coins_changed(GameManager.coins)
	_on_section_changed(GameManager.section_index, GameManager.depth)
	if fade != null:
		fade.color.a = 0.0
	_make_weapon_card()
	_on_interaction_changed(null)
	if banner != null:
		banner.visible = false
	if boss_bar != null:
		boss_bar.visible = false
	_make_rarity_bars()
	_make_weapon_pips()
	_make_spell_pips()
	_make_shard_counter()


func _process(_delta: float) -> void:
	if not is_instance_valid(_player):
		return
	if skill_cooldown != null and _player.skill != null:
		# The overlay covers the bottom part of the icon in proportion to the cooldown left.
		skill_cooldown.anchor_top = 1.0 - _player.skill.get_cooldown_fraction()
	_update_spell_cooldowns()
	_update_dragon_button()


## Shows the health, weapons and skill of this player from now on.
func bind_player(player: Player) -> void:
	_player = player
	player.health.hp_changed.connect(_on_hp_changed)
	player.weapon_changed.connect(_on_weapon_changed)
	player.interaction_changed.connect(_on_interaction_changed)
	_on_hp_changed(player.health.hp, player.health.max_hp)
	_refresh_weapons()
	var skill_texture: Texture2D = player.skill.data.icon if player.skill != null else null
	if skill_icon != null:
		skill_icon.texture = skill_texture
	if skill_button_icon != null:
		skill_button_icon.texture = skill_texture
	if player.spell_book != null:
		player.spell_book.spells_changed.connect(_refresh_spells)
		player.spell_book.spell_learned.connect(_on_spell_learned)
		player.spell_book.spell_fused.connect(_on_spell_fused)
	_refresh_spells()


## Shows the boss's health bar until hide_boss() (or until the boss is gone).
func show_boss(boss: Enemy) -> void:
	if boss_bar == null:
		return
	if boss_label != null:
		boss_label.text = boss.data.display_name
	boss_bar.max_value = boss.health.max_hp
	boss_bar.value = boss.health.hp
	boss_bar.visible = true
	if not boss.health.hp_changed.is_connected(_on_boss_hp_changed):
		boss.health.hp_changed.connect(_on_boss_hp_changed)
	if not boss.tree_exited.is_connected(hide_boss):
		boss.tree_exited.connect(hide_boss)


func hide_boss() -> void:
	if boss_bar != null:
		boss_bar.visible = false


func _on_boss_hp_changed(hp: int, max_hp: int) -> void:
	boss_bar.max_value = max_hp
	boss_bar.value = hp


## Shows a short message in the middle of the screen.
func show_banner(text: String, plate: int = -1) -> void:
	if banner == null:
		return
	Sound.play(&"banner")
	_show_plate(plate)
	banner.text = text
	banner.visible = true
	banner.modulate.a = 1.0
	var tween: Tween = create_tween()
	tween.tween_interval(banner_time)
	tween.tween_property(banner, "modulate:a", 0.0, fade_time)
	tween.tween_callback(banner.hide)


## The stone plate of a floor style behind the banner, or none (plate < 0).
func _show_plate(plate: int) -> void:
	if floor_plates == null or (plate < 0 and _plate == null):
		return
	if _plate == null:
		_plate = TextureRect.new()
		_plate.name = "Plate"
		_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_plate.show_behind_parent = true
		_plate.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_plate.texture = AtlasTexture.new()
		(_plate.texture as AtlasTexture).atlas = floor_plates
		_plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		banner.add_child(_plate)
	_plate.visible = plate >= 0
	if plate < 0:
		return
	(_plate.texture as AtlasTexture).region = Rect2(Vector2(0.0, plate * plate_size.y), plate_size)
	_plate.size = plate_size * plate_scale
	_plate.position = banner.size * 0.5 - plate_text_centre * plate_scale


func _on_interaction_changed(target: Interactable) -> void:
	if interact_prompt != null:
		interact_prompt.visible = target != null
		if target != null:
			# [lb] and [rb] are BBCode for literal brackets.
			interact_prompt.text = "%s  [lb]E[rb]" % target.get_prompt()
	if interact_button != null:
		interact_button.visible = target != null
	_card_target = target as WeaponPickup
	_refresh_weapon_card()


func _make_weapon_card() -> void:
	if interact_prompt == null:
		return
	weapon_card = WeaponCard.new()
	weapon_card.name = "WeaponCard"
	interact_prompt.get_parent().add_child(weapon_card)


## Shows the card of the weapon next to the player against the one in hand, or hides it.
func _refresh_weapon_card() -> void:
	if weapon_card == null:
		return
	if not is_instance_valid(_card_target) or _card_target.weapon_data == null:
		weapon_card.visible = false
		return
	var in_hand: WeaponData = _player.weapon.data if is_instance_valid(_player) and _player.weapon != null else null
	weapon_card.show_weapon(_card_target.weapon_data, in_hand, _player.damage_bonus if is_instance_valid(_player) else 1.0)
	var holder: Control = weapon_card.get_parent() as Control
	var width: float = holder.size.x if holder != null else get_viewport().get_visible_rect().size.x
	weapon_card.position = Vector2(roundf(width - weapon_card.size.x - weapon_card_margin.x), weapon_card_margin.y)


## Darkens the screen; await it before swapping the section.
func fade_out() -> void:
	await _fade_to(1.0)


func fade_in() -> void:
	await _fade_to(0.0)


func _fade_to(alpha: float) -> void:
	if fade == null:
		return
	var tween: Tween = create_tween()
	tween.tween_property(fade, "color:a", alpha, fade_time)
	await tween.finished


func _refresh_weapons() -> void:
	var slots: Array[WeaponData] = _player.get_weapon_slots()
	var active: int = _player.get_active_slot()
	for i in weapon_icons.size():
		weapon_icons[i].texture = slots[i].icon if i < slots.size() else null
		weapon_icons[i].modulate = Color.WHITE if i == active else inactive_slot_color
		if i < _rarity_bars.size():
			_rarity_bars[i].visible = i < slots.size()
			if i < slots.size():
				_rarity_bars[i].color = slots[i].get_rarity().color
		if i < _weapon_pips.size():
			_weapon_pips[i].visible = i < slots.size()
			if i < slots.size():
				_show_level(_weapon_pips[i], slots[i].level)
	if attack_button_icon != null:
		attack_button_icon.texture = slots[active].icon if active < slots.size() else null
	if swap_button_icon != null:
		# The swap button shows what the player would switch to.
		var other: int = (active + 1) % maxi(slots.size(), 1)
		swap_button_icon.texture = slots[other].icon if slots.size() > 1 else null


## A thin bar under every weapon icon; children of the icon, so the slot that is not in
## hand dims it too.
func _make_rarity_bars() -> void:
	for icon: TextureRect in weapon_icons:
		var bar: ColorRect = ColorRect.new()
		bar.name = "RarityBar"
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.position = Vector2(0.0, icon.size.y + rarity_bar_gap)
		bar.size = Vector2(icon.size.x, rarity_bar_height)
		bar.visible = false
		icon.add_child(bar)
		_rarity_bars.append(bar)


## Shows the dragon's bars and its switch button (the dragon_switch action) from now on.
## The button is a copy of the first spell button, in its place: with the dragon the hero
## has no spells, so the spell slots stay hidden.
func bind_dragon(dragon: Dragon) -> void:
	_dragon = dragon
	dragon_panel = DragonPanel.new()
	dragon_panel.name = "DragonPanel"
	dragon_panel.position = dragon_panel_position
	var parent: Node = spell_icons[0].get_parent() if not spell_icons.is_empty() else self
	parent.add_child(dragon_panel)
	dragon_panel.bind(dragon)
	if not spell_buttons.is_empty():
		var source: TouchScreenButton = spell_buttons[0]
		dragon_button = source.duplicate() as TouchScreenButton
		dragon_button.name = "DragonSwitchButton"
		dragon_button.action = DragonEssence.SWITCH_ACTION
		dragon_button.visible = true
		source.get_parent().add_child(dragon_button)
		var icon: Sprite2D = dragon_button.get_node_or_null("Icon") as Sprite2D
		if icon != null:
			icon.texture = dragon_switch_icon
		var shape: PlaceholderShape = dragon_button.get_node_or_null("PlaceholderShape") as PlaceholderShape
		if shape != null:
			_dragon_button_alpha = shape.color.a
	_update_dragon_button()


## The switch button takes the colour of the element it would switch to and fades while
## the switch waits (cooldown, fusion, no other bar at the first level).
## The icons of the boons taken this run; a used second wind goes out.
func bind_boons(boons: RunBoons) -> void:
	_boon_row = HBoxContainer.new()
	_boon_row.name = "BoonRow"
	_boon_row.position = boon_row_position
	_boon_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boon_row.add_theme_constant_override("separation", 2)
	coins_label.get_parent().add_child(_boon_row)
	# Behind the card of a weapon lying near, which opens over it.
	coins_label.get_parent().move_child(_boon_row, 0)
	boons.changed.connect(_refresh_boons.bind(boons))
	_refresh_boons(boons)


func _refresh_boons(boons: RunBoons) -> void:
	for icon: Node in _boon_row.get_children():
		_boon_row.remove_child(icon)
		icon.queue_free()
	for boon: BossRewardData in boons.taken:
		var icon: TextureRect = TextureRect.new()
		icon.texture = boon.icon
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_boon_row.add_child(icon)


func _update_dragon_button() -> void:
	if dragon_button == null or not is_instance_valid(_dragon) or _dragon.essence == null:
		return
	var essence: DragonEssence = _dragon.essence
	var shape: PlaceholderShape = dragon_button.get_node_or_null("PlaceholderShape") as PlaceholderShape
	if shape == null:
		return
	var next: int = essence.next_index()
	var color: Color = _dragon.config.color_of(next) if next >= 0 else Color.GRAY
	color.a = _dragon_button_alpha if essence.can_switch() else dragon_button_idle_alpha * _dragon_button_alpha
	shape.color = color


## Icons, levels and buttons of the spell slots; empty slots are hidden.
func _refresh_spells() -> void:
	_ensure_spell_slots()
	for slot in _slot_count():
		var spell: Spell = _spell_in(slot)
		if slot < spell_icons.size():
			spell_icons[slot].texture = spell.data.icon if spell != null else null
			spell_icons[slot].visible = spell != null
		if slot < spell_levels.size():
			spell_levels[slot].text = str(spell.level) if spell != null and _spell_pips.is_empty() else ""
		if slot < _spell_pips.size():
			_spell_pips[slot].visible = spell != null
			if spell != null:
				_show_level(_spell_pips[slot], spell.level)
		if slot < spell_buttons.size():
			spell_buttons[slot].visible = spell != null
		if slot < spell_button_icons.size():
			spell_button_icons[slot].texture = spell.data.icon if spell != null else null


func _update_spell_cooldowns() -> void:
	for slot in _slot_count():
		var spell: Spell = _spell_in(slot)
		if spell == null:
			continue
		if slot < spell_cooldowns.size():
			spell_cooldowns[slot].anchor_top = 1.0 - spell.get_cooldown_fraction()
		if slot < spell_button_icons.size():
			spell_button_icons[slot].modulate.a = 1.0 if spell.is_ready() else cooling_spell_alpha


func _slot_count() -> int:
	if not is_instance_valid(_player) or _player.spell_book == null:
		return SpellBook.SLOT_COUNT
	return _player.spell_book.slot_count


## Extra spell slots (the camp's skill) get their own icon and touch button: copies of
## the last ones, moved aside.
func _ensure_spell_slots() -> void:
	while spell_icons.size() < _slot_count() and not spell_icons.is_empty() and not spell_buttons.is_empty():
		var index: int = spell_icons.size()
		var last_icon: TextureRect = spell_icons[spell_icons.size() - 1]
		var icon: TextureRect = last_icon.duplicate() as TextureRect
		icon.name = "Spell%d" % (index + 1)
		icon.position = last_icon.position + extra_spell_icon_step
		last_icon.get_parent().add_child(icon)
		spell_icons.append(icon)
		spell_cooldowns.append(icon.get_node("Cooldown") as Control)
		spell_levels.append(icon.get_node("Level") as Label)
		var pips: TextureRect = icon.get_node_or_null("LevelPips") as TextureRect
		if pips != null and pips.texture != null:
			# Its own strip region, not the copied slot's.
			pips.texture = pips.texture.duplicate() as Texture2D
			_spell_pips.append(pips)
		var last_button: TouchScreenButton = spell_buttons[spell_buttons.size() - 1]
		var button: TouchScreenButton = last_button.duplicate() as TouchScreenButton
		button.name = "Spell%dButton" % (index + 1)
		button.action = SpellBook.SLOT_ACTIONS[mini(index, SpellBook.SLOT_ACTIONS.size() - 1)]
		var extra: int = index - SpellBook.SLOT_COUNT
		if extra >= 0 and extra < extra_spell_button_positions.size():
			button.position = extra_spell_button_positions[extra]
		last_button.get_parent().add_child(button)
		# Next to the button it copies, not at the end: the Fade rect is the HUD's last
		# child and must stay over every button (the third one showed through the fade
		# of a portal).
		button.get_parent().move_child(button, last_button.get_index() + 1)
		spell_buttons.append(button)
		spell_button_icons.append(button.get_node("Icon") as Sprite2D)


func _spell_in(slot: int) -> Spell:
	if not is_instance_valid(_player) or _player.spell_book == null:
		return null
	return _player.spell_book.get_spell(slot)


func _on_spell_learned(spell_data: SpellData, level: int) -> void:
	if level <= 1:
		show_banner("%s learned" % spell_data.display_name)
	else:
		show_banner("%s: level %d" % [spell_data.display_name, level])


func _on_spell_fused(recipe: FusionRecipe) -> void:
	show_banner("%s + %s = %s" % [recipe.first.display_name, recipe.second.display_name, recipe.result.display_name])


## The level marks of a spell slot (for tests), or null.
func get_spell_pips(slot: int) -> TextureRect:
	return _spell_pips[slot] if slot < _spell_pips.size() else null


func get_weapon_pips(slot: int) -> TextureRect:
	return _weapon_pips[slot] if slot < _weapon_pips.size() else null


## A strip of level marks under every spell icon; the region shows the level.
func _make_spell_pips() -> void:
	if level_pips == null:
		return
	for icon: TextureRect in spell_icons:
		_spell_pips.append(_make_pips(icon, icon.size.y + level_pip_gap))


## Level marks under every weapon icon, below its rarity bar (weapon levels on).
func _make_weapon_pips() -> void:
	if level_pips == null or not GameManager.config.arsenal:
		return
	for icon: TextureRect in weapon_icons:
		_weapon_pips.append(_make_pips(icon, icon.size.y + rarity_bar_gap + rarity_bar_height + level_pip_gap))


## A hidden strip of level marks centred under an icon, at this height.
func _make_pips(icon: TextureRect, top: float) -> TextureRect:
	var pips: TextureRect = TextureRect.new()
	pips.name = "LevelPips"
	pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var strip: AtlasTexture = AtlasTexture.new()
	strip.atlas = level_pips
	strip.region = Rect2(Vector2.ZERO, level_pip_size)
	pips.texture = strip
	pips.position = Vector2((icon.size.x - level_pip_size.x) * 0.5, top)
	pips.size = level_pip_size
	pips.visible = false
	icon.add_child(pips)
	return pips


## Shows this level's picture of the strip (one more mark per level).
func _show_level(pips: TextureRect, level: int) -> void:
	var frames: int = maxi(1, roundi(level_pips.get_width() / level_pip_size.x))
	(pips.texture as AtlasTexture).region = Rect2(
			Vector2(level_pip_size.x * (clampi(level, 1, frames) - 1), 0.0), level_pip_size)


## A shard icon and count under the coins, only with the progress between runs on.
func _make_shard_counter() -> void:
	if not GameManager.config.meta_progression or coins_label == null:
		return
	var icon: TextureRect = TextureRect.new()
	icon.name = "ShardIcon"
	icon.texture = shard_icon
	icon.modulate = Color(0.75, 0.9, 1.2)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.position = coins_label.position + Vector2(-20.0, coins_label.size.y + 2.0)
	icon.size = Vector2(16.0, 16.0)
	coins_label.get_parent().add_child(icon)
	_shards_label = Label.new()
	_shards_label.name = "ShardsLabel"
	_shards_label.position = coins_label.position + Vector2(0.0, coins_label.size.y + 2.0)
	_shards_label.add_theme_font_size_override("font_size", coins_label.get_theme_font_size("font_size"))
	coins_label.get_parent().add_child(_shards_label)
	Progress.shards_changed.connect(_on_shards_changed)
	_on_shards_changed(Progress.shards)


func _on_shards_changed(shards: int) -> void:
	if _shards_label != null:
		_shards_label.text = str(shards)


func _on_weapon_changed(_slot: int, _data: WeaponData) -> void:
	# A weapon swapped in place now lies where the new one was: the card shows it.
	# Deferred, because the pickup takes the old weapon only after this signal.
	_refresh_weapon_card.call_deferred()
	_refresh_weapons()


func _on_hp_changed(hp: int, max_hp: int) -> void:
	if hp_bar != null:
		hp_bar.max_value = max_hp
		hp_bar.value = hp
	if hp_label != null:
		hp_label.text = "%d / %d" % [hp, max_hp]


func _on_coins_changed(coins: int) -> void:
	if coins_label != null:
		coins_label.text = str(coins)


func _on_section_changed(section_index: int, depth: int) -> void:
	show_section(section_index, depth)


## "Depth 2  -  Section 4" in the top line.
func show_section(section_index: int, depth: int) -> void:
	if depth_label != null:
		depth_label.text = "Depth %d  -  Section %d" % [depth + 1, section_index + 1]


## "Camp" while the player is in the camp between runs.
func show_camp() -> void:
	if depth_label != null:
		depth_label.text = "Camp"


## A place's name in the depth line instead of the depth (stage 59: "Proving ground").
func show_place(place: String) -> void:
	if depth_label != null:
		depth_label.text = place


## "Depth 2  -  Glade" while the player is on the merchant's glade (not a section).
func show_glade(depth: int) -> void:
	if depth_label != null:
		depth_label.text = "Depth %d  -  Glade" % (depth + 1)
