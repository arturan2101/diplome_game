class_name AmbushPattern
extends BossPattern
## Ambush from under the sand (stage 55, the Sand Scorpion): it burrows (nothing can hit
## it), a mound of sand crawls after the player at mound_speed for at most travel_time
## (the mound's path is the warning to run from), stops, marks its spot for warn_time and
## bursts up there, hurting all round. A later ambush sinks again and crawls anew.
## Unlike the Sun Pharaoh's burrow, the way it comes is seen.

@export var ambushes: int = 1
@export var mound_speed: float = 70.0
@export var travel_time: float = 1.6
## It stops crawling this close to the player.
@export var stop_distance: float = 4.0
@export var emerge_radius: float = 30.0
## Seconds sinking again before a later ambush.
@export var sink_time: float = 0.6
@export var emerge_animation: StringName = &"emerge"
@export_group("Boss frames")
## Frame of the cast (burrow) animation it is gone on.
@export var gone_frame: int = 5
@export_group("Look")
## The crawling mound (square frames, moving up the frame), turned along its way.
@export var mound_texture: Texture2D
@export var mound_frames: int = 4
@export var mound_fps: float = 10.0
## The burst of sand (square frames, once) with its floor point.
@export var burst_texture: Texture2D
@export var burst_frames: int = 6
@export var burst_fps: float = 12.0
@export var burst_pivot: Vector2 = Vector2(32.0, 40.0)


func cast(host: Node, origin: Vector2, _target: Vector2, caster: Node, source_id: StringName,
		damage_scale: float, target_mask: int, _rng: RandomNumberGenerator) -> Array[BossHazard]:
	Sound.play_at(warn_sound, origin)
	var ambush: AmbushHazard = AmbushHazard.new()
	ambush.setup(self, scaled_damage(damage_scale), caster, source_id, target_mask)
	BossHazard.place(ambush, host, origin)
	ambush.dive(origin)
	return [ambush] as Array[BossHazard]


func get_duration() -> float:
	var one: float = travel_time + warn_time
	return one + (maxi(ambushes, 1) - 1) * (sink_time + one) + 0.5
