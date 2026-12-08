class_name PullPattern
extends BossPattern
## A pull towards the boss (stage 55, the Abyss Siren's song): rings of sound close in on
## her while she sings; then for pull_time everything within radius is dragged towards
## her at pull_speed (less than the player's walk: walking away holds the ground, a dash
## breaks free), and at the end the song bursts round her, hurting within burst_radius.

@export var radius: float = 240.0
@export var pull_speed: float = 55.0
@export var pull_time: float = 2.4
@export var burst_radius: float = 40.0
@export_group("Song look")
## The closing rings drawn with this art (square frames, looping; the ring in the art is
## ring_art_radius pixels from the centre, scaled to each ring); null = plain circles.
@export var ring_texture: Texture2D
@export var ring_frames: int = 4
@export var ring_art_radius: float = 10.5


func cast(host: Node, origin: Vector2, _target: Vector2, caster: Node, source_id: StringName,
		damage_scale: float, target_mask: int, _rng: RandomNumberGenerator) -> Array[BossHazard]:
	Sound.play_at(warn_sound, origin)
	var hazard: PullHazard = PullHazard.new()
	hazard.setup(self, scaled_damage(damage_scale), caster, source_id, target_mask)
	BossHazard.place(hazard, host, origin)
	return [hazard] as Array[BossHazard]


func get_duration() -> float:
	return warn_time + pull_time
