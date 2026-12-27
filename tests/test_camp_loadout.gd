extends TestCase
## Headless test for stage 56, the camp's new places: the weapon rack sets the starting
## weapon (the player holds it at once), the training post the basic skill (a dummy to
## try them on stands by it), the mirror sells skins for ruin shards and dresses the hero
## (a recolour as a palette-swap material); the skins and the one worn are saved. With
## the progress between runs the main menu goes straight to the camp.

const CAMP_SCENE: String = "res://camp/camp.tscn"


func run() -> void:
	var saved: Dictionary = Progress.to_dictionary()
	var persist: bool = Progress.persist
	var unlock_all: bool = Progress.unlock_all
	Progress.persist = false
	Progress.unlock_all = false
	await _test_rack_and_post()
	await _test_mirror()
	_test_save()
	Progress.from_dictionary(saved)
	Progress.persist = persist
	Progress.unlock_all = unlock_all


func _add_camp() -> Camp:
	var camp: Camp = (load(CAMP_SCENE) as PackedScene).instantiate() as Camp
	camp.change_scene_on_enter = false
	add_child(camp)
	await physics_frames(3)
	return camp


func _test_rack_and_post() -> void:
	var weapon_before: WeaponData = GameManager.starting_weapon
	var skill_before: SkillData = GameManager.starting_skill
	var camp: Camp = await _add_camp()
	var reached: Dictionary = camp.level.grid.reachable_floor(camp.marks[Camp.MARK_START])
	check(camp.rack != null and camp.post != null and camp.mirror != null
			and reached.has(camp.marks[Camp.MARK_RACK] + Vector2i.DOWN) and reached.has(camp.marks[Camp.MARK_POST] + Vector2i.DOWN)
			and reached.has(camp.marks[Camp.MARK_MIRROR] + Vector2i.DOWN), "the rack, the training post and the mirror stand in reach")
	check(camp.dummy != null, "a dummy to try weapons on stands by the post")
	camp.rack.interact(camp.player)
	var weapons: Array[Button] = camp.choice_screen.get_buttons()
	check(camp.choice_screen.is_open() and weapons.size() == camp.loadout.weapons.size(), "the rack offers the starting weapons")
	var other: WeaponData = camp.loadout.weapons[1] if camp.loadout.weapons[0] == GameManager.starting_weapon else camp.loadout.weapons[0]
	weapons[camp.loadout.weapons.find(other)].pressed.emit()
	await physics_frames(2)
	check(GameManager.starting_weapon == other and camp.player.get_weapon_slots() == ([other] as Array[WeaponData])
			and not camp.choice_screen.is_open(), "taking %s: the run starts with it, the player holds only it" % other.id)
	camp.post.interact(camp.player)
	var skills: Array[SkillData] = camp.loadout.offered_skills()
	var other_skill: SkillData = skills[1] if skills[0] == GameManager.starting_skill else skills[0]
	camp.choice_screen.get_buttons()[skills.find(other_skill)].pressed.emit()
	await physics_frames(2)
	check(GameManager.starting_skill == other_skill and camp.player.skill.data == other_skill,
			"training %s at the post: it is the basic skill from now on" % other_skill.id)
	GameManager.starting_weapon = weapon_before
	GameManager.starting_skill = skill_before
	camp.queue_free()
	await physics_frames(2)


func _test_mirror() -> void:
	Progress.reset()
	var camp: Camp = await _add_camp()
	var skins: Array[SkinData] = camp.skin_catalog.skins
	check(skins.size() >= 1 and skins[0].price == 0 and Progress.owns_skin(skins[0]), "the hero's own look is free")
	var paid: SkinData = null
	for skin: SkinData in skins:
		if skin.price > 0:
			paid = skin
			break
	if paid == null:
		check(true, "no skin for sale yet (the art is still coming)")
		camp.queue_free()
		await physics_frames(2)
		return
	camp.mirror.interact(camp.player)
	var row: Button = camp.choice_screen.get_buttons()[skins.find(paid)]
	check(row.disabled, "without shards a skin for sale cannot be taken")
	Progress.add_shards(paid.price)
	camp.choice_screen.show_options("", camp._skin_options())
	camp.choice_screen.get_buttons()[skins.find(paid)].pressed.emit()
	await physics_frames(2)
	var sprite: AnimatedSprite2D = camp.player.get_node(^"Sprite") as AnimatedSprite2D
	check(Progress.owns_skin(paid) and Progress.shards == 0 and Progress.skin_id == paid.id,
			"bought for %d shards and worn" % paid.price)
	check((sprite.material != null) == paid.is_recolor() and (paid.sprite_frames == null or sprite.sprite_frames == paid.sprite_frames),
			"the hero is dressed in it")
	camp.choice_screen.get_buttons()[0].pressed.emit()
	await physics_frames(2)
	var own_frames: SpriteFrames = sprite.sprite_frames
	check(Progress.skin_id == skins[0].id and sprite.material == null, "back to the hero's own look for nothing")
	_check_characters(skins, sprite, own_frames)
	camp.choice_screen.close()
	camp.queue_free()
	await physics_frames(2)


## A character skin (its own SpriteFrames) must have every animation of the hero with
## the same number of frames, so the player's animation code works in it unchanged. Only
## the weapons' own attacks may be missing: the skin then plays its plain attack (stage 64).
func _check_characters(skins: Array[SkinData], sprite: AnimatedSprite2D, own_frames: SpriteFrames) -> void:
	for skin: SkinData in skins:
		if skin.sprite_frames == null:
			continue
		var missing: Array[String] = []
		for animation: StringName in own_frames.get_animation_names():
			if String(animation).get_slice("_", 0) in ["hammer", "chakram"] and not skin.sprite_frames.has_animation(animation):
				continue
			if not skin.sprite_frames.has_animation(animation) \
					or skin.sprite_frames.get_frame_count(animation) != own_frames.get_frame_count(animation):
				missing.append(String(animation))
		check(missing.is_empty(), "the %s has every animation of the hero %s" % [skin.id, missing])
		SkinCatalog.apply(skin, sprite, own_frames)
		check(sprite.sprite_frames == skin.sprite_frames and sprite.material == null, "the %s skin swaps the frames" % skin.id)
	SkinCatalog.apply(skins[0], sprite, own_frames)
	check(sprite.sprite_frames == own_frames, "the hero's own frames come back")


func _test_save() -> void:
	Progress.reset()
	Progress.owned_skins.append(&"test_skin")
	Progress.skin_id = &"test_skin"
	var data: Dictionary = Progress.to_dictionary()
	Progress.reset()
	Progress.from_dictionary(data)
	check(Progress.owned_skins == ([&"test_skin"] as Array[StringName]) and Progress.skin_id == &"test_skin",
			"the skins bought and the one worn are saved")
	Progress.from_dictionary({"version": 1, "shards": 3})
	check(Progress.owned_skins.is_empty() and Progress.skin_id == &"", "an older save has none")
