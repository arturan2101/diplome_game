class_name FireballData
extends SpellData
## Fireball: flies straight and explodes on the first enemy or wall, or at the end of
## its range, hurting every enemy in the blast that is not behind a wall.

## Damage of the blast at levels 1, 2, 3.
@export var damage: PackedInt32Array = PackedInt32Array([20, 28, 36])
## Blast radius in pixels at levels 1, 2, 3.
@export var radius: PackedFloat32Array = PackedFloat32Array([24.0, 30.0, 36.0])
## Flight speed in pixels per second and range in pixels.
@export var speed: float = 220.0
@export var max_range: float = 200.0
## Sound of the blast (stage 46).
@export var explode_sound: StringName = &""
## Push away from the centre of the blast, pixels per second.
@export var knockback: float = 150.0
## The flying ball (root node is a Fireball).
@export var projectile_scene: PackedScene
## Seconds the blast stays drawn.
@export var blast_time: float = 0.25
## The plasma (stage 40): the ball flies through enemies, hurting each one it passes
## with the full damage, and bursts only at a wall or at the end of its range (the
## burst spares the enemies it already went through).
@export var pierce: bool = false
@export_group("Look")
## The look turns with the flight (a ball with a tail); off for round looks (steam).
@export var rotate_look: bool = true
## Size of the flying look (1 = the art's own size).
@export var look_scale: float = 1.0
## At the blast the look grows to the blast's size and fades out (a cloud of steam);
## off = the look disappears and the blast is drawn as a flash in the spell's colour.
@export var blast_look: bool = false
## Burning ground the ball leaves behind (an animation in frames) from this level on;
## &"" = none. Only a look: it does not hurt.
@export var trail_animation: StringName = &""
@export var trail_min_level: int = 3
## Pixels between two flames of the trail and seconds one flame burns.
@export var trail_spacing: float = 10.0
@export var trail_time: float = 0.5
## Stage 57 (the element v3 looks): the ball flies as the level's flight animation (one
## entry = every level) and the level's animation is the burst where it pops: played
## once at the blast, at the ball's flight height, its pixel blast_pivot on the blast's
## centre, scaled from blast_look_radius (the art's radius at each level; empty = the
## art's own size) to the blast's radius. Both come from art_frames (null = frames;
## the fireball keeps its trail in frames). Empty = one animation for the flight and
## the blast, as before.
@export var flight_animations: Array[StringName] = []
@export var art_frames: SpriteFrames
@export var blast_pivot: Vector2 = Vector2.ZERO
@export var blast_look_radius: PackedFloat32Array = PackedFloat32Array()


## The frames of the flight and the burst.
func flight_frames() -> SpriteFrames:
	return art_frames if art_frames != null else frames


## The flight animation at a level, &"" without one (or without that art).
func flight_at(level: int) -> StringName:
	return _named(flight_animations, level)


## The burst at a level (the level's animation in flight_frames()), &"" without one.
func blast_at(level: int) -> StringName:
	return _named(level_animations, level)


## The burst's scale at a level: the blast's radius over the art's (1 = own size).
func blast_scale_at(level: int) -> float:
	var art_radius: float = float_at(blast_look_radius, level)
	return float_at(radius, level) / art_radius if art_radius > 0.0 else 1.0


func _named(names: Array[StringName], level: int) -> StringName:
	var art: SpriteFrames = flight_frames()
	if names.is_empty() or art == null:
		return &""
	var animation: StringName = names[clampi(level, 1, names.size()) - 1]
	return animation if art.has_animation(animation) else &""


func power_at(level: int) -> float:
	return float(int_at(damage, level))


func card_damage(level: int) -> int:
	return int_at(damage, level)
