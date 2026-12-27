extends TestCase
## Headless test for the fixes of stage 62: a button let go while the game is paused is
## still released for the weapon and the skill afterwards (the crossbow shot on by
## itself, the bow stayed drawn, the shield stayed up), and an arena wave without
## enemies is skipped instead of locking the doors for good.

const PLAYER_SCENE: String = "res://actors/player/player.tscn"
const GAME_SCENE: String = "res://main/main.tscn"
const CROSSBOW: String = "res://combat/weapons/crossbow.tres"
const BLOCK: String = "res://combat/skills/block.tres"
const RUN_SEED: int = 62
const HUGE_HP: int = 1000000


func run() -> void:
	await _test_release_in_pause()
	await _test_empty_wave()


func _test_release_in_pause() -> void:
	var player: Player = (load(PLAYER_SCENE) as PackedScene).instantiate() as Player
	player.starting_weapons = [load(CROSSBOW) as WeaponData] as Array[WeaponData]
	player.starting_skill = load(BLOCK) as SkillData
	add_child(player)
	await physics_frames(2)
	var shots: Array[int] = [0]
	player.weapon.attack_performed.connect(func(_step: int, _hits: int) -> void: shots[0] += 1)
	Input.action_press("attack")
	await physics_frames(2)
	await _release_while_paused("attack")
	await physics_frames(240)
	check(shots[0] == 1, "the attack button let go in a pause: the crossbow does not shoot on by itself (%d shots)" % shots[0])
	Input.action_press("skill")
	await physics_frames(2)
	var raised: bool = player.skill.blocks_attacks()
	await _release_while_paused("skill")
	await physics_frames(30)
	check(raised and not player.skill.blocks_attacks(), "the shield button let go in a pause: the shield comes down")
	player.queue_free()
	await physics_frames(2)


## Lets a held action go while the tree is paused, long enough that the frame of its
## release is over before the game goes on.
func _release_while_paused(action: StringName) -> void:
	get_tree().paused = true
	await get_tree().process_frame
	Input.action_release(action)
	for _i in 5:
		await get_tree().physics_frame
	get_tree().paused = false
	await physics_frames(2)


func _test_empty_wave() -> void:
	var write_was: bool = Telemetry.write_enabled
	Telemetry.write_enabled = false
	GameManager.start_run(RUN_SEED)
	while not GameManager.is_last_section_of_depth():
		GameManager.advance_section()
	var game: Game = (load(GAME_SCENE) as PackedScene).instantiate() as Game
	game.death_screen_enabled = false
	add_child(game)
	game.player.health.max_hp = HUGE_HP
	game.player.health.reset()
	await physics_frames(3)
	var room: Rect2i = game.layout.room_rects[game.layout.arena_room]
	game.player.teleport(game.level.cell_center(game.level.nearest_floor_cell(room.get_center())))
	await physics_frames(3)
	check(game.is_arena_sealed(), "the arena is sealed")
	# Two waves nobody was placed into, before whatever still waits.
	game._pending_waves.push_front([])
	game._pending_waves.push_front([])
	for _round in 6:
		for enemy: Enemy in game.get_enemies():
			enemy.hurtbox.receive_hit(DamageInfo.new(HUGE_HP, null, &"test"))
		await physics_frames(3)
	check(not game.is_arena_sealed() and game.gate.is_open, "waves without enemies are skipped and the doors open")
	game.queue_free()
	await physics_frames(2)
	Telemetry.write_enabled = write_was
