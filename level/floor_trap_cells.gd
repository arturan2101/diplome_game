class_name FloorTrapCells
extends RefCounted
## Where the floor traps a style adds after a section is built go (the fungal
## puffballs, stage 48; the falling stones of the ruins, stage 54): plain floor inside
## the rooms of the main path but the first (the player starts there), never in an
## arena section, with plain floor all round (never in a doorway or against a wall),
## away from the entrance, the exit portal, the items and the enemies, and min_spacing
## apart. Picked with rng from the candidates in a fixed order, so the same section and
## seed give the same cells.


## count: how many (from x to y); clearance: cells kept from the entrance, the portal,
## items and enemies; min_spacing: cells between two traps.
static func pick(layout: SectionLayout, count: Vector2i, min_spacing: int, clearance: int,
		rng: RandomNumberGenerator) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	if layout.arena_room >= 0:
		return cells
	var keep_away: Array[Vector2i] = [layout.entrance]
	keep_away.append_array(SectionBuilder.gate_footprint(layout.exit))
	for entry: Dictionary in layout.items + layout.enemies:
		keep_away.append(entry["cell"])
	var candidates: Array[Vector2i] = []
	for room in range(1, mini(layout.path_room_count, layout.room_rects.size())):
		var rect: Rect2i = layout.room_rects[room]
		for y in range(rect.position.y, rect.end.y):
			for x in range(rect.position.x, rect.end.x):
				var cell: Vector2i = Vector2i(x, y)
				if _open_all_round(layout.grid, cell) and not _near_any(cell, keep_away, clearance):
					candidates.append(cell)
	var wanted: int = rng.randi_range(count.x, count.y)
	while cells.size() < wanted and not candidates.is_empty():
		var cell: Vector2i = candidates[rng.randi_range(0, candidates.size() - 1)]
		cells.append(cell)
		candidates = candidates.filter(func(other: Vector2i) -> bool:
			return maxi(absi(other.x - cell.x), absi(other.y - cell.y)) >= min_spacing)
	return cells


static func _open_all_round(grid: LevelGrid, cell: Vector2i) -> bool:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if not grid.is_floor(cell + Vector2i(dx, dy)):
				return false
	return true


static func _near_any(cell: Vector2i, others: Array[Vector2i], distance: int) -> bool:
	for other: Vector2i in others:
		if maxi(absi(other.x - cell.x), absi(other.y - cell.y)) <= distance:
			return true
	return false
