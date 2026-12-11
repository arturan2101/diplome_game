class_name BlinkPattern
extends BossPattern
## Vanish and appear (stage 55, the Ghost Knight): he dissolves into mist (nothing can
## hit him), a mark shows behind the player, and he forms there and cuts all round
## himself as he becomes whole. A later blink dissolves again and marks the player's new
## back.

@export var blinks: int = 1
## How far behind the player (away from where the boss stood) he appears.
@export var behind_distance: float = 28.0
@export var slash_radius: float = 34.0
## Seconds of the appear animation; it ends with the cut.
@export var appear_time: float = 0.6
@export var appear_animation: StringName = &"appear"
## A later blink: seconds dissolving again, then its mark shows next_warn_time.
@export var vanish_time: float = 0.6
@export var next_warn_time: float = 0.9
@export_group("Boss frames")
## Frame of the cast (vanish) animation he is gone on.
@export var gone_frame: int = 5
@export_group("Cut look")
## The cut: a pale ring sweeping out to slash_radius (slash_color), and square frames
## played once at their own size at slash_bursts points round it.
@export var slash_color: Color = Color(0.85, 0.98, 1.0, 0.9)
@export var slash_texture: Texture2D
@export var slash_frames: int = 4
@export var slash_fps: float = 14.0
@export var slash_bursts: int = 6


func cast(host: Node, origin: Vector2, target: Vector2, caster: Node, source_id: StringName,
		damage_scale: float, target_mask: int, _rng: RandomNumberGenerator) -> Array[BossHazard]:
	Sound.play_at(warn_sound, origin)
	var blink: BlinkHazard = BlinkHazard.new()
	blink.setup(self, scaled_damage(damage_scale), caster, source_id, target_mask)
	BossHazard.place(blink, host, origin)
	blink.begin(origin, target)
	return [blink] as Array[BossHazard]


func get_duration() -> float:
	return warn_time + (maxi(blinks, 1) - 1) * (vanish_time + next_warn_time) + 0.4
