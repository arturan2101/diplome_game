class_name DragonWalkData
extends DragonFlightData
## How a dragon that walks goes about the hero (stage 72, DragonWalk): the area it strolls
## in and the leash are DragonFlightData's (roam_radius, leash); the rest is here.

## Speeds: strolling, and at most when it catches up with the hero (the hero does 90).
@export var walk_speed: float = 38.0
@export var run_speed: float = 135.0
@export var acceleration: float = 420.0
## Seconds it stands between two strolls.
@export var rest_time: float = 1.6
## A new way over the floor is looked for this often while it follows the hero.
@export var repath_time: float = 0.25
## Without a way over the floor for lost_time, or this far from the hero, it leaps over
## with its wings, at leap_speed and up to leap_height.
@export var lost_time: float = 0.4
@export var leap_distance: float = 260.0
@export var leap_speed: float = 230.0
@export var leap_height: float = 14.0
## How far the middle of the picture is above the dragon's place on the floor.
@export var body_lift: float = 9.0
