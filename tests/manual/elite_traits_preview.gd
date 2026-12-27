extends Node
## Manual preview of the elites' traits (stage 66): the four traits side by side
## (elite_traits.png), then an explosive one's warning and blast (elite_blast_0.png, _1) and
## what is left of them (elite_corpses.png),
## then quits. Not part of the test suite.
## Usage: godot --path . res://tests/manual/elite_traits_preview.tscn -- <folder>

const SANDBOX_SCENE: PackedScene = preload("res://tools/sandbox/sandbox.tscn")
const POOL: EliteTraitPool = preload("res://actors/enemies/elite_traits/elite_traits.tres")
const KINDS: Array[EnemyData] = [preload("res://actors/enemies/skeleton_shield.tres"), preload("res://actors/enemies/archer_triple.tres")]
const CUT_SIZE: Vector2i = Vector2i(480, 260)

var _out_dir: String = "user://elite_traits_preview"
var _player: Player = null


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		_out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(_out_dir)
	var ground: Sandbox = SANDBOX_SCENE.instantiate() as Sandbox
	add_child(ground)
	await _frames(3)
	var setup: SandboxSetup = SandboxSetup.new()
	setup.wave_size = 0
	ground.start(setup)
	await _frames(5)
	_player = ground.player
	var elites: Array[Enemy] = []
	for i in POOL.traits.size():
		var kind: EnemyData = KINDS[i % KINDS.size()]
		var enemy: Enemy = kind.scene.instantiate() as Enemy if kind.scene != null \
				else (load("res://actors/enemies/enemy.tscn") as PackedScene).instantiate() as Enemy
		enemy.data = kind
		EliteTrait.give(enemy, POOL.traits[i])
		enemy.make_dormant()
		ground._contents.add_child(enemy)
		enemy.global_position = _player.global_position + Vector2(36.0 + 26.0 * i, -14.0)
		elites.append(enemy)
	await _frames(10)
	for enemy: Enemy in elites:
		enemy.visual.modulate = Color.WHITE
	await _save("elite_traits.png")
	EliteBlast.leave(_player.get_parent(), _player.global_position + Vector2(30.0, 20.0), POOL.traits[3], 1.0)
	await _frames(35)
	await _save("elite_blast_0.png")
	await _frames(28)
	await _save("elite_blast_1.png")
	for enemy: Enemy in elites:
		enemy.awaken()
		enemy.health.take_damage(DamageInfo.new(9999, _player, &"sword"))
	await _frames(100)
	await _save("elite_corpses.png")
	get_tree().quit()


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _save(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var picture: Image = get_viewport().get_texture().get_image()
	var zoom: float = picture.get_width() / get_viewport().get_visible_rect().size.x
	var middle: Vector2 = _player.get_global_transform_with_canvas().origin * zoom + Vector2(100.0, 0.0)
	picture.get_region(Rect2i(Vector2i(middle) - CUT_SIZE / 2, CUT_SIZE)).save_png(_out_dir.path_join(file_name))
