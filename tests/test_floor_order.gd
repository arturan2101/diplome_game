extends TestCase
## Headless test for what lies on the floor (stage 66): a corpse is over the floor tiles and
## under the actors. With a negative z_index it was under the tiles, so nobody ever saw an
## enemy's death animation.

const GAME_SCENE: String = "res://main/main.tscn"


func run() -> void:
	var write_was: bool = Telemetry.write_enabled
	Telemetry.write_enabled = false
	GameManager.config = GameManager.load_config("full")
	GameManager.start_run(66)
	var game: Game = (load(GAME_SCENE) as PackedScene).instantiate() as Game
	game.death_screen_enabled = false
	add_child(game)
	await physics_frames(2)
	var enemy: Enemy = game._create_enemy(load("res://actors/enemies/skeleton.tres") as EnemyData, game.level.cell_at(game.player.global_position))
	game._contents.add_child(enemy)
	await physics_frames(2)
	enemy.health.take_damage(DamageInfo.new(9999, game.player, &"sword"))
	await physics_frames(3)
	var corpse: AnimatedSprite2D = null
	for child: Node in game._contents.get_children():
		if child is AnimatedSprite2D and (child as AnimatedSprite2D).animation == &"death":
			corpse = child as AnimatedSprite2D
	check(corpse != null and corpse.z_index >= 0 and corpse.get_index() == 0,
			"a corpse is drawn over the floor and before the section's actors")
	game.queue_free()
	GameManager.config = GameManager.DEFAULT_CONFIG
	Telemetry.write_enabled = write_was
	await physics_frames(3)
