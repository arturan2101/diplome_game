class_name EssenceOrb
extends Node2D
## An orb of essence a fallen enemy drops (stage 60, the dragon companion): waits where
## it fell; when the dragon or its hero (stage 70: the dragon
## roams on its own) comes within orb_magnet_radius it flies to the dragon and gives the
## dragon its essence. While the dragon has no room for it (its bar is full or fusing) it
## stays on the floor, so essence is not wasted (stage 62). Cleared with the section like arrows (Arrow.GROUP). Its
## look is the element's strip (DragonConfig.orb_textures), without one a glowing circle.

## Distance at which the orb reaches the dragon, pixels.
const REACH: float = 4.0

var element: StringName = &""
var amount: float = 0.0
var config: DragonConfig = null
var _age: float = 0.0
var _flying: bool = false
var _picture: StripSprite = null


## A new orb of this element and essence at a world position, added to parent.
static func spawn(parent: Node, at: Vector2, orb_element: StringName, orb_amount: float, dragon_config: DragonConfig) -> EssenceOrb:
	var orb: EssenceOrb = EssenceOrb.new()
	orb.element = orb_element
	orb.amount = orb_amount
	orb.config = dragon_config
	orb.add_to_group(Arrow.GROUP)
	parent.add_child(orb)
	orb.global_position = at
	var texture: Texture2D = dragon_config.orb_texture_of(dragon_config.index_of(orb_element))
	if texture != null:
		orb._picture = StripSprite.new()
		orb._picture.texture = texture
		orb._picture.hframes = maxi(dragon_config.orb_frames, 1)
		orb._picture.fps = dragon_config.orb_fps
		orb.add_child(orb._picture)
	return orb


func _physics_process(delta: float) -> void:
	_age += delta
	queue_redraw()
	if config.orb_lifetime > 0.0 and _age >= config.orb_lifetime and not _flying:
		queue_free()
		return
	var dragon: Dragon = get_tree().get_first_node_in_group(Dragon.GROUP) as Dragon
	if dragon == null:
		return
	if dragon.essence != null and not dragon.essence.can_take(element):
		_flying = false
		return
	var distance: float = global_position.distance_to(dragon.global_position)
	var nearest: float = distance
	if dragon.player != null and is_instance_valid(dragon.player):
		nearest = minf(distance, global_position.distance_to(dragon.player.global_position))
	if nearest <= config.orb_magnet_radius:
		_flying = true
	if not _flying:
		return
	if distance <= REACH + config.orb_speed * delta:
		dragon.collect(element, amount)
		queue_free()
		return
	global_position = global_position.move_toward(dragon.global_position, config.orb_speed * delta)


func is_flying() -> bool:
	return _flying


func _draw() -> void:
	if config == null or _picture != null:
		return
	var color: Color = config.color_of(config.index_of(element))
	var pulse: float = 1.0 + 0.2 * sin(_age * 8.0)
	draw_circle(Vector2.ZERO, config.orb_radius * pulse * 1.8, Color(color, 0.25))
	draw_circle(Vector2.ZERO, config.orb_radius * pulse, color)
