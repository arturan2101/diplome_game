extends TestCase
## Headless test of stage 70: the dragon roams about the hero on arcs of its own. It
## keeps moving over a standing hero and stays near; a short step of the hero does not
## move its area; a running hero is not lost; nothing jerks, also when it grows; the big
## dragon is slower; the views do not flicker; a breath needs a clear view of the target;
## and an orb by the hero's feet comes even if the dragon is away.

const CONFIG: String = "res://combat/dragon/dragon_config.tres"
const PLAYER_SCENE: String = "res://actors/player/player.tscn"
const DELTA: float = 1.0 / 60.0
const HERO_SPEED: float = 90.0


func run() -> void:
	_test_roaming()
	_test_running()
	_test_growing()
	_test_views()
	await _test_clear_view()
	await _test_orb_by_hero()


func _flight() -> DragonFlight:
	var config: DragonConfig = load(CONFIG) as DragonConfig
	var flight: DragonFlight = DragonFlight.new(config.flight, config.grown_flight)
	flight.snap_to(Vector2.ZERO)
	return flight


## Flies for these seconds over a standing hero: the farthest it got from the area's
## middle on each axis, its mean speed and its greatest change of speed in one frame.
func _roam(flight: DragonFlight, seconds: float) -> Dictionary:
	var far: Vector2 = Vector2.ZERO
	var path: float = 0.0
	var jerk: float = 0.0
	var steps: int = roundi(seconds / DELTA)
	for _i in steps:
		var before: Vector2 = flight.velocity
		flight.advance(Vector2.ZERO, DELTA)
		far = far.max(flight.position.abs())
		path += flight.velocity.length() * DELTA
		jerk = maxf(jerk, before.distance_to(flight.velocity))
	return {"far": far, "speed": path / seconds, "jerk": jerk}


func _test_roaming() -> void:
	var small: DragonFlight = _flight()
	var calm: Dictionary = _roam(small, 30.0)
	check(calm["speed"] > 10.0 and calm["far"].x > 20.0 and calm["far"].x < 40.0 and calm["far"].y < 45.0,
			"over a standing hero it keeps roaming and stays near (%s, %.0f px/s)" % [calm["far"], calm["speed"]])
	var big: DragonFlight = _flight()
	big.growth = 1.0
	big.snap_to(Vector2.ZERO)
	var heavy: Dictionary = _roam(big, 30.0)
	check(heavy["far"].x > calm["far"].x and heavy["jerk"] < calm["jerk"],
			"the big dragon makes wider arcs and turns more softly (%.2f < %.2f)" % [heavy["jerk"], calm["jerk"]])
	# A short step of the hero, inside the leash, changes nothing.
	var still: DragonFlight = _flight()
	var stepping: DragonFlight = _flight()
	for i in 120:
		still.advance(Vector2.ZERO, DELTA)
		stepping.advance(Vector2(still.small.leash * 0.9 * (1.0 if i / 20 % 2 == 0 else -1.0), 0.0), DELTA)
	check(still.position.is_equal_approx(stepping.position), "the hero's short steps do not move the dragon")


func _test_running() -> void:
	for growth: float in [0.0, 1.0]:
		var flight: DragonFlight = _flight()
		flight.growth = growth
		flight.snap_to(Vector2.ZERO)
		var hero: Vector2 = Vector2.ZERO
		var farthest: float = 0.0
		for _i in 600:
			hero.x += HERO_SPEED * DELTA
			flight.advance(hero, DELTA)
			farthest = maxf(farthest, flight.position.distance_to(hero))
		check(farthest < 170.0, "a running hero is not lost (%.0f px at growth %.0f)" % [farthest, growth])
		for _i in 180:
			flight.advance(hero, DELTA)
		check(flight.position.distance_to(hero) < 100.0, "it comes back once the hero stops")


func _test_growing() -> void:
	var flight: DragonFlight = _flight()
	var jump: float = 0.0
	for i in 240:
		if i > 60:
			flight.growth = minf(flight.growth + DELTA / 0.8, 1.0)
		var before: Vector2 = flight.position
		flight.advance(Vector2.ZERO, DELTA)
		jump = maxf(jump, before.distance_to(flight.position))
	check(jump < 2.0, "it glides over to the big dragon's arcs (%.2f px a frame at most)" % jump)


func _test_views() -> void:
	var ratio: float = 1.4
	check(Dragon.turned_view(Vector2.RIGHT, Vector2(10.0, 12.0), ratio) == Vector2.RIGHT
			and Dragon.turned_view(Vector2.RIGHT, Vector2(10.0, 15.0), ratio) == Vector2.DOWN
			and Dragon.turned_view(Vector2.DOWN, Vector2(12.0, 10.0), ratio) == Vector2.DOWN
			and Dragon.turned_view(Vector2.RIGHT, Vector2(-10.0, 0.0), ratio) == Vector2.LEFT,
			"a view gives way only to a clearly stronger direction")


## A hero with a dragon whose earth bar can breathe (or is empty).
func _add_dragon(at: Vector2, earth: float) -> Dragon:
	var player: Player = (load(PLAYER_SCENE) as PackedScene).instantiate() as Player
	add_child(player)
	player.global_position = at
	var dragon: Dragon = Dragon.new()
	var config: DragonConfig = (load(CONFIG) as DragonConfig).duplicate() as DragonConfig
	config.start_fill = PackedFloat32Array([0.0, 0.0, 0.0, earth])
	dragon.setup(player, config)
	add_child(dragon)
	await physics_frames(1)
	return dragon


func _test_clear_view() -> void:
	var origin: Vector2 = Vector2(6000.0, 2000.0)
	var dragon: Dragon = await _add_dragon(origin, 0.0)
	# A wall above the hero; the dragon is put behind it.
	var wall: StaticBody2D = StaticBody2D.new()
	wall.collision_layer = 1
	var shape: CollisionShape2D = CollisionShape2D.new()
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = Vector2(300.0, 16.0)
	shape.shape = box
	wall.add_child(shape)
	add_child(wall)
	wall.global_position = origin + Vector2(0.0, -24.0)
	var data: EnemyData = TestFactory.melee_enemy_data(&"dragon_flight_test")
	data.max_hp = 1000
	var enemy: Enemy = TestFactory.enemy(data)
	add_child(enemy)
	enemy.global_position = origin + Vector2(40.0, 0.0)
	dragon.flight.position = origin + Vector2(0.0, -40.0)
	dragon.essence.fills = PackedFloat32Array([0.0, 0.0, 0.0, 40.0])
	await physics_frames(2)
	check(dragon.get_spell(dragon.config.spell_of(3)).is_ready() and dragon._hurrying and enemy.health.hp == 1000,
			"behind a wall it does not breathe, it hurries to the hero")
	await physics_frames(40)
	check(not dragon.get_spell(dragon.config.spell_of(3)).is_ready() and enemy.health.hp < 1000, "with the target in sight it breathes")
	for node: Node in [dragon.player, dragon, wall, enemy]:
		node.queue_free()
	await physics_frames(2)


func _test_orb_by_hero() -> void:
	var origin: Vector2 = Vector2(7000.0, 2000.0)
	var dragon: Dragon = await _add_dragon(origin, 0.0)
	dragon.flight.position = origin + Vector2(-90.0, -20.0)
	await physics_frames(1)
	var orb: EssenceOrb = EssenceOrb.spawn(self, origin + Vector2(30.0, 0.0), &"fire", 12.0, dragon.config)
	await physics_frames(2)
	check(orb.is_flying(), "an orb near the hero flies to the dragon")
	for node: Node in [dragon.player, dragon, orb]:
		if is_instance_valid(node):
			node.queue_free()
	await physics_frames(2)
