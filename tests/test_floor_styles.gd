extends TestCase
## Headless test for the floor styles of stage 42: the style by depth, the level drawing
## with another theme (walls keep their collision, the fire ruins' pits are animated
## lava), the style's floor decals, the full game switching styles and the clean series
## keeping the ruins.

const RUINS: String = "res://level/ruins_theme.tres"
const FLOODED: String = "res://level/flooded_theme.tres"
const FIRE: String = "res://level/fire_theme.tres"
const GAME_SCENE: String = "res://main/main.tscn"
const CLEAN: String = "res://experiment/clean.tres"
const MAP: String = """########
#......#
#..~~..#
#..~~..#
#......#
########"""


const COVER_MAP: String = """##########
#%%%%%%%%#
#........#
#.%%.%%..#
#........#
##########"""


func run() -> void:
	await _test_level_themes()
	await _test_style_props()
	await _test_game()


## Stage 51: every floor style past the ruins dresses its rooms with its own props:
## obstacles on cover cells, wall details, a light on the walls, rubble in the doors.
func _test_style_props() -> void:
	var dressed: Array[String] = []
	var bare: Array[String] = []
	for theme: TileTheme in GameManager.floor_style_table().themes:
		if theme.style_id == &"ruins":
			continue
		var pieces_fit: bool = not theme.cover_pieces.is_empty()
		for piece: Texture2D in theme.cover_pieces:
			pieces_fit = pieces_fit and piece != null and piece.get_width() in [16, 32] and piece.get_height() in [16, 24, 32]
		if pieces_fit and theme.cover_piece_chance > 0.0 and theme.wall_details != null and theme.wall_detail_chance > 0.0 \
				and theme.wall_light != null and theme.wall_light.get_width() == theme.wall_light_frames * theme.tile_size \
				and theme.door_seal != null:
			dressed.append(String(theme.style_id))
		else:
			bare.append(String(theme.style_id))
	check(bare.is_empty() and dressed.size() >= 4, "every style past the ruins has its props (dressed %s, bare %s)" % [dressed, bare])
	for path: String in [FLOODED, FIRE]:
		var theme: TileTheme = load(path) as TileTheme
		var level: Level = Level.new()
		add_child(level)
		level.set_theme(theme)
		level.build(LevelGrid.from_text(COVER_MAP))
		var own: bool = true
		var obstacles: Array[Dictionary] = level.obstacles()
		for obstacle: Dictionary in obstacles:
			own = own and theme.cover_pieces.has(obstacle["piece"])
		check(not obstacles.is_empty() and own, "the %s rooms stand their own obstacles on cover (%d)" % [theme.style_id, obstacles.size()])
		level.queue_free()
		await physics_frames(1)


func _test_level_themes() -> void:
	var level: Level = Level.new()
	add_child(level)
	level.build(LevelGrid.from_text(MAP))
	var ground: TileMapLayer = level.get_node("Ground") as TileMapLayer
	# The corner cell takes a pit edge tile since stage 54; still tiles either way, no lava.
	check(ground.get_cell_source_id(Vector2i(3, 2)) in [Level.HAZARD_SOURCE, Level.PIT_EDGE_SOURCE]
			and ground.get_cell_source_id(Vector2i(3, 2)) != Level.LAVA_SOURCE, "the ruins draw still pit tiles")
	level.set_theme(load(FIRE) as TileTheme)
	level.build(LevelGrid.from_text(MAP))
	# Tile collision is built over the next frames.
	await physics_frames(3)
	var lava: TileSetAtlasSource = ground.tile_set.get_source(Level.LAVA_SOURCE) as TileSetAtlasSource
	check(ground.get_cell_source_id(Vector2i(3, 2)) == Level.LAVA_SOURCE and ground.get_cell_atlas_coords(Vector2i(3, 2)) == Vector2i(0, 0)
			and ground.get_cell_atlas_coords(Vector2i(3, 3)) == Vector2i(0, 1), "the fire ruins' pits are lava: edge on top, inside below")
	check(lava != null and lava.get_tile_animation_frames_count(Vector2i(0, 0)) == 4, "the lava runs through four frames")
	var space: PhysicsDirectSpaceState2D = level.get_world_2d().direct_space_state
	var ray: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(level.cell_center(Vector2i(1, 1)),
			level.cell_center(Vector2i(1, 1)) + Vector2(0.0, -40.0), 1)
	check(not space.intersect_ray(ray).is_empty(), "the fire ruins' walls still stop things")
	var decor: LevelDecor = LevelDecor.new()
	level.add_child(decor)
	await physics_frames(1)
	decor._grid = level.grid
	decor._rebuild()
	check(decor._decals == (load(FIRE) as TileTheme).floor_decals, "the decor scatters the style's own decals")
	level.queue_free()
	await physics_frames(2)


func _test_game() -> void:
	var saved: ExperimentConfig = GameManager.config
	GameManager.start_run(4200)
	var game: Game = (load(GAME_SCENE) as PackedScene).instantiate() as Game
	game.death_screen_enabled = false
	add_child(game)
	await physics_frames(2)
	var styles: Array[String] = []
	for depth in 11:
		styles.append(game.floor_theme_for(depth).display_name)
	check(styles == (["The Ruins", "The Ruins", "The Fungal Catacombs", "The Fungal Catacombs", "The Flooded Halls",
			"The Flooded Halls", "The Buried Temple", "The Buried Temple", "The Burning Depths", "The Burning Depths",
			"The Ruins"] as Array[String]),
			"two depths per style, then round again: %s" % [styles])
	check(game.level.theme == load(RUINS), "a run starts in the ruins")
	GameManager.depth = 4
	game._start_section()
	await physics_frames(2)
	check(game.level.theme == load(FLOODED) and game.hud.banner.visible and game.hud.banner.text == "The Flooded Halls",
			"the fifth depth is flooded, and its name is shown")
	game.queue_free()
	await physics_frames(2)

	GameManager.config = load(CLEAN) as ExperimentConfig
	GameManager.start_run(4200)
	game = (load(GAME_SCENE) as PackedScene).instantiate() as Game
	game.death_screen_enabled = false
	add_child(game)
	await physics_frames(2)
	GameManager.depth = 4
	game._start_section()
	await physics_frames(2)
	check(game.level.theme == load(RUINS), "the clean series stays in the ruins")
	game.queue_free()
	GameManager.config = saved
	await physics_frames(2)
