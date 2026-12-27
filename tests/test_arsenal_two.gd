extends TestCase
## Headless test for stage 64: the war hammer (a wind-up before the blow, a slam all round
## that stuns), the chakram (one disc that cuts on the way out and back, caught before the
## next throw), the shockwave (hurts, pushes, stuns, stops arrows), and where they turn up
## (chests, the camp, the menu) only with ExperimentConfig.arsenal_two.

const HAMMER: String = "res://combat/weapons/hammer.tres"
const CHAKRAM: String = "res://combat/weapons/chakram.tres"
const SHOCKWAVE: String = "res://combat/skills/shockwave.tres"
const PLAYER_SCENE: String = "res://actors/player/player.tscn"
const GAME_SCENE: String = "res://main/main.tscn"
const LOADOUT: String = "res://camp/loadout_options.tres"
const HP: int = 1000
const ORIGIN: Vector2 = Vector2(100.0, 100.0)


func run() -> void:
	await _test_hammer()
	await _test_hammer_stuns()
	await _test_chakram()
	await _test_chakram_wall()
	await _test_shockwave()
	await _test_animations()
	await _test_pools()


func _test_hammer() -> void:
	var hammer: MeleeWeaponData = load(HAMMER) as MeleeWeaponData
	var ahead: Hurtbox = _add_target(ORIGIN + Vector2(22.0, 0.0))
	var behind: Hurtbox = _add_target(ORIGIN + Vector2(-30.0, 0.0))
	var weapon: MeleeWeapon = await _wield(hammer) as MeleeWeapon
	weapon.try_attack(Vector2.RIGHT)
	await physics_frames(4)
	check(weapon.is_winding_up() and ahead.health.hp == HP and weapon.get_move_speed_multiplier() < 1.0,
			"the hammer winds up first: no hit yet, slower steps")
	await physics_frames(14)
	check(ahead.health.hp == HP - hammer.combo[0].damage and behind.health.hp == HP, "then the swing hits what is in front")
	await physics_frames(14)
	weapon.try_attack(Vector2.RIGHT)
	await physics_frames(40)
	check(ahead.health.hp == HP - hammer.combo[0].damage - hammer.combo[1].damage
			and behind.health.hp == HP - hammer.combo[1].damage, "the slam hits all round")
	var reports: Array[int] = []
	weapon.attack_performed.connect(func(_step: int, hits: int) -> void: reports.append(hits))
	await physics_frames(60)
	weapon.try_attack(Vector2.RIGHT)
	await physics_frames(2)
	weapon.cancel_attack()
	await physics_frames(30)
	check(reports == ([0] as Array[int]) and ahead.health.hp == HP - hammer.combo[0].damage - hammer.combo[1].damage,
			"a blow cancelled in its wind-up never falls (reported as a miss)")
	var names: Array[String] = []
	for line: Dictionary in hammer.get_card_stats():
		names.append(line["name"])
	check(names == (["Damage", "Hits/s", "Reach", "Stun", "Crit"] as Array[String]), "its card: %s" % [names])
	await _clean_up([weapon.get_parent(), ahead, behind])


func _test_hammer_stuns() -> void:
	var enemy: Enemy = _add_enemy(ORIGIN + Vector2(20.0, 0.0))
	var weapon: MeleeWeapon = await _wield(load(HAMMER) as WeaponData) as MeleeWeapon
	weapon._next_step_index = 1
	weapon.try_attack(Vector2.RIGHT)
	await physics_frames(24)
	check(enemy.is_stunned(), "the slam stuns an enemy")
	await _clean_up([weapon.get_parent(), enemy])


func _test_chakram() -> void:
	var chakram: ChakramWeaponData = load(CHAKRAM) as ChakramWeaponData
	var near: Hurtbox = _add_target(ORIGIN + Vector2(40.0, 0.0))
	var far: Hurtbox = _add_target(ORIGIN + Vector2(90.0, 0.0))
	var weapon: ChakramWeapon = await _wield(chakram) as ChakramWeapon
	var reports: Array[int] = []
	weapon.attack_performed.connect(func(_step: int, hits: int) -> void: reports.append(hits))
	weapon.try_attack(Vector2.RIGHT)
	weapon.release_attack(Vector2.RIGHT)
	check(weapon.is_ranged() and not weapon.has_disc(), "a press throws the disc")
	await physics_frames(20)
	weapon.try_attack(Vector2.RIGHT)
	weapon.release_attack(Vector2.RIGHT)
	check(near.health.hp == HP - chakram.damage and far.health.hp == HP - chakram.damage, "it cuts everyone on its way out")
	await physics_frames(60)
	check(near.health.hp == HP - 2 * chakram.damage and far.health.hp == HP - 2 * chakram.damage
			and weapon.has_disc() and reports == ([4] as Array[int]), "and once more on its way back; a press in between throws nothing")
	weapon.try_attack(Vector2.RIGHT)
	await physics_frames(90)
	weapon.release_attack(Vector2.RIGHT)
	check(reports.size() == 2, "held, it throws again once caught (%d throws done)" % reports.size())
	await physics_frames(90)
	weapon.try_attack(Vector2.RIGHT)
	weapon.release_attack(Vector2.RIGHT)
	for node: Node in get_tree().get_nodes_in_group(Arrow.GROUP):
		node.queue_free()
	await physics_frames(2)
	check(weapon.has_disc(), "a disc cleared with its section is in the hand again")
	await _clean_up([weapon.get_parent(), near, far])


func _test_chakram_wall() -> void:
	var wall: StaticBody2D = StaticBody2D.new()
	wall.collision_layer = TestFactory.WORLD_LAYER
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(8.0, 80.0)
	shape.shape = rect
	wall.add_child(shape)
	wall.position = ORIGIN + Vector2(50.0, 0.0)
	add_child(wall)
	var behind: Hurtbox = _add_target(ORIGIN + Vector2(62.0, 0.0))
	var weapon: ChakramWeapon = await _wield(load(CHAKRAM) as WeaponData) as ChakramWeapon
	weapon.try_attack(Vector2.RIGHT)
	weapon.release_attack(Vector2.RIGHT)
	await physics_frames(40)
	check(behind.health.hp == HP and weapon.has_disc(), "a wall turns the disc back, nobody behind it is cut")
	await _clean_up([weapon.get_parent(), behind, wall])


func _test_shockwave() -> void:
	var data: ShockwaveSkillData = load(SHOCKWAVE) as ShockwaveSkillData
	var player: Player = (load(PLAYER_SCENE) as PackedScene).instantiate() as Player
	player.position = ORIGIN
	add_child(player)
	await physics_frames(2)
	player.set_skill(data)
	var near: Enemy = _add_enemy(ORIGIN + Vector2(30.0, 0.0))
	var far: Enemy = _add_enemy(ORIGIN + Vector2(90.0, 0.0))
	await physics_frames(2)
	var arrow: Arrow = Arrow.new()
	arrow.target_mask = TestFactory.PLAYER_HURTBOX_LAYER
	arrow.setup(DamageInfo.new(5, near, &"archer"), Vector2.UP, 1.0, 100.0)
	add_child(arrow)
	arrow.global_position = ORIGIN + Vector2(-20.0, 0.0)
	var far_hp: int = far.health.hp
	var near_hp: int = near.health.hp
	player.skill.press(Vector2.RIGHT)
	check(near.health.hp == near_hp - data.damage and near.is_stunned() and near.velocity.x > 0.0,
			"the shockwave hurts, pushes away and stuns an enemy in its ring")
	check(far.health.hp == far_hp and not far.is_stunned(), "not one outside it")
	check(arrow.is_queued_for_deletion() and not player.skill.is_ready(), "enemy arrows inside are gone, and the skill cools down")
	await _clean_up([player, near, far])


## The hero raises the hammer with its wind-up and strikes with the blow; the throw shows
## as the disc leaves; a skin without these animations uses its plain attack.
func _test_animations() -> void:
	var player: Player = (load(PLAYER_SCENE) as PackedScene).instantiate() as Player
	player.position = ORIGIN
	add_child(player)
	await physics_frames(2)
	var sprite: ActorSpriteAnimator = player.find_children("*", "ActorSpriteAnimator", true, false)[0] as ActorSpriteAnimator
	player.replace_weapons(load(HAMMER) as WeaponData)
	await _frames(3)
	player.weapon.try_attack(Vector2.RIGHT)
	await _frames(3)
	check(String(sprite.animation).begins_with("hammer_") and sprite.frame < ActorSpriteAnimator.HEAVY_STRIKE_FRAME,
			"the hammer is raised in its wind-up: %s %d" % [sprite.animation, sprite.frame])
	while (player.weapon as MeleeWeapon).is_winding_up():
		await _frames(1)
	await _frames(1)
	check(String(sprite.animation).begins_with("hammer_") and sprite.frame >= ActorSpriteAnimator.HEAVY_STRIKE_FRAME, "and comes down with the blow")
	await physics_frames(60)
	player.replace_weapons(load(CHAKRAM) as WeaponData)
	await _frames(3)
	player.weapon.try_attack(Vector2.RIGHT)
	player.weapon.release_attack(Vector2.RIGHT)
	check(String(sprite.animation).begins_with("chakram_"), "the throw has its own animation")
	await physics_frames(90)
	var plain: SpriteFrames = sprite.sprite_frames.duplicate() as SpriteFrames
	for direction: String in ["down", "left", "right", "up"]:
		plain.remove_animation(StringName("chakram_" + direction))
	sprite.sprite_frames = plain
	player.weapon.try_attack(Vector2.RIGHT)
	player.weapon.release_attack(Vector2.RIGHT)
	check(String(sprite.animation).begins_with("attack_"), "a skin without it plays its attack")
	await physics_frames(90)
	await _clean_up([player])


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _test_pools() -> void:
	var saved: ExperimentConfig = GameManager.config
	var loadout: LoadoutOptions = load(LOADOUT) as LoadoutOptions
	var on: ExperimentConfig = GameManager.load_config("full").duplicate() as ExperimentConfig
	var off: ExperimentConfig = on.duplicate() as ExperimentConfig
	off.arsenal_two = false
	GameManager.config = on
	var pool: Array[StringName] = await _chest_pool()
	check(pool.has(&"hammer") and pool.has(&"chakram") and pool.size() == 7 and loadout.offered_skills().size() == 5
			and on.to_dictionary().get("arsenal_two") == true, "with arsenal_two: seven weapons in chests, five skills in the camp")
	GameManager.config = off
	pool = await _chest_pool()
	check(pool.size() == 5 and loadout.offered_skills().size() == 4 and not off.to_dictionary().has("arsenal_two"),
			"without it as before, and the log does not mention it")
	check(not GameManager.load_config("clean").arsenal_two and not GameManager.load_config("clean_soft").arsenal_two,
			"it is off in the clean series and the playtest")
	GameManager.config = saved


func _chest_pool() -> Array[StringName]:
	GameManager.start_run(64)
	var game: Game = (load(GAME_SCENE) as PackedScene).instantiate() as Game
	game.death_screen_enabled = false
	add_child(game)
	await physics_frames(1)
	var ids: Array[StringName] = []
	for weapon_data: WeaponData in game.chest_weapons.weapons:
		ids.append(weapon_data.id)
	game.queue_free()
	await physics_frames(2)
	return ids


func _wield(weapon_data: WeaponData) -> Weapon:
	var wielder: Node2D = Node2D.new()
	wielder.position = ORIGIN
	add_child(wielder)
	var weapon: Weapon = weapon_data.weapon_scene.instantiate() as Weapon
	weapon.setup(weapon_data, wielder)
	wielder.add_child(weapon)
	await physics_frames(2)
	return weapon


func _add_target(at: Vector2) -> Hurtbox:
	var health: Health = Health.new()
	health.max_hp = HP
	var hurtbox: Hurtbox = Hurtbox.new()
	hurtbox.collision_layer = TestFactory.ENEMY_HURTBOX_LAYER
	hurtbox.collision_mask = 0
	hurtbox.health = health
	hurtbox.add_child(health)
	hurtbox.add_child(TestFactory.circle_shape(4.0))
	hurtbox.position = at
	add_child(hurtbox)
	return hurtbox


func _add_enemy(at: Vector2) -> Enemy:
	var enemy: Enemy = (load("res://actors/enemies/enemy.tscn") as PackedScene).instantiate() as Enemy
	enemy.data = load("res://actors/enemies/skeleton.tres") as EnemyData
	enemy.position = at
	add_child(enemy)
	return enemy


func _clean_up(nodes: Array) -> void:
	for node: Node in nodes:
		node.queue_free()
	await physics_frames(3)
