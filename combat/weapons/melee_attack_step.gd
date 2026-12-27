class_name MeleeAttackStep
extends Resource
## One hit of a melee combo. MeleeWeaponData holds a list of these,
## so every hit of a combo can have its own numbers.

## Damage dealt to each target hit by this step.
@export var damage: int = 10
## Hit distance from the wielder's centre, in pixels.
@export var reach: float = 24.0
## Full width of the swing arc in degrees, centred on the attack direction.
@export_range(10.0, 340.0) var arc_degrees: float = 120.0
## How long this step can hit targets, in seconds.
@export var duration: float = 0.12
## Pause after the hit window before the next step can start, in seconds.
@export var recovery: float = 0.15
## Speed in pixels per second given to each target, away from the wielder. 0 = no knockback.
@export var knockback: float = 0.0
## Seconds between the press and the hit window (the war hammer, stage 64); 0 = at once.
@export var windup: float = 0.0
## Seconds an enemy hit by this step is stunned (bosses and the golem are not); 0 = none.
@export var stun: float = 0.0
@export_group("Look")
## Picture of the swing: a strip of frames centred on the wielder, pointing right,
## played over the hit window; null = the placeholder arc drawn in code.
@export var slash: Texture2D
@export var slash_frames: int = 3
## The reach the picture was drawn for (it is scaled to this step's reach).
@export var slash_reach: float = 24.0
## Mirrored, for the swing back.
@export var slash_flip: bool = false
## True: the wielder is in the middle of each frame (sword, daggers). False: at
## slash_pivot, in pixels from the frame's top-left corner (the spear's thrust starts at
## the left edge).
@export var slash_centered: bool = true
@export var slash_pivot: Vector2 = Vector2.ZERO
## A strip played once on the floor round the wielder as the hit window opens (the
## hammer's slam), its frames, speed and the reach it was drawn for; null = none. A step
## with it needs no slash picture.
@export var ground_effect: Texture2D
@export var ground_effect_frames: int = 6
@export var ground_effect_fps: float = 14.0
@export var ground_effect_reach: float = 36.0
