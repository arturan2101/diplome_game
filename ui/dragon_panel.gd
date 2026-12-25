class_name DragonPanel
extends Control
## The dragon's four essence bars in the HUD (stage 60, ExperimentConfig.dragon_core):
## one upright bar per element in its colour, marks at the level thresholds, a frame
## around the breathed element, the two fusing bars blinking, and two lines of text
## under them: the fusion's time left or the switch cooldown, and the remembered spell
## of the last fusion in its colour (stage 61, a chain waits for it). Drawn in code
## (placeholder, no sprites); the Hud makes it in bind_dragon().

@export var bar_size: Vector2 = Vector2(6.0, 22.0)
@export var bar_gap: float = 3.0
@export var back_color: Color = Color(0.0, 0.0, 0.0, 0.55)
@export var mark_color: Color = Color(1.0, 1.0, 1.0, 0.45)
@export var selected_color: Color = Color(1.0, 1.0, 1.0, 1.0)
## Blinks per second of the two fusing bars.
@export var blink_rate: float = 4.0
## A bar under the first level is drawn this much darker (the dragon cannot breathe it).
@export var weak_darken: float = 0.45
@export var text_color: Color = Color(1.0, 1.0, 1.0, 0.9)
@export var text_size: int = 8
@export var text_gap: float = 2.0

var dragon: Dragon = null
var _age: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func bind(target: Dragon) -> void:
	dragon = target
	var count: int = target.config.elements.size()
	custom_minimum_size = Vector2(count * bar_size.x + (count - 1) * bar_gap, bar_size.y + 2.0 * (text_gap + text_size))
	size = custom_minimum_size
	queue_redraw()


func _process(delta: float) -> void:
	_age += delta
	queue_redraw()


## The status line: "Fusion 12s" ("Chain 12s" when it spent the memory), "Switch 4s"
## or "".
func status_text() -> String:
	if dragon == null or dragon.essence == null:
		return ""
	var essence: DragonEssence = dragon.essence
	if essence.is_fusing():
		return ("Chain %ds" if essence.is_chained_fusion() else "Fusion %ds") % ceili(essence.fusion_time_left())
	if essence.switch_time_left() > 0.0:
		return "Switch %ds" % ceili(essence.switch_time_left())
	return ""


## The memory line: "Mem Lava" while a fusion's spell is remembered, else "".
func memory_text() -> String:
	if dragon == null or dragon.essence == null or dragon.essence.fusion_memory() == null:
		return ""
	return "Mem %s" % dragon.essence.fusion_memory().display_name


func _draw() -> void:
	if dragon == null or dragon.essence == null:
		return
	var config: DragonConfig = dragon.config
	var essence: DragonEssence = dragon.essence
	var selected: int = essence.breath_index()
	var pair: Array[StringName] = essence.fusion_pair()
	var blink_on: bool = int(_age * blink_rate * 2.0) % 2 == 0
	for i in config.elements.size():
		var rect := Rect2(Vector2(i * (bar_size.x + bar_gap), 0.0), bar_size)
		draw_rect(rect, back_color)
		var fill: float = clampf(essence.fills[i] / config.max_fill, 0.0, 1.0)
		var color: Color = config.color_of(i)
		if essence.fills[i] < config.switch_threshold():
			color = color.darkened(weak_darken)
		var fusing: bool = pair.has(config.elements[i])
		if fusing and not blink_on:
			color = color.lightened(0.5)
		var height: float = rect.size.y * fill
		draw_rect(Rect2(rect.position.x, rect.end.y - height, rect.size.x, height), color)
		for threshold: float in config.level_thresholds:
			if threshold >= config.max_fill:
				continue
			var y: float = rect.end.y - rect.size.y * threshold / config.max_fill
			draw_line(Vector2(rect.position.x, y), Vector2(rect.end.x, y), mark_color)
		if i == selected or fusing:
			draw_rect(rect.grow(1.0), selected_color, false, 1.0)
	var font: Font = get_theme_font(&"font", &"Label")
	var line_y: float = bar_size.y + text_gap + text_size
	var text: String = status_text()
	if not text.is_empty():
		draw_string(font, Vector2(0.0, line_y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, text_color)
	var memory: String = memory_text()
	if not memory.is_empty():
		draw_string(font, Vector2(0.0, line_y + text_gap + text_size), memory, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size,
				essence.fusion_memory().color)
