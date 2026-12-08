class_name CrackPattern
extends BossPattern
## Lava cracks running over the floor (stage 55, the Flame Smith's hammer): from the boss
## a crack runs cell by cell towards where the player stood, branching off to the sides
## every few cells, until a wall or max_cells. Each cell glows warn_lead before it bursts
## open and burns burn_time. With cracks above 1 they fan out spread_degrees round the aim.

@export var step_time: float = 0.07
@export var max_cells: int = 22
@export var branch_every: int = 5
@export var branch_length: int = 4
@export var burn_time: float = 1.6
@export var warn_lead: float = 0.35
@export var cracks: int = 1
@export var spread_degrees: float = 50.0
## The crack's art opens once and stays open (true) instead of looping.
@export var opens_once: bool = true


func cast(host: Node, origin: Vector2, target: Vector2, caster: Node, source_id: StringName,
		damage_scale: float, target_mask: int, _rng: RandomNumberGenerator) -> Array[BossHazard]:
	var level: Level = host.get_tree().get_first_node_in_group(Level.GROUP) as Level if host.is_inside_tree() else null
	if level == null or level.grid == null:
		return []
	Sound.play_at(warn_sound, origin)
	var cells: CellHazard = CellHazard.make(self, host, level, scaled_damage(damage_scale), caster, source_id,
			target_mask, warn_lead)
	cells.strike_loops = not opens_once
	var aim: float = origin.angle_to_point(target)
	for i in maxi(cracks, 1):
		var angle: float = aim
		if cracks > 1:
			angle += deg_to_rad(spread_degrees) * (float(i) / (cracks - 1) - 0.5)
		_run(cells, level, origin, angle, max_cells, 0.0, true)
	return [cells] as Array[BossHazard]


## One crack from a point along an angle: its cells' burn times, and its branches.
func _run(cells: CellHazard, level: Level, from: Vector2, angle: float, length: int, start: float, branches: bool) -> void:
	var tile: float = float(level.theme.tile_size)
	var step: Vector2 = Vector2.from_angle(angle) * tile
	var at: Vector2 = from
	var side: float = 1.0
	for i in length:
		at += step
		var cell: Vector2i = level.cell_at(at)
		if not level.grid.is_walkable(cell):
			return
		var when: float = start + step_time * i
		# The art runs left to right: turned to the nearer of across or down.
		cells.burn(cell, when, when + burn_time, 0.0 if absf(step.x) >= absf(step.y) else PI * 0.5)
		if branches and branch_every > 0 and (i + 1) % branch_every == 0:
			_run(cells, level, at, angle + side * PI * 0.25, branch_length, when + step_time, false)
			side = -side


func get_duration() -> float:
	return warn_time + step_time * max_cells + burn_time
