extends TestCase
## Headless test for stage 53: a dead enemy's corpse goes up in a puff (death_poof)
## when its time on the ground is over, drawn bigger over a big body, then is freed.

const ENEMY_SCENE: String = "res://actors/enemies/enemy.tscn"
const SKELETON: String = "res://actors/enemies/skeleton.tres"
const POOF: String = "res://assets/art/fx/death_poof.png"
const TIMEOUT_FRAMES: int = 180
const SETTLE_FRAMES: int = 90


func run() -> void:
	await _test_skeleton_corpse()
	await _test_size()
	# The bone chips and the death sound outlive the corpse: let them end before the quit.
	await physics_frames(SETTLE_FRAMES)


## A skeleton dies: its corpse lies on the ground, then a puff plays over it and the
## corpse is gone.
func _test_skeleton_corpse() -> void:
	var enemy: Enemy = (load(ENEMY_SCENE) as PackedScene).instantiate() as Enemy
	enemy.data = load(SKELETON) as EnemyData
	enemy.position = Vector2(200.0, 150.0)
	add_child(enemy)
	await physics_frames(2)
	var look: ActorSpriteAnimator = enemy.visual as ActorSpriteAnimator
	check(look != null and look.corpse_effect == load(POOF), "the enemy's corpse puff is death_poof")
	look.corpse_time = 0.5
	look.corpse_fade_time = 0.05
	enemy.health.take_damage(DamageInfo.new(9999, null, &"test"))
	await physics_frames(2)
	var corpse: AnimatedSprite2D = _corpse()
	check(corpse != null and not is_instance_valid(enemy), "the enemy is gone and its corpse lies on the ground")
	var puff: StripSprite = _puff()
	check(puff != null and not puff.visible and not puff.is_playing(), "the puff waits hidden by the corpse")
	for i in TIMEOUT_FRAMES:
		if puff == null or puff.visible:
			break
		await physics_frames(1)
	check(puff != null and puff.visible and puff.is_playing() and puff.scale == Vector2.ONE, "a puff plays over the skeleton's corpse at its own size")
	if puff != null and corpse != null:
		check(puff.global_position.distance_to(corpse.global_position) < 16.0, "the puff is on the corpse")
	for i in TIMEOUT_FRAMES:
		if not is_instance_valid(corpse) and _puff() == null:
			break
		await physics_frames(1)
	check(not is_instance_valid(corpse) and _puff() == null, "the corpse and the puff are freed afterwards")


## The puff is one size per 32 px of the corpse's frame: 1x for 24 px, 2x for 64 px,
## 3x for 96 px; none without a picture.
func _test_size() -> void:
	var sizes: Array[int] = []
	for path: String in ["res://assets/art/enemies/skeleton_frames.tres", "res://assets/art/enemies/guardian_frames.tres",
			"res://assets/art/enemies/sun_pharaoh_frames.tres"]:
		var corpse: AnimatedSprite2D = AnimatedSprite2D.new()
		corpse.sprite_frames = load(path) as SpriteFrames
		corpse.animation = &"death"
		add_child(corpse)
		var puff: StripSprite = ActorSpriteAnimator.make_corpse_effect(corpse, load(POOF) as Texture2D, 4, 12.0)
		sizes.append(int(puff.scale.x) if puff != null else 0)
		check(ActorSpriteAnimator.make_corpse_effect(corpse, null, 4, 12.0) == null, "no puff without a picture")
		corpse.queue_free()
		if puff != null:
			puff.queue_free()
	check(sizes == ([1, 2, 3] as Array[int]), "puff sizes by corpse 24 / 64 / 96 px: %s" % [sizes])
	await physics_frames(2)


func _corpse() -> AnimatedSprite2D:
	for child: Node in get_children():
		if child is AnimatedSprite2D and not child is ActorSpriteAnimator and not child.is_queued_for_deletion():
			return child as AnimatedSprite2D
	return null


func _puff() -> StripSprite:
	for child: Node in get_children():
		var strip: StripSprite = child as StripSprite
		if strip != null and strip.texture == load(POOF) and not strip.is_queued_for_deletion():
			return strip
	return null
