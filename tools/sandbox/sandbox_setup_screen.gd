class_name SandboxSetupScreen
extends CanvasLayer
## The proving ground's setup screen (stage 59): two weapons (rarity, level), the basic
## skill, three elements with levels, the elements' power, the immortal hero, the boss,
## the waves' size and which enemies come, the dragon companion. Made in code from the lists of SandboxSetup;
## starts with the last setup. Start sends the setup chosen, Back (or the phone's back
## button) returns to the menu.

signal started(setup: SandboxSetup)
signal back_requested

const UI_THEME: Theme = preload("res://ui/ruins_ui_theme.tres")
const NONE_TEXT: String = "-"
const OPTION_SIZE: Vector2 = Vector2(104.0, 20.0)
const ENEMY_COLUMNS: int = 4

var _weapon_options: Array[OptionButton] = []
var _rarity_options: Array[OptionButton] = []
var _weapon_level_options: Array[OptionButton] = []
var _skill_option: OptionButton = null
var _spell_options: Array[OptionButton] = []
var _spell_level_options: Array[OptionButton] = []
var _power_option: OptionButton = null
var _immortal_box: CheckBox = null
var _dragon_box: CheckBox = null
var _look_option: OptionButton = null
var _boss_option: OptionButton = null
var _wave_option: OptionButton = null
var _enemy_boxes: Dictionary = {}
var _start_button: Button = null
var _spells: Array[SpellData] = SandboxSetup.spell_choices()
var _enemies: Array[EnemyData] = SandboxSetup.enemy_choices()
var _bosses: Array[EnemyData] = SandboxSetup.boss_choices()


func _ready() -> void:
	layer = 10
	var root: PanelContainer = PanelContainer.new()
	root.theme = UI_THEME
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	var column: VBoxContainer = VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(column)
	var title: Label = Label.new()
	title.text = "Proving ground"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 4
	column.add_child(grid)
	_make_weapon_rows(grid)
	_skill_option = _option(grid, "Skill", SandboxSetup.SKILLS.map(func(item: SkillData) -> String: return item.display_name))
	_pad(grid, 2)
	_make_spell_rows(grid)
	_power_option = _option(grid, "Element power", Array(SandboxSetup.SPELL_POWERS).map(func(value: float) -> String: return "x%s" % value))
	_immortal_box = CheckBox.new()
	_immortal_box.text = "Immortal"
	grid.add_child(_immortal_box)
	_dragon_box = CheckBox.new()
	_dragon_box.text = "Dragon"
	grid.add_child(_dragon_box)
	_boss_option = _option(grid, "Boss", _bosses.map(func(item: EnemyData) -> String: return item.display_name))
	_wave_option = _option(grid, "Wave size", Array(SandboxSetup.WAVE_SIZES).map(func(value: int) -> String: return str(value)))
	_look_option = _option(grid, "Dragon look", Array(Sandbox.DRAGON_CONFIG.look_names))
	_pad(grid, 2)
	var enemies_label: Label = Label.new()
	enemies_label.text = "Enemies in the waves"
	column.add_child(enemies_label)
	var enemy_grid: GridContainer = GridContainer.new()
	enemy_grid.columns = ENEMY_COLUMNS
	column.add_child(enemy_grid)
	for enemy_data: EnemyData in _enemies:
		var box: CheckBox = CheckBox.new()
		box.text = enemy_data.display_name
		enemy_grid.add_child(box)
		_enemy_boxes[enemy_data.id] = box
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(buttons)
	var back: Button = Button.new()
	back.text = "Back"
	back.pressed.connect(back_requested.emit)
	buttons.add_child(back)
	_start_button = Button.new()
	_start_button.text = "Start"
	_start_button.pressed.connect(func() -> void: started.emit(make_setup()))
	buttons.add_child(_start_button)
	show_setup(SandboxSetup.current())
	_start_button.grab_focus.call_deferred()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		back_requested.emit()


func _make_weapon_rows(grid: GridContainer) -> void:
	var weapon_names: Array = SandboxSetup.WEAPONS.map(func(item: WeaponData) -> String: return item.display_name)
	var rarity_names: Array = SandboxSetup.RARITIES.rarities.map(func(item: WeaponRarity) -> String: return item.display_name)
	for slot in SandboxSetup.WEAPON_SLOTS:
		# The second slot may stay empty; the first never does.
		var names: Array = weapon_names if slot == 0 else [NONE_TEXT] + weapon_names
		_weapon_options.append(_option(grid, "Weapon %d" % (slot + 1), names))
		_rarity_options.append(_option(grid, "", rarity_names))
		_weapon_level_options.append(_option(grid, "", _levels()))


func _make_spell_rows(grid: GridContainer) -> void:
	var names: Array = [NONE_TEXT] + _spells.map(func(item: SpellData) -> String: return item.display_name)
	for slot in SandboxSetup.SPELL_SLOTS:
		_spell_options.append(_option(grid, "Element %d" % (slot + 1), names))
		_spell_level_options.append(_option(grid, "", _levels()))
		_pad(grid, 1)


static func _levels() -> Array:
	var names: Array = []
	for level in range(1, SpellData.MAX_LEVEL + 1):
		names.append("Lv %d" % level)
	return names


## A label (none when empty) and a drop-down list of these names in the grid.
func _option(grid: GridContainer, caption: String, names: Array) -> OptionButton:
	if caption != "":
		var label: Label = Label.new()
		label.text = caption
		grid.add_child(label)
	var option: OptionButton = OptionButton.new()
	option.custom_minimum_size = OPTION_SIZE
	for item: String in names:
		option.add_item(item)
	grid.add_child(option)
	return option


func _pad(grid: GridContainer, cells: int) -> void:
	for i in cells:
		grid.add_child(Control.new())


## Shows a setup on the screen.
func show_setup(setup: SandboxSetup) -> void:
	for slot in SandboxSetup.WEAPON_SLOTS:
		var index: int = SandboxSetup.WEAPONS.find(setup.weapons[slot]) if slot < setup.weapons.size() else -1
		_weapon_options[slot].select(maxi(index, 0) if slot == 0 else index + 1)
		_rarity_options[slot].select(setup.rarities[slot] if slot < setup.rarities.size() else 0)
		_weapon_level_options[slot].select((setup.weapon_levels[slot] if slot < setup.weapon_levels.size() else 1) - 1)
	_skill_option.select(maxi(SandboxSetup.SKILLS.find(setup.skill), 0))
	for slot in SandboxSetup.SPELL_SLOTS:
		var spell_data: SpellData = setup.spells[slot] if slot < setup.spells.size() else null
		_spell_options[slot].select(_spells.find(spell_data) + 1 if spell_data != null else 0)
		_spell_level_options[slot].select((setup.spell_levels[slot] if slot < setup.spell_levels.size() else 1) - 1)
	_power_option.select(maxi(Array(SandboxSetup.SPELL_POWERS).find(setup.spell_power), 0))
	_immortal_box.button_pressed = setup.immortal
	_dragon_box.button_pressed = setup.dragon
	_look_option.select(clampi(setup.dragon_look, 0, maxi(_look_option.item_count - 1, 0)))
	_boss_option.select(maxi(_bosses.map(func(item: EnemyData) -> StringName: return item.id).find(setup.boss_id), 0))
	_wave_option.select(maxi(Array(SandboxSetup.WAVE_SIZES).find(setup.wave_size), 0))
	for id: StringName in _enemy_boxes:
		(_enemy_boxes[id] as CheckBox).button_pressed = setup.enemy_ids.has(id)


## The setup now on the screen.
func make_setup() -> SandboxSetup:
	var setup: SandboxSetup = SandboxSetup.new()
	for slot in SandboxSetup.WEAPON_SLOTS:
		var index: int = _weapon_options[slot].selected - (0 if slot == 0 else 1)
		setup.weapons[slot] = SandboxSetup.WEAPONS[index] if index >= 0 else null
		setup.rarities[slot] = _rarity_options[slot].selected
		setup.weapon_levels[slot] = _weapon_level_options[slot].selected + 1
	setup.skill = SandboxSetup.SKILLS[_skill_option.selected]
	for slot in SandboxSetup.SPELL_SLOTS:
		var index: int = _spell_options[slot].selected - 1
		setup.spells[slot] = _spells[index] if index >= 0 else null
		setup.spell_levels[slot] = _spell_level_options[slot].selected + 1
	setup.spell_power = SandboxSetup.SPELL_POWERS[_power_option.selected]
	setup.immortal = _immortal_box.button_pressed
	setup.dragon = _dragon_box.button_pressed
	setup.dragon_look = maxi(_look_option.selected, 0)
	setup.boss_id = _bosses[_boss_option.selected].id if not _bosses.is_empty() else &""
	setup.wave_size = SandboxSetup.WAVE_SIZES[_wave_option.selected]
	setup.enemy_ids.clear()
	for id: StringName in _enemy_boxes:
		if (_enemy_boxes[id] as CheckBox).button_pressed:
			setup.enemy_ids.append(id)
	return setup


## The lists on the screen, for tests.
func get_weapon_option(slot: int) -> OptionButton:
	return _weapon_options[slot]


func get_spell_option(slot: int) -> OptionButton:
	return _spell_options[slot]


func get_spell_level_option(slot: int) -> OptionButton:
	return _spell_level_options[slot]


func get_dragon_box() -> CheckBox:
	return _dragon_box


func get_boss_option() -> OptionButton:
	return _boss_option


func get_enemy_box(id: StringName) -> CheckBox:
	return _enemy_boxes.get(id) as CheckBox
