class_name DragonFlightData
extends Resource
## How a dragon flies about the hero (stage 70, DragonFlight): one set of numbers for the
## small dragon and one for the big dragon of a fusion, which makes wider and slower arcs.

## The middle of the dragon's roaming, from the hero (above the head).
@export var roam_offset: Vector2 = Vector2(0.0, -20.0)
## Half the width and height of the area it roams, and how fast it goes round it, radians
## per second.
@export var roam_radius: Vector2 = Vector2(36.0, 18.0)
@export var roam_speed: float = 1.1
## The hero may walk this far before the area moves after them, and the share of the gap
## beyond it closed per second.
@export var leash: float = 18.0
@export var catch_up_rate: float = 5.0
## Inertia: about the seconds the dragon needs to reach a point it steers to; and the same
## when it hurries to a spot it can breathe from.
@export var steer_time: float = 0.3
@export var hurry_time: float = 0.18
## The flight shadow: a dark ellipse this far under the dragon's centre.
@export var shadow_size: Vector2 = Vector2(14.0, 4.0)
@export var shadow_drop: float = 22.0
