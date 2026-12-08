class_name InfernoPattern
extends BossPattern
## A ring of fire closing in (stage 55, the Ifrit's inferno): the floor catches fire from
## area_radius inwards at close_speed until only a circle of safe_radius round the boss's
## middle is left; it all burns on for hold_time and goes out at once.

@export var area_radius: float = 260.0
@export var safe_radius: float = 48.0
@export var close_speed: float = 60.0
@export var hold_time: float = 1.2
@export var warn_lead: float = 0.5


func cast(host: Node, origin: Vector2, _target: Vector2, caster: Node, source_id: StringName,
		damage_scale: float, target_mask: int, _rng: RandomNumberGenerator) -> Array[BossHazard]:
	var level: Level = host.get_tree().get_first_node_in_group(Level.GROUP) as Level if host.is_inside_tree() else null
	if level == null or level.grid == null:
		return []
	Sound.play_at(warn_sound, origin)
	var cells: CellHazard = CellHazard.make(self, host, level, scaled_damage(damage_scale), caster, source_id,
			target_mask, warn_lead)
	var end: float = close_time() + hold_time
	var center: Vector2i = level.cell_at(origin)
	var span: int = ceili(area_radius / float(level.theme.tile_size))
	for y in range(center.y - span, center.y + span + 1):
		for x in range(center.x - span, center.x + span + 1):
			var cell: Vector2i = Vector2i(x, y)
			var distance: float = level.cell_center(cell).distance_to(origin)
			if not level.grid.is_walkable(cell) or distance <= safe_radius or distance > area_radius:
				continue
			cells.burn(cell, (area_radius - distance) / maxf(close_speed, 1.0), end)
	return [cells] as Array[BossHazard]


func close_time() -> float:
	return (area_radius - safe_radius) / maxf(close_speed, 1.0)


func get_duration() -> float:
	return warn_time + close_time() + hold_time
