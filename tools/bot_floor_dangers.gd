class_name BotFloorDangers
extends RefCounted
## What the bot knows about the dangers lying on the floor (stage 52): hostile patches
## (SpellZone aimed at the player: a magma beetle's lava, a sporeling's cloud, a boss's
## puddle or falling rock) and breathing puffballs (SporePuff, which burst when the
## player comes close). Like the boss patterns, each one is noticed after the reaction
## time and then read (kept off) with the profile's pattern_read_chance, or ignored
## for good. The bot plans its path round the read ones (avoid_cells), stops before
## stepping into one (hold) and walks out of one it stands in (way_out).
## None of these exist in the clean series, so there the bot plays exactly as before
## (it draws no random numbers when there is nothing to notice).

## Room kept between the bot's centre and a danger's edge when it stops or walks out,
## in pixels: the player's hurtbox (radius 6) plus a pixel.
const MARGIN: float = 7.0
## A path keeps off every cell whose centre is closer than this to a danger's edge, in
## pixels: a 3 x 3 block round a puffball, a cross round a patch of lava. A wider ring
## pushes paths along pit edges in the narrow fungal rooms, where a wobbly bot falls in.
const PATH_MARGIN: float = 6.0
## How far ahead of the bot a step is checked, in pixels.
const AHEAD: float = 8.0
## Directions tried for the way out of a danger after the straight one (degrees).
const OUT_TURNS: Array[float] = [45.0, -45.0, 90.0, -90.0, 135.0, -135.0]

## instance id -> seconds seen; -1 once decided.
var _seen: Dictionary = {}
var _known: Array[Node2D] = []


## The danger radius of a node right now, or 0 if it is not a danger to the given
## hurtbox layers (a friendly spell, a spent puffball, anything else).
static func reach_of(node: Node, player_layers: int) -> float:
	var zone: SpellZone = node as SpellZone
	if zone != null:
		return zone.reach() if zone.aims_at(player_layers) else 0.0
	var puff: SporePuff = node as SporePuff
	if puff != null and puff.state == SporePuff.State.BREATHING and puff.data != null:
		return puff.data.trigger_radius
	return 0.0


## All dangers on the floor of the tree for the given hurtbox layers, known or not.
static func all_in(tree: SceneTree, player_layers: int) -> Array[Node2D]:
	var found: Array[Node2D] = []
	for group: StringName in [Arrow.GROUP, SporePuff.GROUP]:
		for node: Node in tree.get_nodes_in_group(group):
			if node is Node2D and not node.is_queued_for_deletion() and reach_of(node, player_layers) > 0.0:
				found.append(node as Node2D)
	return found


## Notices new dangers and forgets the gone ones. True if one was read just now (the
## bot plans its path again).
func update(tree: SceneTree, player_layers: int, delta: float, reaction_time: float, read_chance: float,
		rng: RandomNumberGenerator) -> bool:
	var read_now: bool = false
	var still_known: Array[Node2D] = []
	for entry: Variant in _known:
		if is_instance_valid(entry) and not (entry as Node2D).is_queued_for_deletion():
			still_known.append(entry as Node2D)
	_known = still_known
	var present: Array[Node2D] = all_in(tree, player_layers)
	for node: Node2D in present:
		var id: int = node.get_instance_id()
		var seen: float = float(_seen.get(id, 0.0))
		if seen < 0.0:
			continue
		seen += delta
		_seen[id] = seen
		if seen >= reaction_time:
			if rng.randf() < read_chance:
				_known.append(node)
				read_now = true
			_seen[id] = -1.0
	if present.is_empty() and _known.is_empty():
		_seen.clear()
	return read_now


func known() -> Array[Node2D]:
	return _known


## The known danger covering the point (with the margin), or null. passing_only: only
## the patches that go by themselves (lava, clouds), not the puffballs, which stay until
## they burst.
func danger_at(point: Vector2, player_layers: int, margin: float = MARGIN, passing_only: bool = false) -> Node2D:
	for node: Node2D in _known:
		if not is_instance_valid(node) or (passing_only and not node is SpellZone):
			continue
		var reach: float = reach_of(node, player_layers)
		if reach > 0.0 and point.distance_to(node.global_position) < reach + margin:
			return node
	return null


## The cells a path keeps off: every cell whose centre is within a known danger's reach
## plus PATH_MARGIN. Empty when nothing is known.
func avoid_cells(level: Level, player_layers: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var tile: float = float(level.theme.tile_size)
	for node: Node2D in _known:
		if not is_instance_valid(node):
			continue
		var reach: float = reach_of(node, player_layers)
		if reach <= 0.0:
			continue
		var limit: float = reach + PATH_MARGIN
		var centre: Vector2i = level.cell_at(node.global_position)
		var span: int = ceili(limit / tile)
		for dy in range(-span, span + 1):
			for dx in range(-span, span + 1):
				var cell: Vector2i = centre + Vector2i(dx, dy)
				if level.cell_center(cell).distance_to(node.global_position) < limit and not cells.has(cell):
					cells.append(cell)
	return cells


## The way out when the bot stands in known lava or a cloud: straight away from its
## centre, else turned until the way is plain floor and out of the other dangers.
## Vector2.INF when it is not in one (or finds no way out: then it plays on). Not for a
## puffball: walking on past it is the bot's path's business.
func way_out(level: Level, from: Vector2, player_layers: int) -> Vector2:
	var inside: Node2D = danger_at(from, player_layers, MARGIN, true)
	if inside == null:
		return Vector2.INF
	var away: Vector2 = inside.global_position.direction_to(from)
	if away.is_zero_approx():
		away = Vector2.DOWN
	# Out of it, plus a tile of floor beyond: not out onto a pit's edge.
	var reach: float = reach_of(inside, player_layers) + MARGIN - from.distance_to(inside.global_position) 			+ float(level.theme.tile_size)
	for turn: float in [0.0] + OUT_TURNS:
		var direction: Vector2 = away.rotated(deg_to_rad(turn))
		if _clear_way(level, from, direction, reach, player_layers, inside):
			return direction
	return Vector2.INF


## The direction the bot means to walk, or zero if the next step leads into known lava
## or a cloud (it waits at the edge: they soon go, and a path round is planned). Not for
## a puffball: it stays, so with no way round it the bot walks on past it.
func hold(from: Vector2, direction: Vector2, player_layers: int) -> Vector2:
	if direction.is_zero_approx() or _known.is_empty():
		return direction
	if danger_at(from, player_layers, MARGIN, true) == null 			and danger_at(from + direction.normalized() * AHEAD, player_layers, MARGIN, true) != null:
		return Vector2.ZERO
	return direction


## True if walking `distance` that way stays on plain floor and out of known dangers
## (except `leaving`, the one the bot is walking out of).
func _clear_way(level: Level, from: Vector2, direction: Vector2, distance: float, player_layers: int,
		leaving: Node2D) -> bool:
	var step: float = float(level.theme.tile_size) * 0.5
	var travelled: float = minf(step, distance)
	while true:
		var point: Vector2 = from + direction * travelled
		if level.cell_type_at(point) != LevelGrid.Cell.FLOOR:
			return false
		var hit: Node2D = danger_at(point, player_layers)
		if hit != null and hit != leaving:
			return false
		if travelled >= distance:
			return true
		travelled = minf(travelled + step, distance)
	return true
