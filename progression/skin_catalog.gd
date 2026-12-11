class_name SkinCatalog
extends Resource
## Every skin the mirror offers (stage 56), the hero's own first.

const SHADER: Shader = preload("res://actors/player/palette_swap.gdshader")
const MAX_COLORS: int = 16

@export var skins: Array[SkinData] = []


func get_by_id(skin_id: StringName) -> SkinData:
	for skin: SkinData in skins:
		if skin.id == skin_id:
			return skin
	return null


## Dresses a hero's sprite in a skin: its frames (or keeps default_frames) and its
## recolour as a material (or none).
static func apply(skin: SkinData, sprite: AnimatedSprite2D, default_frames: SpriteFrames) -> void:
	if sprite == null:
		return
	var frames: SpriteFrames = skin.sprite_frames if skin != null and skin.sprite_frames != null else default_frames
	if frames != null and sprite.sprite_frames != frames:
		var playing: StringName = sprite.animation
		sprite.sprite_frames = frames
		if frames.has_animation(playing):
			sprite.play(playing)
	sprite.material = make_material(skin)


## The recolour material of a skin, or null.
static func make_material(skin: SkinData) -> ShaderMaterial:
	if skin == null or not skin.is_recolor():
		return null
	var count: int = mini(mini(skin.recolor_from.size(), skin.recolor_to.size()), MAX_COLORS)
	var from: Array[Color] = []
	var to: Array[Color] = []
	for i in MAX_COLORS:
		from.append(skin.recolor_from[i] if i < count else Color.BLACK)
		to.append(skin.recolor_to[i] if i < count else Color.BLACK)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter(&"from_colors", from)
	material.set_shader_parameter(&"to_colors", to)
	material.set_shader_parameter(&"count", count)
	return material
