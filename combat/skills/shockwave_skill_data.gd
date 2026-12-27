class_name ShockwaveSkillData
extends SkillData
## Parameters of the shockwave (stage 64): a blow on the ground that hurts, pushes and
## stuns every enemy around the hero and stops the enemy projectiles it reaches.

@export var radius: float = 52.0
@export var damage: int = 6
## Speed the enemies are pushed away with, and seconds they are stunned (bosses and the
## golem are not).
@export var knockback: float = 200.0
@export var stun_time: float = 0.7
## Seconds of invulnerability as it strikes.
@export var invulnerability: float = 0.15
## The ring on the floor: a strip played once, and the radius it was drawn for.
@export var ring: Texture2D
@export var ring_frames: int = 6
@export var ring_fps: float = 18.0
@export var ring_radius: float = 52.0
