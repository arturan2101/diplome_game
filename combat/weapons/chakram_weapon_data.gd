class_name ChakramWeaponData
extends WeaponData
## Parameters of a chakram (stage 64): a press throws the disc; it flies out, turns at the
## end of its range or at a wall and comes back to the hand, cutting everyone on the way,
## each enemy once out and once back. The next throw waits until it is caught.
## The behaviour lives in ChakramWeapon, the flying disc is a ChakramDisc.

## Damage of every cut.
@export var damage: int = 11
## How far it flies out, and its speed out and back, in pixels (a second).
@export var throw_range: float = 116.0
@export var throw_speed: float = 280.0
@export var return_speed: float = 330.0
## Seconds after the catch before the next throw.
@export var catch_time: float = 0.12
## Radius in which the disc cuts, and in which the hand catches it.
@export var cut_radius: float = 8.0
@export var catch_radius: float = 8.0
## Spinning disc: a strip of frames.
@export var disc_texture: Texture2D
@export var disc_frames: int = 4
@export var disc_fps: float = 16.0
@export var catch_sound: StringName = &""


func get_card_stats(damage_bonus: float = 1.0) -> Array[Dictionary]:
	var hit: int = roundi(damage * get_damage_multiplier() * damage_bonus)
	var trip: float = throw_range / throw_speed + throw_range / return_speed + catch_time / get_attack_speed_multiplier()
	var stats: Array[Dictionary] = [
		card_line("Damage", hit, "%d x2" % hit),
		card_line("Trip", -trip, "%s s" % _short(trip)),
		card_line("Range", throw_range, str(roundi(throw_range))),
	]
	stats.append_array(super(damage_bonus))
	return stats
