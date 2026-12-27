class_name DragonPanel
extends Control
## The dragon's four essence bars in the HUD (stage 60, ExperimentConfig.dragon_core):
## a ring with one arc per element (fire on top, water right, earth below, air left) that
## fills up in its colour, marks at the level thresholds, a glowing frame around the
## breathed element, the two fusing arcs blinking, the dragon's face in the middle, and
## two lines of text beside it: the fusion's time left or the switch cooldown, and the remembered spell
## of the last fusion in its colour (stage 61, a chain waits for it). The Hud makes it in bind_dragon().

const RING_SIZE: Vector2 = Vector2(44.0, 44.0)
const PORTRAIT_SIZE: float = 24.0
## Where each element's arc lies in the ring's picture, in the order of
## DragonConfig.elements (the columns of ring_fill and ring_glow).
const ARCS: Array[Rect2] = [Rect2(10.0, 3.0, 24.0, 6.0), Rect2(35.0, 10.0, 6.0, 24.0),
		Rect2(3.0, 10.0, 6.0, 24.0), Rect2(10.0, 35.0, 24.0, 6.0)]

@export var ring: Texture2D = preload("res://assets/art/ui/dragon_ring.png")
@export var ring_fill: Texture2D = preload("res://assets/art/ui/dragon_ring_fill.png")
@export var ring_glow: Texture2D = preload("res://assets/art/ui/dragon_ring_glow.png")
## Faces: columns = elements, rows = DragonConfig.looks.
@export var portraits: Texture2D = preload("res://assets/art/ui/dragon_portraits.png")
@export var mark_color: Color = Color(1.0, 1.0, 1.0, 0.45)
## Blinks per second of the two fusing arcs.
@export var blink_rate: float = 4.0
## An arc under the first level is drawn this much darker (the dragon cannot breathe it).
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
	custom_minimum_size = RING_SIZE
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
	draw_texture(ring, Vector2.ZERO)
	_draw_portrait(selected, config.look)
	for i in mini(config.elements.size(), ARCS.size()):
		var share: float = clampf(essence.fills[i] / config.max_fill, 0.0, 1.0)
		var tint: Color = Color.WHITE if essence.fills[i] >= config.switch_threshold() else Color.WHITE.darkened(weak_darken)
		_draw_fill(i, share, tint)
		for threshold: float in config.level_thresholds:
			if threshold < config.max_fill:
				_draw_mark(i, threshold / config.max_fill)
		var fusing: bool = pair.has(config.elements[i])
		if (fusing and blink_on) or (not essence.is_fusing() and i == selected):
			draw_texture_rect_region(ring_glow, Rect2(Vector2.ZERO, RING_SIZE), Rect2(Vector2(i * RING_SIZE.x, 0.0), RING_SIZE))
	var font: Font = get_theme_font(&"font", &"Label")
	var left: float = RING_SIZE.x + text_gap
	var text: String = status_text()
	if not text.is_empty():
		draw_string(font, Vector2(left, RING_SIZE.y * 0.5 - text_gap), text, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, text_color)
	var memory: String = memory_text()
	if not memory.is_empty():
		draw_string(font, Vector2(left, RING_SIZE.y * 0.5 + text_size), memory, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size,
				essence.fusion_memory().color)


## The dragon's face in the middle, in the look of the breathed element (greyed while it
## breathes none).
func _draw_portrait(element: int, look: int) -> void:
	var region: Rect2 = Rect2(Vector2(maxi(element, 0), look) * PORTRAIT_SIZE, Vector2(PORTRAIT_SIZE, PORTRAIT_SIZE))
	draw_texture_rect_region(portraits, Rect2((RING_SIZE - region.size) * 0.5, region.size), region,
			Color.WHITE if element >= 0 else Color.WHITE.darkened(weak_darken))


## An element's arc filled to a share: the top and bottom arcs from the left, the side
## arcs from below.
func _draw_fill(index: int, share: float, tint: Color) -> void:
	var arc: Rect2 = ARCS[index]
	if arc.size.x > arc.size.y:
		arc.size.x = roundf(arc.size.x * share)
	else:
		var height: float = roundf(arc.size.y * share)
		arc.position.y = arc.end.y - height
		arc.size.y = height
	if arc.has_area():
		draw_texture_rect_region(ring_fill, arc, Rect2(arc.position + Vector2(index * RING_SIZE.x, 0.0), arc.size), tint)


## A thin line across an arc where a level begins.
func _draw_mark(index: int, share: float) -> void:
	var arc: Rect2 = ARCS[index]
	if arc.size.x > arc.size.y:
		draw_rect(Rect2(arc.position.x + roundf(arc.size.x * share), arc.position.y, 1.0, arc.size.y), mark_color)
	else:
		draw_rect(Rect2(arc.position.x, arc.end.y - roundf(arc.size.y * share), arc.size.x, 1.0), mark_color)
