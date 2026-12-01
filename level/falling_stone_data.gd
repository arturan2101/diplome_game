class_name FallingStoneData
extends Resource
## Numbers of the falling-stone trap of the ruins (stage 54, FallingStone). After a
## section is built the game hides a few loose stones in the ceiling over free floor of
## its rooms (from GameManager.make_hazard_rng, so the section itself is the same as
## without them). When the player comes close, dust trickles down and a shadow shows
## on the floor of that spot; then the stone falls there and hurts whoever stands under
## it. It falls once and leaves rubble you can walk over.

## Damage source in the log.
@export var id: StringName = &"falling_stone"
## Stones per section (from x to y), never in an arena section.
@export var per_section: Vector2i = Vector2i(2, 3)
## Two stones are at least this many cells apart.
@export var min_spacing: int = 5
## No stone this close (cells) to the entrance, the exit portal, an item or an enemy.
@export var clearance: int = 2
## The player this close (pixels) to the spot sets it off.
@export var trigger_radius: float = 16.0
## The fall: a SpellZone that lands after impact_delay (the warning) and hurts in
## impact_radius. Aimed at target_mask only (the player), so enemies are not hurt.
@export var drop: ZoneData
@export_flags_2d_physics var target_mask: int = 8
@export_flags_2d_physics var wall_mask: int = 1
@export_group("Look")
## Sound when it is set off (dust and pebbles) and the rubble left after the fall.
@export var trigger_sound: StringName = &"pit_fall"
@export var frames: SpriteFrames
@export var rubble_animation: StringName = &"falling_stone_rubble"
## Seconds the rubble lies (the last part fading).
@export var rubble_time: float = 6.0
