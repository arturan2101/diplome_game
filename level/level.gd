class_name Level
extends Node2D
## One section in the scene: draws a LevelGrid with tiles, gives walls their collision,
## and answers questions about the ground (cell types, paths, safe positions).
## Keeps the section clock that drives the timed spikes (TimedSpikeField).
## Actors find it through the "level" group.

## Cells changed type while the level runs (set_cells: doors sealing and opening, a
## secret room opening). The decor draws rubble on doors that became walls.
signal cells_changed(cells: Array[Vector2i], type: LevelGrid.Cell)

const GROUP: StringName = &"level"
const DEFAULT_THEME: TileTheme = preload("res://level/ruins_theme.tres")
const DEFAULT_HAZARDS: HazardData = preload("res://level/hazards.tres")
## Tile themes of parts of a level (LevelGrid.theme_regions) when none are set.
const DEFAULT_REGION_THEMES: Dictionary = {
	&"nature": preload("res://level/nature_theme.tres"),
	&"glade": preload("res://level/glade_theme.tres"),
}
## Atlas ids of the region themes start here, two per theme (tiles and hazards).
const REGION_SOURCE_BASE: int = 2
## Ids of the two atlases inside the generated TileSet.
const MAIN_SOURCE: int = 0
const HAZARD_SOURCE: int = 1
## Atlas id of the animated pits (TileTheme.lava_texture) of the main theme.
const LAVA_SOURCE: int = 1000
## Atlas id of an invisible solid tile: a cover cell drawn as an obstacle picture
## (TileTheme.cover_pieces) keeps its collision through it.
const BLOCKER_SOURCE: int = 1001
## Atlas id of the pit side and corner edges (TileTheme.pit_edges) of the main theme.
const PIT_EDGE_SOURCE: int = 1002
## TileTheme.pit_edges slot by the sides where the pit ends, keyed N + 2E + 4S + 8W
## (a bit set where that neighbour is not pit). The art has no three-sided pieces: the
## end of a one-cell-high strip (and a single pit cell) takes the north-and-south one,
## the bottom of a one-cell-wide column the south one. Missing keys keep the plain tiles.
const PIT_EDGE_SLOTS: Dictionary = {8: 0, 2: 1, 4: 2, 9: 3, 3: 4, 12: 5, 6: 6, 5: 7,
		13: 7, 7: 7, 15: 7, 14: 2}
## Alternative id of the mirrored side-wall tile (TileTheme.wall_side_tile, floor on
## the left).
const MIRRORED_ALTERNATIVE: int = 1
## How far (in cells) to look for floor around a blocked cell.
const NEAREST_FLOOR_RADIUS: int = 6

## Pictures for the cells. Empty = the default ruins theme.
@export var theme: TileTheme
## Optional text map built on start, for hand-made test levels (see LevelGrid.TEXT_CELLS).
@export_multiline var debug_map: String = ""
## Hazard numbers; the timed spikes' cycle and look come from here. Empty = default.
@export var hazards: HazardData
## Tile themes of parts of the level by name (LevelGrid.theme_regions): nature broke
## into the secret rooms. Empty = DEFAULT_REGION_THEMES.
@export var region_themes: Dictionary = {}
## Cells of backdrop drawn around the grid on each side, for a level smaller than the
## screen (the camera then shows past its edges).
@export var backdrop_margin: int = 24
## Path cost of a timed spike cell for enemies and the bot: they walk around a wave
## when there is a way around, and cross it (in rhythm) when there is not.
@export var timed_spikes_path_weight: float = 8.0

var grid: LevelGrid = null
## Seconds of play since this section was built: the clock of the timed spikes. It
## grows by the physics step, so a section replays the same way for the same seed.
var section_time: float = 0.0
var timed_spikes: TimedSpikeField = null
## Patches on the floor (lava, puddles, spell zones; stage 47): over the tiles, under
## everything added to the level later (the section's actors).
var floor_effects: Node2D = null
## Names of the region themes in atlas order.
var _region_names: Array[StringName] = []

## The theme's backdrop under the tiles (TileTheme.backdrop).
var _backdrop: Sprite2D = null
var _ground: TileMapLayer = null
var _props: TileMapLayer = null
var _astar: AStarGrid2D = AStarGrid2D.new()
## Obstacle picture of each cover cell as it was when the level was built: a broken
## neighbour (stage 47) must not change the pictures around it.
var _pieces: Dictionary = {}


func _ready() -> void:
	add_to_group(GROUP)
	if theme == null:
		theme = DEFAULT_THEME
	if region_themes.is_empty():
		region_themes = DEFAULT_REGION_THEMES.duplicate()
	for region_name: StringName in region_themes:
		_region_names.append(region_name)
	# By text, not by StringName order (that follows memory, see SectionBuilder).
	_region_names.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	# First child, so it is drawn under the tiles and everything else of the level.
	_backdrop = Sprite2D.new()
	_backdrop.name = "Backdrop"
	_backdrop.centered = false
	_backdrop.region_enabled = true
	_backdrop.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	add_child(_backdrop)
	_ground = TileMapLayer.new()
	_ground.name = "Ground"
	add_child(_ground)
	_props = TileMapLayer.new()
	_props.name = "Props"
	add_child(_props)
	if hazards == null:
		hazards = DEFAULT_HAZARDS
	timed_spikes = TimedSpikeField.new()
	timed_spikes.name = "TimedSpikes"
	add_child(timed_spikes)
	floor_effects = Node2D.new()
	floor_effects.name = "FloorEffects"
	add_child(floor_effects)
	_apply_tile_set()
	if grid == null and debug_map.strip_edges() != "":
		build(LevelGrid.from_text(debug_map))


func _physics_process(delta: float) -> void:
	section_time += delta
	timed_spikes.update_look(section_time)


## Draws the following builds with another theme (a new floor style, stage 42). Call
## it before build(): the cells already drawn keep the old tiles until then.
func set_theme(new_theme: TileTheme) -> void:
	if new_theme == null or new_theme == theme:
		return
	theme = new_theme
	if is_node_ready():
		_apply_tile_set()


func _apply_tile_set() -> void:
	var tile_set: TileSet = _make_tile_set()
	_ground.tile_set = tile_set
	_props.tile_set = tile_set


## Draws the grid and prepares pathfinding. Replaces whatever was built before.
func build(new_grid: LevelGrid) -> void:
	grid = new_grid
	section_time = 0.0
	_pieces.clear()
	_ground.clear()
	_props.clear()
	for y in grid.height:
		for x in grid.width:
			_paint_cell(Vector2i(x, y))
	_astar.region = Rect2i(0, 0, grid.width, grid.height)
	_astar.cell_size = Vector2(theme.tile_size, theme.tile_size)
	_astar.offset = _astar.cell_size * 0.5
	# No cutting corners around walls and pits.
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_astar.update()
	for y in grid.height:
		for x in grid.width:
			_update_path_cell(Vector2i(x, y))
	timed_spikes.rebuild(grid, hazards.timed_spikes, theme.tile_size)
	timed_spikes.update_look(section_time)
	_update_backdrop()


## Changes cells while the level is running (the doors of an arena lock and unlock).
## Tiles, collision and pathfinding follow, and the result looks exactly as if the
## level had been built that way: the cells around are drawn again too, because a
## wall's tile depends on its neighbours (brick front only above an open cell, no tile
## at all for rock that touches nothing open).
func set_cells(cells: Array[Vector2i], type: LevelGrid.Cell) -> void:
	var to_paint: Dictionary = {}
	for cell: Vector2i in cells:
		grid.set_cell(cell, type)
		_update_path_cell(cell)
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				to_paint[cell + Vector2i(dx, dy)] = true
	# Painted only after every cell has its new type: a door cell painted while the
	# door cell below it was still floor would keep a brick front.
	for cell: Vector2i in to_paint:
		if not grid.in_bounds(cell):
			continue
		_ground.erase_cell(cell)
		_props.erase_cell(cell)
		_paint_cell(cell)
	cells_changed.emit(cells, type)


## True if the timed spikes on this cell hurt right now (false for any other cell).
func are_timed_spikes_up(cell: Vector2i) -> bool:
	return timed_spikes.is_up(cell, section_time)


## True if the timed spikes on this cell stay harmless from `from` to `to` seconds from
## now (true for a cell without timed spikes).
func are_timed_spikes_down_during(cell: Vector2i, from: float, to: float) -> bool:
	return timed_spikes.is_down_during(cell, section_time + from, section_time + to)


## Up to count floor cells around a world position, nearest first (where loot falls).
func free_floor_cells_near(world_position: Vector2, count: int) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	var start: Vector2i = cell_at(world_position)
	var seen: Dictionary = {start: true}
	var queue: Array[Vector2i] = [start]
	var head: int = 0
	while head < queue.size() and found.size() < count:
		var cell: Vector2i = queue[head]
		head += 1
		if grid.is_floor(cell) and cell != start:
			found.append(cell)
		for step: Vector2i in LevelGrid.NEIGHBOURS:
			var next: Vector2i = cell + step
			if grid.is_floor(next) and not seen.has(next):
				seen[next] = true
				queue.append(next)
	return found


func cell_at(world_position: Vector2) -> Vector2i:
	return Vector2i((to_local(world_position) / float(theme.tile_size)).floor())


func cell_center(cell: Vector2i) -> Vector2:
	return to_global((Vector2(cell) + Vector2(0.5, 0.5)) * float(theme.tile_size))


func cell_type_at(world_position: Vector2) -> LevelGrid.Cell:
	if grid == null:
		return LevelGrid.Cell.FLOOR
	return grid.get_cell(cell_at(world_position))


## World-space waypoints from one position to another over plain floor, or an empty
## array if there is no way. Ends that are not on floor snap to the nearest floor cell.
## avoid (stage 52): cells kept off as if they were solid, for this one path only (the
## bot walking round lava and puffballs); the start and the goal cell are never avoided.
## Empty if there is no way round them.
func find_path(from: Vector2, to: Vector2, avoid: Array[Vector2i] = []) -> PackedVector2Array:
	var path: PackedVector2Array = PackedVector2Array()
	if grid == null:
		return path
	var from_cell: Vector2i = nearest_floor_cell(cell_at(from))
	var to_cell: Vector2i = nearest_floor_cell(cell_at(to))
	if not grid.in_bounds(from_cell) or not grid.in_bounds(to_cell):
		return path
	var blocked: Array[Vector2i] = []
	for cell: Vector2i in avoid:
		if cell != from_cell and cell != to_cell and grid.in_bounds(cell) and not _astar.is_point_solid(cell):
			_astar.set_point_solid(cell, true)
			blocked.append(cell)
	var points: PackedVector2Array = _astar.get_point_path(from_cell, to_cell)
	for cell: Vector2i in blocked:
		_astar.set_point_solid(cell, false)
	for point: Vector2 in points:
		path.append(to_global(point))
	return path


## The closest floor cell to the given one (itself if it is floor), or (-1, -1).
func nearest_floor_cell(cell: Vector2i) -> Vector2i:
	if grid.is_floor(cell):
		return cell
	var best: Vector2i = Vector2i(-1, -1)
	var best_distance: int = -1
	for dy in range(-NEAREST_FLOOR_RADIUS, NEAREST_FLOOR_RADIUS + 1):
		for dx in range(-NEAREST_FLOOR_RADIUS, NEAREST_FLOOR_RADIUS + 1):
			var candidate: Vector2i = cell + Vector2i(dx, dy)
			if not grid.is_floor(candidate):
				continue
			var distance: int = dx * dx + dy * dy
			if best_distance < 0 or distance < best_distance:
				best = candidate
				best_distance = distance
	return best


## Centre of the closest floor cell: where a fallen actor is put back.
func nearest_safe_position(world_position: Vector2) -> Vector2:
	var cell: Vector2i = nearest_floor_cell(cell_at(world_position))
	if not grid.in_bounds(cell):
		return world_position
	return cell_center(cell)


## The theme that gives the backdrop: a visible region theme over the whole grid (the
## merchant's glade), else the level's own.
func backdrop_theme() -> TileTheme:
	for region: Dictionary in grid.theme_regions:
		var rect: Rect2i = region["rect"]
		if not region.get("hidden", false) and rect.has_point(Vector2i.ZERO) 				and rect.end.x >= grid.width and rect.end.y >= grid.height and region_themes.has(region["theme"]):
			return region_themes[region["theme"]] as TileTheme
	return theme


## The backdrop texture repeated over the grid and backdrop_margin cells around it.
func _update_backdrop() -> void:
	var look: TileTheme = backdrop_theme()
	_backdrop.texture = look.backdrop if look != null else null
	_backdrop.visible = _backdrop.texture != null
	if not _backdrop.visible:
		return
	var margin: Vector2 = Vector2.ONE * float(backdrop_margin * theme.tile_size)
	_backdrop.position = -margin
	_backdrop.region_rect = Rect2(Vector2.ZERO, Vector2(grid.width, grid.height) * float(theme.tile_size) + margin * 2.0)
	_backdrop.modulate = look.backdrop_tint


## The backdrop's sprite (tests).
func get_backdrop() -> Sprite2D:
	return _backdrop


## Rectangle of the whole level in world coordinates (camera limits).
func get_bounds() -> Rect2:
	if grid == null:
		return Rect2()
	return Rect2(global_position, Vector2(grid.width, grid.height) * float(theme.tile_size))


func _paint_cell(cell: Vector2i) -> void:
	# A cell inside a theme region is drawn with that theme's atlases.
	var region: int = _region_index(cell)
	var look: TileTheme = theme if region < 0 else region_themes[_region_names[region]] as TileTheme
	var main: int = MAIN_SOURCE if region < 0 else REGION_SOURCE_BASE + 2 * region
	var hazard: int = HAZARD_SOURCE if region < 0 else REGION_SOURCE_BASE + 2 * region + 1
	match grid.get_cell(cell):
		LevelGrid.Cell.FLOOR:
			var sunlit: bool = grid.sunlit.has(cell) and look.sunlit_floor_tile.x >= 0
			var paved: bool = grid.paved.has(cell) and not look.paved_floor_tiles.is_empty()
			var tile: Vector2i = _floor_tile(cell, look)
			if sunlit:
				tile = look.sunlit_floor_tile
			elif paved:
				tile = look.paved_floor_tiles[_cell_hash(cell) % look.paved_floor_tiles.size()]
			_ground.set_cell(cell, main, tile)
		LevelGrid.Cell.WALL:
			# Solid rock that touches nothing walkable gets no tile and no collision:
			# big sections stay cheap to draw and to simulate.
			if _touches_open_cell(cell):
				var side: int = _wall_side(cell, look)
				if side >= 0:
					_ground.set_cell(cell, main, look.wall_side_tile, side)
				else:
					_ground.set_cell(cell, main, _wall_tile(cell, look))
				if grid.cracked.has(cell):
					_draw_crack(cell, main, look)
		LevelGrid.Cell.PIT:
			var below_pit: bool = grid.get_cell(cell + Vector2i.UP) == LevelGrid.Cell.PIT
			if region < 0 and look.lava_texture != null:
				# Animated lava: row 0 the edge, row 1 the inside.
				_ground.set_cell(cell, LAVA_SOURCE, Vector2i(0, 1 if below_pit else 0))
			elif region < 0 and look.pit_edges != null and PIT_EDGE_SLOTS.has(_pit_sides(cell)):
				_ground.set_cell(cell, PIT_EDGE_SOURCE, Vector2i(int(PIT_EDGE_SLOTS[_pit_sides(cell)]), 0))
			else:
				_ground.set_cell(cell, hazard, look.pit_inner_tile if below_pit else look.pit_tile)
		LevelGrid.Cell.SPIKES:
			_ground.set_cell(cell, hazard, look.spikes_tile)
		LevelGrid.Cell.SPIKES_TIMED:
			# Floor under the spikes' own sprite (TimedSpikeField).
			_ground.set_cell(cell, main, _floor_tile(cell, look))
		LevelGrid.Cell.COVER:
			_ground.set_cell(cell, main, _floor_tile(cell, look))
			if region < 0 and (cover_piece(cell) != null or _covered_by_left(cell)):
				# The decor draws the obstacle; the cell stays solid.
				_props.set_cell(cell, BLOCKER_SOURCE, Vector2i.ZERO)
			else:
				_props.set_cell(cell, main, look.cover_tile)


## Where a pit cell ends: N + 2E + 4S + 8W, a bit set where that neighbour is not pit.
func _pit_sides(cell: Vector2i) -> int:
	var sides: int = 0
	var bit: int = 1
	for step: Vector2i in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
		if grid.get_cell(cell + step) != LevelGrid.Cell.PIT:
			sides |= bit
		bit <<= 1
	return sides


## The obstacle picture of a cover cell (TileTheme.cover_pieces), or null for the plain
## cover tile. Picked from the cell coordinates, so a grid always looks the same.
func cover_piece(cell: Vector2i) -> Texture2D:
	if grid.get_cell(cell) != LevelGrid.Cell.COVER:
		return null
	if not _pieces.has(cell):
		_pieces[cell] = _pick_cover_piece(cell)
	return _pieces[cell]


## The obstacles of the level (stage 47): each is {"cells": the cover cells it stands on
## (two for a wide one), "piece": its picture}.
func obstacles() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for y in grid.height:
		for x in grid.width:
			var cell: Vector2i = Vector2i(x, y)
			var piece: Texture2D = cover_piece(cell)
			if piece == null:
				continue
			var cells: Array[Vector2i] = [cell]
			if piece.get_width() > theme.tile_size:
				cells.append(cell + Vector2i.RIGHT)
			found.append({"cells": cells, "piece": piece})
	return found


func _pick_cover_piece(cell: Vector2i) -> Texture2D:
	if theme.cover_pieces.is_empty() or _covered_by_left(cell):
		return null
	if float(absi(hash([cell, "cover"])) % 1000) / 1000.0 >= theme.cover_piece_chance:
		return null
	var fits: Array[Texture2D] = []
	for piece: Texture2D in theme.cover_pieces:
		if piece.get_width() > theme.tile_size and not (grid.get_cell(cell + Vector2i.RIGHT) == LevelGrid.Cell.COVER
				and grid.get_cell(cell + Vector2i.LEFT) != LevelGrid.Cell.COVER):
			continue
		# A tall one (a column, an obelisk) leans its top on the wall above; over a pit
		# or another obstacle its top would hang over the void (after stage 49).
		if piece.get_height() > theme.tile_size and grid.get_cell(cell + Vector2i.UP) != LevelGrid.Cell.WALL:
			continue
		fits.append(piece)
	if fits.is_empty():
		return null
	return fits[absi(hash([cell, "piece"])) % fits.size()]


## True if the cover cell on the left carries a two-tile obstacle over this one.
func _covered_by_left(cell: Vector2i) -> bool:
	var left: Vector2i = cell + Vector2i.LEFT
	if grid.get_cell(left) != LevelGrid.Cell.COVER or grid.get_cell(cell) != LevelGrid.Cell.COVER:
		return false
	var piece: Texture2D = cover_piece(left)
	return piece != null and piece.get_width() > theme.tile_size


## The theme's cracked wall tile over a crack cell (front or top, like the wall itself).
func _draw_crack(cell: Vector2i, main: int, look: TileTheme) -> void:
	var front: bool = grid.get_cell(cell + Vector2i.DOWN) != LevelGrid.Cell.WALL
	var tile: Vector2i = look.cracked_wall_tile if front else look.cracked_wall_top_tile
	if tile.x >= 0:
		_ground.set_cell(cell, main, tile)


## Atlas id of a region theme's tiles (LevelGrid.theme_regions), -1 if there is none.
func region_source_id(theme_name: StringName) -> int:
	var index: int = _region_names.find(theme_name)
	return REGION_SOURCE_BASE + 2 * index if index >= 0 else -1


## True if this theme draws cracks itself (so nothing else has to draw them).
func draws_cracks() -> bool:
	return theme.cracked_wall_tile.x >= 0 and theme.cracked_wall_top_tile.x >= 0


## Index of the region theme that draws this cell (in _region_names), or -1. A hidden
## region (a secret room not found yet) draws nothing of its own.
func _region_index(cell: Vector2i) -> int:
	for region: Dictionary in grid.theme_regions:
		if region.get("hidden", false):
			continue
		if (region["rect"] as Rect2i).has_point(cell):
			return _region_names.find(region["theme"])
	return -1


## Paths go over plain floor and, at a cost, over timed spikes; walls, cover, pits and
## static spikes are "solid".
func _update_path_cell(cell: Vector2i) -> void:
	_astar.set_point_solid(cell, not grid.is_walkable(cell))
	var timed: bool = grid.get_cell(cell) == LevelGrid.Cell.SPIKES_TIMED
	_astar.set_point_weight_scale(cell, timed_spikes_path_weight if timed else 1.0)


## True if any of the 8 cells around is not a wall.
func _touches_open_cell(cell: Vector2i) -> bool:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if grid.get_cell(cell + Vector2i(dx, dy)) != LevelGrid.Cell.WALL:
				return true
	return false


## Wall tile for a cell. A wall with an open cell directly south shows its front
## face (wall_tiles); any other wall shows only its top (wall_top_tiles), so side
## walls do not repeat the brick face. Without wall_top_tiles all walls use wall_tiles.
func _wall_tile(cell: Vector2i, look: TileTheme) -> Vector2i:
	var tiles: Array[Vector2i] = look.wall_tiles
	var open_south: bool = grid.get_cell(cell + Vector2i.DOWN) != LevelGrid.Cell.WALL
	if not open_south and not look.wall_top_tiles.is_empty():
		tiles = look.wall_top_tiles
	return tiles[_cell_hash(cell) % tiles.size()]


## A wall that runs vertically: the alternative of TileTheme.wall_side_tile to draw (0 =
## floor on the right, as drawn; MIRRORED_ALTERNATIVE = floor on the left), or -1 for
## any other wall (its front faces the floor below, open on both sides or neither, or
## the theme has no side tile).
func _wall_side(cell: Vector2i, look: TileTheme) -> int:
	if look.wall_side_tile.x < 0 or grid.get_cell(cell + Vector2i.DOWN) != LevelGrid.Cell.WALL:
		return -1
	var open_right: bool = grid.get_cell(cell + Vector2i.RIGHT) != LevelGrid.Cell.WALL
	var open_left: bool = grid.get_cell(cell + Vector2i.LEFT) != LevelGrid.Cell.WALL
	if open_right == open_left:
		return -1
	return 0 if open_right else MIRRORED_ALTERNATIVE


## Floor tile for a cell. Variants are picked from the cell coordinates, not from
## a random generator, so the same grid always looks the same.
func _floor_tile(cell: Vector2i, look: TileTheme) -> Vector2i:
	var roll: int = _cell_hash(cell)
	if look.floor_tiles.size() > 1 and (roll % 100) < int(look.floor_variant_chance * 100.0):
		return look.floor_tiles[1 + (roll / 100) % (look.floor_tiles.size() - 1)]
	return look.floor_tiles[0]


func _cell_hash(cell: Vector2i) -> int:
	return absi(hash(cell))


func _make_tile_set() -> TileSet:
	var tile_set: TileSet = TileSet.new()
	tile_set.tile_size = Vector2i(theme.tile_size, theme.tile_size)
	tile_set.add_physics_layer()
	tile_set.set_physics_layer_collision_layer(0, theme.solid_collision_layer)
	tile_set.set_physics_layer_collision_mask(0, 0)
	_add_theme_sources(tile_set, theme, MAIN_SOURCE, HAZARD_SOURCE)
	if theme.lava_texture != null:
		_add_lava_source(tile_set, theme)
	elif theme.pit_edges != null:
		var edges: TileSetAtlasSource = _make_source(tile_set, PIT_EDGE_SOURCE, theme.pit_edges)
		for slot in 8:
			_add_tile(edges, Vector2i(slot, 0), false)
	_add_blocker_source(tile_set)
	for i in _region_names.size():
		_add_theme_sources(tile_set, region_themes[_region_names[i]] as TileTheme,
				REGION_SOURCE_BASE + 2 * i, REGION_SOURCE_BASE + 2 * i + 1)
	return tile_set


func _add_theme_sources(tile_set: TileSet, look: TileTheme, main_id: int, hazard_id: int) -> void:
	var main: TileSetAtlasSource = _make_source(tile_set, main_id, look.texture)
	for coords: Vector2i in look.floor_tiles:
		_add_tile(main, coords, false)
	for coords: Vector2i in look.wall_tiles:
		_add_tile(main, coords, true)
	for coords: Vector2i in look.wall_top_tiles:
		_add_tile(main, coords, true)
	if look.wall_side_tile.x >= 0:
		_add_tile(main, look.wall_side_tile, true)
		if not main.has_alternative_tile(look.wall_side_tile, MIRRORED_ALTERNATIVE):
			main.create_alternative_tile(look.wall_side_tile, MIRRORED_ALTERNATIVE)
			var mirrored: TileData = main.get_tile_data(look.wall_side_tile, MIRRORED_ALTERNATIVE)
			mirrored.flip_h = true
			_make_solid(mirrored)
	_add_tile(main, look.cover_tile, true)
	for coords: Vector2i in [look.cracked_wall_tile, look.cracked_wall_top_tile]:
		if coords.x >= 0:
			_add_tile(main, coords, true)
	if look.sunlit_floor_tile.x >= 0:
		_add_tile(main, look.sunlit_floor_tile, false)
	for coords: Vector2i in look.paved_floor_tiles:
		_add_tile(main, coords, false)
	var hazards: TileSetAtlasSource = _make_source(tile_set, hazard_id, look.hazard_texture)
	_add_tile(hazards, look.pit_tile, false)
	_add_tile(hazards, look.pit_inner_tile, false)
	_add_tile(hazards, look.spikes_tile, false)


## The animated pit tiles: the edge at (0, 0) and the inside at (0, 1), each running
## through lava_frames columns of its row.
func _add_lava_source(tile_set: TileSet, look: TileTheme) -> void:
	var source: TileSetAtlasSource = _make_source(tile_set, LAVA_SOURCE, look.lava_texture)
	for row in 2:
		var coords: Vector2i = Vector2i(0, row)
		source.create_tile(coords)
		source.set_tile_animation_columns(coords, look.lava_frames)
		source.set_tile_animation_frames_count(coords, look.lava_frames)
		for i in look.lava_frames:
			source.set_tile_animation_frame_duration(coords, i, 1.0 / maxf(look.lava_fps, 0.1))


## One transparent tile with full collision (an obstacle's cell).
func _add_blocker_source(tile_set: TileSet) -> void:
	var image: Image = Image.create_empty(theme.tile_size, theme.tile_size, false, Image.FORMAT_RGBA8)
	var source: TileSetAtlasSource = _make_source(tile_set, BLOCKER_SOURCE, ImageTexture.create_from_image(image))
	_add_tile(source, Vector2i.ZERO, true)


func _make_source(tile_set: TileSet, source_id: int, texture: Texture2D) -> TileSetAtlasSource:
	var source: TileSetAtlasSource = TileSetAtlasSource.new()
	source.texture = texture
	source.texture_region_size = Vector2i(theme.tile_size, theme.tile_size)
	tile_set.add_source(source, source_id)
	return source


func _add_tile(source: TileSetAtlasSource, coords: Vector2i, solid: bool) -> void:
	if source.has_tile(coords):
		return
	source.create_tile(coords)
	if solid:
		_make_solid(source.get_tile_data(coords, 0))


## Full-cell collision on the solid physics layer.
func _make_solid(tile_data: TileData) -> void:
	var half: float = theme.tile_size * 0.5
	tile_data.add_collision_polygon(0)
	tile_data.set_collision_polygon_points(0, 0, PackedVector2Array([
			Vector2(-half, -half), Vector2(half, -half), Vector2(half, half), Vector2(-half, half)]))
