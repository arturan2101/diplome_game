class_name SandboxDragonPanel
extends CanvasLayer
## The proving ground's dragon buttons (stage 60, only with the dragon chosen): one row
## per element with its name in its colour and three buttons that set the bar by hand:
## empty, one step more, full. Raising a bar takes from the others like essence does
## (capacity), so two full bars start a fusion; the fusing bars cannot be changed until
## it ends. Made in code.

const UI_THEME: Theme = preload("res://ui/ruins_ui_theme.tres")
const EMPTY_TEXT: String = "0"
const FULL_TEXT: String = "100"

## Where the rows stand on the screen (top right, under the coins: away from the
## hero's start, the boss's bar and the touch controls).
@export var panel_position: Vector2 = Vector2(522.0, 46.0)
## What the middle button adds.
@export var fill_step: float = 25.0
@export var button_size: Vector2 = Vector2(22.0, 11.0)
@export var name_width: float = 26.0
@export var text_size: int = 8
@export var row_gap: int = 1

var dragon: Dragon = null
## The buttons of each element: {element: [empty, step, full]}.
var _buttons: Dictionary = {}


func bind(target: Dragon) -> void:
	dragon = target
	layer = 2
	var rows: VBoxContainer = VBoxContainer.new()
	rows.theme = UI_THEME
	rows.position = panel_position
	rows.add_theme_constant_override(&"separation", row_gap)
	add_child(rows)
	var config: DragonConfig = target.config
	for i in config.elements.size():
		var element: StringName = config.elements[i]
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override(&"separation", row_gap)
		rows.add_child(row)
		var name_label: Label = Label.new()
		name_label.text = String(element).capitalize()
		name_label.custom_minimum_size = Vector2(name_width, 0.0)
		name_label.add_theme_color_override(&"font_color", config.color_of(i))
		name_label.add_theme_font_size_override(&"font_size", text_size)
		row.add_child(name_label)
		var empty: Button = _button(row, EMPTY_TEXT, func() -> void: set_bar(element, 0.0))
		var step: Button = _button(row, "+%d" % roundi(fill_step), func() -> void: set_bar(element, target.essence.fill_of(element) + fill_step))
		var full: Button = _button(row, FULL_TEXT, func() -> void: set_bar(element, config.max_fill))
		_buttons[element] = [empty, step, full]


## Sets a bar by hand (the buttons).
func set_bar(element: StringName, value: float) -> void:
	if dragon != null and dragon.essence != null:
		dragon.essence.set_fill(element, value)


## The buttons of an element: 0 empty, 1 one step more, 2 full (for tests).
func get_button(element: StringName, index: int) -> Button:
	var buttons: Array = _buttons.get(element, [])
	return buttons[index] as Button if index < buttons.size() else null


func _button(row: HBoxContainer, text: String, action: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = button_size
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override(&"font_size", text_size)
	button.pressed.connect(action)
	row.add_child(button)
	return button
