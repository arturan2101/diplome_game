class_name EliteTraitData
extends Resource
## One trait an elite enemy may carry (stage 66, ExperimentConfig.elite_traits): faster,
## armoured, healing itself with its hits, or bursting when it falls. Every number at its
## default changes nothing, so a trait sets only its own. EliteTrait applies it.

@export var id: StringName = &""
## The sign over its head.
@export var icon: Texture2D
## The ring on the floor round its feet: a looping strip, or null.
@export var ring: Texture2D
@export var ring_frames: int = 4
@export var ring_fps: float = 8.0
## Swift: walking speed, and the pause after a blow, times this.
@export var speed_multiplier: float = 1.0
@export var recovery_multiplier: float = 1.0
## Armoured: share of every hit's damage it takes.
@export_range(0.0, 1.0) var damage_taken: float = 1.0
## Vampiric: share of its maximum health healed by each hit on the player.
@export_range(0.0, 1.0) var heal_share: float = 0.0
## Explosive: a blast where it fell, after the warning; radius 0 = none. The damage grows
## with depth like the enemy's own.
@export var blast_radius: float = 0.0
@export var blast: BossPattern
