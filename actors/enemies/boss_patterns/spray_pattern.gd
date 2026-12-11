class_name SprayPattern
extends BossPattern
## A spray of sand (stage 55, the Sand Scorpion): a fan in front of the boss towards the
## player lights up on the floor (half_angle_degrees each side, radius long, cut short by
## walls), the boss digs its pincers in, then flings the sand: for active_time everything
## in the fan is hit.

@export var radius: float = 96.0
@export var half_angle_degrees: float = 32.0
@export var active_time: float = 0.3
@export_group("Boss frames")
## Frame of the cast animation held while the fan shows (the pincers dug in).
@export var dug_frame: int = 3
@export_group("Sand look")
## Square frames played once (flying right from spray_origin in the frame), tiled at their
## own size along the fan; spray_art_length is how far the sand flies in one frame strip.
@export var spray_texture: Texture2D
@export var spray_frames: int = 5
@export var spray_fps: float = 14.0
@export var spray_origin: Vector2 = Vector2(2.0, 16.0)
@export var spray_art_length: float = 28.0
@export var sand_color: Color = Color(0.78, 0.64, 0.42, 1.0)


func cast(host: Node, origin: Vector2, target: Vector2, caster: Node, source_id: StringName,
		damage_scale: float, target_mask: int, _rng: RandomNumberGenerator) -> Array[BossHazard]:
	var level: Level = host.get_tree().get_first_node_in_group(Level.GROUP) as Level if host.is_inside_tree() else null
	Sound.play_at(warn_sound, origin)
	var spray: SprayHazard = SprayHazard.new()
	spray.setup(self, scaled_damage(damage_scale), caster, source_id, target_mask)
	BossHazard.place(spray, host, origin)
	spray.rotation = origin.angle_to_point(target) if origin.distance_to(target) > 1.0 else PI * 0.5
	spray.shape_fan(level)
	return [spray] as Array[BossHazard]


func get_duration() -> float:
	return warn_time + active_time + 0.2
