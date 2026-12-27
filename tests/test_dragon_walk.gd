extends TestCase
## Headless test of stage 72: the maned Beast goes on its paws. Only its look walks; it
## stays on walkable floor, strolls and stands near a standing hero, runs after them round
## a wall, leaps only where there is no way over the floor, and shows its walking and
## standing loops when the art has them (else the flight loop).

const CONFIG: String = "res://combat/dragon/dragon_config.tres"
const PLAYER_SCENE: String = "res://actors/player/player.tscn"
const DELTA: float = 1.0 / 60.0
const HERO_SPEED: float = 90.0
const BEAST: int = 4
## Left and right rooms joined by a way round the wall at the bottom; the room at the far
## right lies behind a pit.
const ROOM: String = """
####################
#.......#......~~..#
#.......#......~~..#
#.......#......~~..#
#.......#......~~..#
#..............~~..#
####################
"""


func run() -> void:
	_test_which_walk()
	var level: Level = Level.new()
	add_child(level)
	level.build(LevelGrid.from_text(ROOM.strip_edges()))
	await physics_frames(1)
	_test_strolling(level)
	_test_following(level)
	_test_leaping(level)
	await _test_dragon(level)
	level.queue_free()
	await physics_frames(2)


func _config(look: int) -> DragonConfig:
	var config: DragonConfig = (load(CONFIG) as DragonConfig).duplicate() as DragonConfig
	config.apply_look(look)
	return config


func _walk(level: Level, growth: float = 0.0) -> DragonWalk:
	var config: DragonConfig = _config(BEAST)
	var walk: DragonWalk = DragonWalk.new(config.walk, config.grown_walk, level)
	walk.growth = growth
	return walk


func _test_which_walk() -> void:
	var right: bool = true
	for look in _config(0).looks.size():
		right = right and _config(look).walks() == (look == BEAST)
	check(right, "of all dragons only the maned beast walks")


func _test_strolling(level: Level) -> void:
	for growth: float in [0.0, 1.0]:
		var walk: DragonWalk = _walk(level, growth)
		var hero: Vector2 = level.cell_center(Vector2i(4, 3))
		walk.snap_to(hero)
		var standing: int = 0
		var on_floor: bool = true
		var flew: bool = false
		var farthest: float = 0.0
		var steps: int = 30 * 60
		for _i in steps:
			walk.advance(hero, DELTA)
			standing += int(not walk.is_moving())
			on_floor = on_floor and level.grid.is_walkable(level.cell_at(walk.position))
			flew = flew or walk.is_flying()
			farthest = maxf(farthest, walk.position.distance_to(hero))
		var share: float = float(standing) / steps
		check(on_floor and not flew and farthest < 80.0, "near a standing hero it stays on the floor and close (%.0f px)" % farthest)
		check(share > 0.2 and share < 0.95, "it strolls and stands in turn (stands %.0f%% of the time)" % (share * 100.0))


func _test_following(level: Level) -> void:
	var walk: DragonWalk = _walk(level)
	var hero: Vector2 = level.cell_center(Vector2i(6, 1))
	walk.snap_to(hero)
	# The hero walks round the wall into the middle room.
	var route: PackedVector2Array = level.find_path(hero, level.cell_center(Vector2i(10, 1)))
	var on_floor: bool = true
	var flew: bool = false
	for point: Vector2 in route:
		while hero.distance_to(point) > 1.0:
			hero = hero.move_toward(point, HERO_SPEED * DELTA)
			walk.advance(hero, DELTA)
			on_floor = on_floor and level.grid.is_walkable(level.cell_at(walk.position))
			flew = flew or walk.is_flying()
	for _i in 120:
		walk.advance(hero, DELTA)
		flew = flew or walk.is_flying()
	check(on_floor and not flew and walk.position.distance_to(hero) < 70.0,
			"it runs after the hero round the wall, over the floor (%.0f px left)" % walk.position.distance_to(hero))


func _test_leaping(level: Level) -> void:
	var walk: DragonWalk = _walk(level)
	walk.snap_to(level.cell_center(Vector2i(12, 3)))
	var hero: Vector2 = level.cell_center(Vector2i(18, 3))
	var flew: bool = false
	for _i in 180:
		walk.advance(hero, DELTA)
		flew = flew or walk.is_flying()
	check(flew and not walk.is_flying() and level.cell_at(walk.position).x >= 17, "over a pit without a way round it leaps, then walks again")


func _test_dragon(level: Level) -> void:
	var player: Player = (load(PLAYER_SCENE) as PackedScene).instantiate() as Player
	add_child(player)
	player.global_position = level.cell_center(Vector2i(4, 3))
	var config: DragonConfig = _config(BEAST)
	config.start_fill = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
	# The beast's look with walking and standing loops, as the art will have them.
	config.frames = config.frames.duplicate() as SpriteFrames
	for loops: Dictionary in [Dragon.WALK_LOOPS, Dragon.IDLE_LOOPS]:
		for flying: StringName in loops:
			if config.frames.has_animation(loops[flying]):
				continue
			config.frames.add_animation(loops[flying])
			config.frames.add_frame(loops[flying], config.frames.get_frame_texture(flying, 0))
	var dragon: Dragon = Dragon.new()
	dragon.setup(player, config)
	add_child(dragon)
	await physics_frames(2)
	check(dragon.flight is DragonWalk and (dragon.flight as DragonWalk).level == level and String(dragon.sprite.animation).begins_with("idle_"),
			"the beast in the game walks on the level's floor and stands at first (%s)" % dragon.sprite.animation)
	check(dragon.sprite.position.y < 0.0, "its place is under its paws, the body above it")
	player.global_position = level.cell_center(Vector2i(4, 5)) + Vector2(60.0, 0.0)
	await physics_frames(12)
	check(String(dragon.sprite.animation).begins_with("walk_"), "after the hero it walks (%s)" % dragon.sprite.animation)
	for loop: StringName in Dragon.WALK_LOOPS.values() + Dragon.IDLE_LOOPS.values():
		config.frames.remove_animation(loop)
	await physics_frames(2)
	check(dragon._loop() == Dragon.animation_for(dragon._view), "without such loops it shows the flight loop")
	for node: Node in [player, dragon]:
		node.queue_free()
	await physics_frames(2)
