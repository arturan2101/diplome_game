class_name BossRoster
extends Resource
## Which boss holds the arena of a depth (stage 55, steps 4-5; ExperimentConfig
## .intermediate_bosses): per floor style an intermediate boss on its first depth and
## a final one from a pool on its last. The pick from the pool is random each time
## (no memory of earlier rounds) and comes from the caller's generator.

@export var styles: Array[StyleBosses] = []


## The bosses of a style, or null when the roster does not know it.
func for_style(style: StringName) -> StyleBosses:
	for entry: StyleBosses in styles:
		if entry.style == style:
			return entry
	return null


## The boss id for the arena of this depth, &"" for an ordinary arena. Draws from rng
## only when a final pool has more than one boss.
func boss_id_at(depth: int, table: FloorStyleTable, rng: RandomNumberGenerator) -> StringName:
	if table == null or table.themes.is_empty() or depth < 0:
		return &""
	var entry: StyleBosses = for_style(table.style_at(depth))
	if entry == null:
		return &""
	var per_style: int = maxi(table.depths_per_style, 1)
	var round_index: int = depth / (per_style * table.themes.size())
	var position: int = depth % per_style
	if position == per_style - 1:
		var pool: Array[StringName] = entry.finals_in(round_index)
		if pool.is_empty():
			return &""
		return pool[0] if pool.size() == 1 else pool[rng.randi_range(0, pool.size() - 1)]
	if position == 0:
		return entry.intermediate_in(round_index)
	return &""
