extends Node
## Manual preview of stage 64: in the proving ground's arena, three moments each of the
## hammer's slam, the chakram's flight and the shockwave (hammer_0.png ...), then quits.
## Not part of the test suite.
## Usage: godot --path . res://tests/manual/arsenal_two_preview.tscn -- <folder>

const SANDBOX_SCENE: PackedScene = preload("res://tools/sandbox/sandbox.tscn")
const ENEMY_SCENE: PackedScene = preload("res://actors/enemies/enemy.tscn")
const SKELETON: EnemyData = preload("res://actors/enemies/skeleton.tres")
## Physics frames after the press at which a picture is taken.
const MOMENTS: Dictionary = {
	"hammer": [10, 20, 28],
	"chakram": [2, 14, 34],
	"shockwave": [3, 9, 20],
}
## Size of the saved part of the screen, in window pixels.
const CUT_SIZE: Vector2i = Vector2i(430, 360)

var _out_dir: String = "user://arsenal_two_preview"


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		_out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(_out_dir)
	for what: String in MOMENTS:
		await _show(what)
	get_tree().quit()


func _show(what: String) -> void:
	var ground: Sandbox = SANDBOX_SCENE.instantiate() as Sandbox
	add_child(ground)
	await _frames(3)
	var setup: SandboxSetup = SandboxSetup.new()
	setup.wave_size = 0
	ground.start(setup)
	await _frames(5)
	var player: Player = ground.player
	player.health.make_invulnerable(60.0)
	if what == "shockwave":
		player.set_skill(load("res://combat/skills/shockwave.tres") as SkillData)
	else:
		player.replace_weapons(load("res://combat/weapons/%s.tres" % what) as WeaponData)
	for at: Vector2 in [Vector2(26.0, 0.0), Vector2(-22.0, 14.0), Vector2(80.0, -6.0)]:
		var enemy: Enemy = ENEMY_SCENE.instantiate() as Enemy
		enemy.data = SKELETON
		player.get_parent().add_child(enemy)
		enemy.global_position = player.global_position + at
	await _frames(4)
	if what == "shockwave":
		player.skill.press(Vector2.RIGHT)
	else:
		if what == "hammer":
			(player.weapon as MeleeWeapon)._next_step_index = 1
		player.weapon.try_attack(Vector2.RIGHT)
		player.weapon.release_attack(Vector2.RIGHT)
	var passed: int = 0
	for i in MOMENTS[what].size():
		await _frames(MOMENTS[what][i] - passed)
		passed = MOMENTS[what][i]
		await RenderingServer.frame_post_draw
		_save(player, "%s_%d.png" % [what, i])
	ground.queue_free()
	await _frames(3)


## The part of the screen round the hero.
func _save(player: Player, file_name: String) -> void:
	var picture: Image = get_viewport().get_texture().get_image()
	var zoom: float = picture.get_width() / get_viewport().get_visible_rect().size.x
	var middle: Vector2 = player.get_global_transform_with_canvas().origin * zoom
	var cut: Rect2i = Rect2i(Vector2i(middle) - CUT_SIZE / 2, CUT_SIZE)
	picture.get_region(cut).save_png(_out_dir.path_join(file_name))


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame
