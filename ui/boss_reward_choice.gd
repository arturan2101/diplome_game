class_name BossRewardChoice
extends CanvasLayer
## Modal screen after a boss falls (stage 55, step 3c): one button per offered reward;
## the player must take one. Built in code like the altar's screen. The game is paused
## while it is open; the screen itself keeps working (process mode Always).

## Emitted when a reward is taken.
signal chosen(reward: BossRewardData)

@export var panel_texture: Texture2D = preload("res://assets/art/ui/skill_panel.png")
@export var choice_size: Vector2 = Vector2(130.0, 56.0)

var _panel: Control = null
var _choices: HBoxContainer = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 20
	_build()
	_panel.visible = false


func is_open() -> bool:
	return _panel.visible


## Freed while open (the run ended under it): the pause must not outlive the screen.
func _exit_tree() -> void:
	if is_open():
		get_tree().paused = false


func open(rewards: Array[BossRewardData]) -> void:
	for child: Node in _choices.get_children():
		_choices.remove_child(child)
		child.queue_free()
	for reward: BossRewardData in rewards:
		var button: Button = Button.new()
		button.text = reward.title
		button.icon = reward.icon
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		button.custom_minimum_size = choice_size
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.pressed.connect(_on_chosen.bind(reward))
		_choices.add_child(button)
	get_tree().paused = true
	_panel.visible = true
	if _choices.get_child_count() > 0:
		(_choices.get_child(0) as Button).grab_focus()


## The buttons shown now. For tests.
func get_buttons() -> Array[Button]:
	var buttons: Array[Button] = []
	for child: Node in _choices.get_children():
		if child is Button and not child.is_queued_for_deletion():
			buttons.append(child as Button)
	return buttons


func _on_chosen(reward: BossRewardData) -> void:
	_panel.visible = false
	get_tree().paused = false
	chosen.emit(reward)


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
	box.add_theme_constant_override("separation", 10)
	frame.add_child(box)
	var title: Label = Label.new()
	title.text = "Choose a reward"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	_choices = HBoxContainer.new()
	_choices.add_theme_constant_override("separation", 8)
	box.add_child(_choices)
