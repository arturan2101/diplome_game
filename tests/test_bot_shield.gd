extends TestCase
## Headless test for bots against the shield skeleton (stage 67): with a crossbow the bot
## holds its fire in front of the shield and walks round it; with a bow it draws fully,
## which breaks the guard (stage 68); the chakram, which comes back from behind, is thrown
## anyway.

const GAME_SCENE: String = "res://main/main.tscn"


func run() -> void:
	var write_was: bool = Telemetry.write_enabled
	Telemetry.write_enabled = false
	GameManager.config = GameManager.load_config("full")
	GameManager.start_run(67)
	var game: Game = (load(GAME_SCENE) as PackedScene).instantiate() as Game
	game.death_screen_enabled = false
	add_child(game)
	await physics_frames(2)
	var bot: BotPlayer = game.add_bot(BotPlayer.load_profile("mid"))
	var player: Player = game.player
	var shielded: ShieldSkeleton = game._create_enemy(load("res://actors/enemies/skeleton_shield.tres") as EnemyData,
			game.level.cell_at(player.global_position)) as ShieldSkeleton
	game._contents.add_child(shielded)
	shielded.global_position = player.global_position + Vector2(60.0, 0.0)
	player.replace_weapons(load("res://combat/weapons/crossbow.tres") as WeaponData)
	shielded.shield_direction = Vector2.LEFT
	check(bot._shield_stops(player, shielded) and not bot._handle_attack(player, shielded, 0.02)
			and not bot._approach_point(player, shielded).is_equal_approx(shielded.global_position),
			"before the shield the crossbow bot does not shoot and heads for its side")
	shielded.shield_direction = Vector2.RIGHT
	check(not bot._shield_stops(player, shielded), "from behind it shoots")
	player.replace_weapons(load("res://combat/weapons/bow.tres") as WeaponData)
	shielded.shield_direction = Vector2.LEFT
	check(not bot._shield_stops(player, shielded) and bot._must_draw_fully(player, shielded), "with a bow it draws fully")
	shielded.shield_direction = Vector2.RIGHT
	check(not bot._must_draw_fully(player, shielded), "from behind any shot will do")
	player.replace_weapons(load("res://combat/weapons/chakram.tres") as WeaponData)
	shielded.shield_direction = Vector2.LEFT
	check(not bot._shield_stops(player, shielded), "the chakram is thrown at the shield too")
	game.queue_free()
	GameManager.config = GameManager.DEFAULT_CONFIG
	Telemetry.write_enabled = write_was
	await physics_frames(3)
