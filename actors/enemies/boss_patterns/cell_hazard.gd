class_name CellHazard
extends BossHazard
## Floor cells that each catch fire on their own schedule (stage 55): a lava crack running
## across the floor, a trail of fire behind a dashing boss, a ring of fire closing in.
## Each cell warns warn_lead seconds before it burns, burns from its start to its end
## (seconds after the strike) and hurts a target whose centre stands on it. Everything
## is drawn by this one node.

## How long a cell warns before it burns.
var warn_lead: float = 0.35
## The burning art loops (fire) or plays once and holds its last frame (a crack opening).
var strike_loops: bool = true
## cell -> angle its art is turned by (a crack running down instead of across).
var _angles: Dictionary = {}
## cell -> Vector2(start, end), seconds after the strike.
var _burns: Dictionary = {}
var _level: Level = null
var _tile: float = 16.0


## Places an empty schedule under host at the level's origin (cells are kept in level
## cells and drawn from there).
static func make(from_pattern: BossPattern, host: Node, level: Level, hit: int, by: Node, id: StringName,
		mask: int, lead: float) -> CellHazard:
	var cells: CellHazard = CellHazard.new()
	cells.setup(from_pattern, hit, by, id, mask)
	cells.warn_lead = lead
	BossHazard.place(cells, host, level.global_position)
	cells._level = level
	cells._tile = float(level.theme.tile_size)
	return cells


## Sets a cell to burn from start to end (an earlier start or later end wins), its art
## turned by angle.
func burn(cell: Vector2i, start: float, end: float, angle: float = 0.0) -> void:
	if not _angles.has(cell):
		_angles[cell] = angle
	if _burns.has(cell):
		var old: Vector2 = _burns[cell]
		start = minf(start, old.x)
		end = maxf(end, old.y)
	_burns[cell] = Vector2(start, end)


func has_cell(cell: Vector2i) -> bool:
	return _burns.has(cell)


func burn_of(cell: Vector2i) -> Vector2:
	return _burns.get(cell, Vector2(-1.0, -1.0))


func last_end() -> float:
	var last: float = 0.0
	for span: Vector2 in _burns.values():
		last = maxf(last, span.y)
	return last


func is_finished() -> bool:
	return -time_to_strike() > last_end()


func threatens(point: Vector2, margin: float, from_time: float, to_time: float) -> bool:
	if _level == null:
		return false
	var strike: float = time_to_strike()
	for corner: Vector2 in [Vector2(-margin, -margin), Vector2(margin, -margin), Vector2(-margin, margin), Vector2(margin, margin)]:
		var cell: Vector2i = _level.cell_at(point + corner)
		if not _burns.has(cell):
			continue
		var span: Vector2 = _burns[cell]
		if to_time >= strike + span.x and from_time <= strike + span.y:
			return true
	return false


func _update(_delta: float) -> void:
	if _level == null:
		return
	var since: float = -time_to_strike()
	if since < 0.0:
		return
	for hurtbox: Hurtbox in _targets():
		var span: Vector2 = burn_of(_level.cell_at(hurtbox.global_position))
		if span.x >= 0.0 and since >= span.x and since <= span.y:
			_hit(hurtbox, Vector2.ZERO)


## The target hurtboxes anywhere in the level's room around the burning cells.
func _targets() -> Array[Hurtbox]:
	var found: Array[Hurtbox] = []
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(_level.grid.width, _level.grid.height) * _tile
	query.shape = rect
	query.transform = Transform2D(0.0, _level.global_position + rect.size * 0.5)
	query.collision_mask = target_mask
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for result: Dictionary in get_world_2d().direct_space_state.intersect_shape(query):
		var hurtbox: Hurtbox = result["collider"] as Hurtbox
		if hurtbox != null and not hurtbox in found:
			found.append(hurtbox)
	return found


func _draw() -> void:
	if _level == null or age < start_delay:
		return
	var since: float = -time_to_strike()
	for cell: Vector2i in _burns:
		var span: Vector2 = _burns[cell]
		var corner: Vector2 = to_local(_level.cell_center(cell)) - Vector2.ONE * _tile * 0.5
		var rect: Rect2 = Rect2(corner, Vector2.ONE * _tile)
		var angle: float = float(_angles.get(cell, 0.0))
		if since >= span.x and since <= span.y:
			var fade: float = clampf((span.y - since) / 0.3, 0.0, 1.0)
			var burning: float = since - span.x
			var frame: int = BossHazard.frame_at(burning, pattern.strike_fps, pattern.strike_frames) if strike_loops \
					else mini(int(burning * pattern.strike_fps), maxi(pattern.strike_frames, 1) - 1)
			_draw_cell(rect, pattern.strike_texture, pattern.strike_frames, frame, pattern.strike_color, fade, angle)
		elif since >= span.x - warn_lead and since < span.x:
			var t: float = 1.0 - (span.x - since) / maxf(warn_lead, 0.001)
			_draw_cell(rect, pattern.warn_texture, pattern.warn_frames,
					BossHazard.frame_at(age, pattern.warn_fps, pattern.warn_frames), pattern.warn_color, lerpf(0.4, 1.0, t), angle)


func _draw_cell(rect: Rect2, texture: Texture2D, frames: int, frame: int, color: Color, alpha: float,
		angle: float = 0.0) -> void:
	if texture == null:
		draw_rect(rect, Color(color, color.a * alpha))
		return
	var size: float = float(texture.get_height())
	var half: Vector2 = rect.size * 0.5
	draw_set_transform(rect.position + half, angle)
	draw_texture_rect_region(texture, Rect2(-half, rect.size), Rect2(posmod(frame, maxi(frames, 1)) * size, 0.0, size, size),
			Color(1.0, 1.0, 1.0, alpha))
	draw_set_transform(Vector2.ZERO)
