class_name BladePattern
extends BossPattern
## A fan of ghost blades (stage 55, the Ghost Knight): he cocks his sword (its path lines
## show on the floor), then sweeps it and count blades fly out across spread_degrees
## towards the player at blade_speed, each until a wall or a target stops it. A later
## volley flies volley_delay after, turned by half the gap between blades.

@export var count: int = 5
@export var spread_degrees: float = 70.0
@export var blade_speed: float = 150.0
@export var max_range: float = 260.0
@export var blade_radius: float = 6.0
@export var volleys: int = 1
@export var volley_delay: float = 0.6
@export_group("Boss frames")
## Frame of the cast animation held while the paths show (the sword cocked).
@export var cocked_frame: int = 3
@export_group("Blade look")
## The flying blade (square frames, flying right) and its burst where it stops.
@export var blade_texture: Texture2D
@export var blade_frames: int = 4
@export var blade_fps: float = 12.0
@export var hit_texture: Texture2D
@export var hit_frames: int = 4


func cast(host: Node, origin: Vector2, target: Vector2, caster: Node, source_id: StringName,
		damage_scale: float, target_mask: int, _rng: RandomNumberGenerator) -> Array[BossHazard]:
	var level: Level = host.get_tree().get_first_node_in_group(Level.GROUP) as Level if host.is_inside_tree() else null
	Sound.play_at(warn_sound, origin)
	var made: Array[BossHazard] = []
	var aim: float = origin.angle_to_point(target)
	var spread: float = deg_to_rad(spread_degrees)
	var step: float = spread / maxi(count - 1, 1)
	for volley in maxi(volleys, 1):
		var turn: float = step * 0.5 * (volley % 2)
		for i in maxi(count, 1):
			var angle: float = aim + turn + (step * i - spread * 0.5 if count > 1 else 0.0)
			var blade: BladeHazard = BladeHazard.new()
			blade.setup(self, scaled_damage(damage_scale), caster, source_id, target_mask, volley_delay * volley)
			blade.leads = volley == 0 and i == 0
			BossHazard.place(blade, host, origin)
			blade.rotation = angle
			blade.length = BossHazard.reach_on(level, origin, angle, max_range)
			made.append(blade)
	if not made.is_empty():
		(made[0] as BladeHazard).hold_pose()
	return made


func get_duration() -> float:
	return warn_time + volley_delay * (maxi(volleys, 1) - 1) + 0.35
