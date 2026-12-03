extends TestCase
## Headless test for stage 55, step 2: a secret room's wandering merchant stands away
## from the chest (at least SectionBuilder.SECRET_MERCHANT_GAP cells, not by the way in)
## and a chest's loot never falls on or next to a merchant, where the merchant would take
## the interact button and the weapon or scroll could not be picked up.

const SETTINGS: String = "res://director/director_settings.tres"
const SECRET_ROOM: String = "res://generation/secret_room.tres"
const GAME_SCENE: String = "res://main/main.tscn"
const MERCHANT_SCENE: String = "res://actors/npc/merchant.tscn"
const SECTIONS: int = 200


func run() -> void:
	_test_layouts()
	await _test_loot_cells()


func _test_layouts() -> void:
	var settings: DirectorSettings = (load(SETTINGS) as DirectorSettings).duplicate() as DirectorSettings
	var secret: SecretRoomData = (load(SECRET_ROOM) as SecretRoomData).duplicate() as SecretRoomData
	secret.chance = 1.0
	secret.merchant_chance = 1.0
	settings.secret_room = secret
	var director: RuleDirector = RuleDirector.new(null, settings)
	var builder: SectionBuilder = SectionBuilder.new()
	var rooms: int = 0
	var with_merchant: int = 0
	var apart: bool = true
	var clear_way: bool = true
	var room_for_loot: bool = true
	var same: bool = true
	var report: Array[String] = []
	for i in SECTIONS:
		var state: PlayerState = PlayerState.new()
		state.section_index = i
		state.depth = i % 4
		state.rng.seed = 5500 + i
		var plan: SectionPlan = director.choose_next(state)
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = 550 + i
		var layout: SectionLayout = builder.build(plan, rng)
		if layout.secret.is_empty():
			continue
		rooms += 1
		var chest: Vector2i = _secret_cell(layout, SectionLayout.ITEM_CHEST)
		var merchant: Vector2i = _secret_cell(layout, SectionLayout.ITEM_MERCHANT)
		if merchant == SectionBuilder.NO_CELL:
			continue
		with_merchant += 1
		var rect: Rect2i = layout.secret["rect"]
		var way_in: Vector2i = (layout.secret["crack"] as Vector2i) - (layout.secret["front"] as Vector2i)
		if _apart(chest, merchant) < SectionBuilder.SECRET_MERCHANT_GAP:
			apart = false
			report.append("seed %d: chest %s merchant %s" % [i, chest, merchant])
		clear_way = clear_way and rect.has_point(merchant) and _apart(merchant, way_in) > 1
		# Cells of the room for the loot: not the chest, not by the merchant.
		var free: int = 0
		for y in range(rect.position.y, rect.end.y):
			for x in range(rect.position.x, rect.end.x):
				var cell: Vector2i = Vector2i(x, y)
				if cell != chest and _apart(cell, merchant) > 1:
					free += 1
		room_for_loot = room_for_loot and free >= 3
		var again: RandomNumberGenerator = RandomNumberGenerator.new()
		again.seed = 550 + i
		state.rng.seed = 5500 + i
		same = same and _secret_cell(builder.build(director.choose_next(state), again), SectionLayout.ITEM_MERCHANT) == merchant
	check(rooms > SECTIONS / 3 and with_merchant > rooms / 2,
			"secret rooms with a merchant are built (%d merchants in %d rooms)" % [with_merchant, rooms])
	check(apart, "the merchant stands at least %d cells from the chest %s" % [SectionBuilder.SECRET_MERCHANT_GAP, report.slice(0, 3)])
	check(clear_way, "inside the room, not by the way in")
	check(room_for_loot, "with free cells for the loot round the chest, away from him")
	check(same, "the same seed puts him in the same place")


## In the game: loot cells next to a merchant are skipped.
func _test_loot_cells() -> void:
	GameManager.start_run(5520)
	var game: Game = (load(GAME_SCENE) as PackedScene).instantiate() as Game
	game.death_screen_enabled = false
	add_child(game)
	await physics_frames(3)
	var at: Vector2i = game.level.nearest_floor_cell(game.level.cell_at(game.player.global_position + Vector2(64.0, 0.0)))
	var merchant: Node2D = (load(MERCHANT_SCENE) as PackedScene).instantiate() as Node2D
	game.add_section_node(merchant)
	merchant.global_position = game.level.cell_center(at + Vector2i(1, 0))
	await physics_frames(2)
	var spot: Vector2i = game.level.cell_at(merchant.global_position)
	var cells: Array[Vector2i] = game.loot_cells(game.level.cell_center(at), 6)
	var by_him: Array[Vector2i] = []
	for cell: Vector2i in cells:
		if _apart(cell, spot) <= 1:
			by_him.append(cell)
	check(cells.size() == 6 and by_him.is_empty(), "a chest by a merchant drops its 6 things away from him %s" % [by_him])
	game.queue_free()
	await physics_frames(3)


func _secret_cell(layout: SectionLayout, id: StringName) -> Vector2i:
	for entry: Dictionary in layout.items:
		if entry.get("secret", false) and entry["id"] == id:
			return entry["cell"]
	return SectionBuilder.NO_CELL


func _apart(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))
