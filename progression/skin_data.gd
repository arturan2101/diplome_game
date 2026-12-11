class_name SkinData
extends Resource
## A look for the hero (stage 56), bought with ruin shards at the camp's mirror: another
## character (its own sprite_frames with every animation the hero's art has) or the
## hero recoloured (each colour of recolor_from drawn as the one of recolor_to).
## Only the look changes, never the game.

@export var id: StringName = &""
@export var display_name: String = ""
## Price in ruin shards; 0 = owned from the start.
@export var price: int = 0
## Another character's animations; null = the hero's own.
@export var sprite_frames: SpriteFrames
## The recolour (at most PaletteSwap.MAX_COLORS colours), applied over sprite_frames.
@export var recolor_from: PackedColorArray = PackedColorArray()
@export var recolor_to: PackedColorArray = PackedColorArray()
## Shown on the mirror's row.
@export var icon: Texture2D


func is_recolor() -> bool:
	return not recolor_from.is_empty()
