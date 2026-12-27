class_name EssenceSpring
extends Interactable
## The spring of the four elements on the merchant's glade (stage 63, only with the
## dragon companion): once per glade the dragon drinks the essence of one element the
## player picks. It is where a run gets an element its floors do not have, so fusions
## and chains can be planned. The game opens the choice and gives the essence.
## Without its pictures: a stone basin with four coloured drops.

## The player asked to use it (the game shows the choice of elements).
signal choice_requested(spring: EssenceSpring)

## The basin (a looping strip) and the dry one; sprite_lift raises the picture so its feet
## stand on the cell.
@export var texture: Texture2D = preload("res://assets/art/level/essence_spring.png")
@export var dry_texture: Texture2D = preload("res://assets/art/level/essence_spring_dry.png")
@export var texture_frames: int = 4
@export var texture_fps: float = 6.0
@export var sprite_lift: float = 8.0
@export var basin_radius: float = 9.0
@export var basin_color: Color = Color(0.42, 0.42, 0.5)
@export var dry_color: Color = Color(0.2, 0.2, 0.25)
@export var drop_radius: float = 2.0
@export var drop_speed: float = 1.5

var config: DragonConfig = null
var is_dry: bool = false
var _age: float = 0.0
var _picture: StripSprite = null


func _ready() -> void:
	super()
	if texture == null:
		return
	_picture = StripSprite.new()
	_picture.name = "Basin"
	_picture.texture = texture
	_picture.hframes = maxi(texture_frames, 1)
	_picture.fps = texture_fps
	_picture.offset = Vector2(0.0, -sprite_lift)
	add_child(_picture)


func get_prompt() -> String:
	return "Let the dragon drink"


func can_interact(_player: Player) -> bool:
	return not is_dry


func interact(_player: Player) -> bool:
	if is_dry:
		return false
	choice_requested.emit(self)
	return true


## The dragon drank: nothing left on this glade.
func dry_up() -> void:
	is_dry = true
	if _picture != null:
		_picture.show_still(dry_texture)
	queue_redraw()


func _process(delta: float) -> void:
	if not is_dry and _picture == null:
		_age += delta
		queue_redraw()


func _draw() -> void:
	if _picture != null:
		return
	draw_circle(Vector2.ZERO, basin_radius, basin_color.darkened(0.4))
	draw_circle(Vector2.ZERO, basin_radius - 1.5, basin_color)
	draw_circle(Vector2.ZERO, basin_radius - 3.5, dry_color)
	if is_dry or config == null:
		return
	var count: int = config.elements.size()
	for i in count:
		var angle: float = _age * drop_speed + TAU * i / count
		draw_circle(Vector2.from_angle(angle) * (basin_radius * 0.4), drop_radius, config.color_of(i))
