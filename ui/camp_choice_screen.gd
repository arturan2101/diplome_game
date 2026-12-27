class_name CampChoiceScreen
extends CanvasLayer
## A list to choose from in the camp (stage 56): the weapon rack's starting weapons, the
## training post's basic skills, the mirror's skins. One row per option (its picture,
## its text, greyed when it cannot be taken); choosing one emits `chosen` with the
## option's value and, unless keep_open, closes. The game is paused while it is open.

signal chosen(value: Variant)
signal closed

@export var panel_texture: Texture2D = preload("res://assets/art/ui/skill_panel.png")
@export var row_size: Vector2 = Vector2(320.0, 34.0)
## Width of an option when they stand in columns.
@export var column_width: float = 262.0

## Options side by side in one row (stage 71: the nest's six dragons); an option with
## "wide" keeps a row of its own.
var columns: int = 1
## Stay open after a choice (the mirror: buy, then wear).
var keep_open: bool = false

var _panel: Control = null
var _title: Label = null
var _rows: VBoxContainer = null
var _buttons: Array[Button] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 20
	_build()
	_panel.visible = false


func is_open() -> bool:
	return _panel.visible


## Shows the options: each a Dictionary {text, icon (optional), disabled (optional),
## pressed (optional: the current one), wide (optional), value}.
func open(title: String, options: Array[Dictionary]) -> void:
	get_tree().paused = true
	_panel.visible = true
	show_options(title, options)


func show_options(title: String, options: Array[Dictionary]) -> void:
	for child: Node in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	_buttons.clear()
	_title.text = title
	var line: HBoxContainer = null
	for option: Dictionary in options:
		var button: Button = Button.new()
		button.text = String(option.get("text", ""))
		button.icon = option.get("icon", null) as Texture2D
		button.expand_icon = false
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size = row_size
		button.disabled = bool(option.get("disabled", false))
		button.toggle_mode = true
		button.button_pressed = bool(option.get("pressed", false))
		button.pressed.connect(_on_pressed.bind(option.get("value")))
		_buttons.append(button)
		if columns <= 1 or bool(option.get("wide", false)):
			_rows.add_child(button)
			line = null
			continue
		if line == null or line.get_child_count() >= columns:
			line = HBoxContainer.new()
			line.add_theme_constant_override("separation", 6)
			_rows.add_child(line)
		button.custom_minimum_size.x = column_width
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(button)
	var back: Button = Button.new()
	back.text = "Back"
	back.pressed.connect(close)
	_rows.add_child(back)


## The option rows in order (for tests).
func get_buttons() -> Array[Button]:
	return _buttons


func close() -> void:
	if not is_open():
		return
	_panel.visible = false
	get_tree().paused = false
	closed.emit()


func _exit_tree() -> void:
	if is_open():
		get_tree().paused = false


func _on_pressed(value: Variant) -> void:
	chosen.emit(value)
	if not keep_open:
		close()


func _build() -> void:
	_panel = ColorRect.new()
	(_panel as ColorRect).color = Color(0.0, 0.0, 0.0, 0.75)
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_panel)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(center)
	var frame: PanelContainer = PanelContainer.new()
	var style: StyleBoxTexture = StyleBoxTexture.new()
	style.texture = panel_texture
	for side: int in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_texture_margin(side, 8.0)
		style.set_content_margin(side, 14.0)
	frame.add_theme_stylebox_override("panel", style)
	center.add_child(frame)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	frame.add_child(box)
	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_title)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 6)
	box.add_child(_rows)


func _unhandled_input(event: InputEvent) -> void:
	if is_open() and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_open():
		close()
