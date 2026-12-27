extends Node
## Manual preview of the proving ground (stage 59): saves the setup screen
## (sandbox_setup.png), the first room with a wave (sandbox_wave.png) and the sealed
## arena with the boss awake (sandbox_arena.png), then quits. Not part of the test suite.
## Usage: godot --path . res://tests/manual/sandbox_preview.tscn -- <folder> [dragon] [teal]
## With "dragon" the setup has the dragon companion (stage 60), its bars set by hand;
## "teal" picks the second dragon look, "beast" the one that walks (stage 72); "chain" runs one fusion first (fire + earth), so
## the panel shows the remembered spell (stage 61); "fuse" starts a fusion, so the grown
## dragon shows (stage 63).

const SANDBOX_SCENE: PackedScene = preload("res://tools/sandbox/sandbox.tscn")

var _out_dir: String = "user://sandbox_preview"


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		_out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(_out_dir)
	var ground: Sandbox = SANDBOX_SCENE.instantiate() as Sandbox
	add_child(ground)
	await _frames(3)
	await _save("sandbox_setup.png")
	var setup: SandboxSetup = SandboxSetup.new()
	var spells: Array[SpellData] = SandboxSetup.spell_choices()
	setup.spells = [spells[0], spells[4], spells[spells.size() - 1]]
	setup.wave_size = 8
	setup.dragon = args.has("dragon")
	setup.dragon_look = 4 if args.has("beast") else (1 if args.has("teal") else 0)
	ground.start(setup)
	if ground.dragon_panel != null and args.has("chain"):
		ground.dragon_panel.set_bar(&"fire", 100.0)
		ground.dragon_panel.set_bar(&"earth", 100.0)
		ground.dragon.essence.update(ground.dragon.config.fusion_duration + 0.1)
	if ground.dragon_panel != null and args.has("fuse"):
		ground.dragon_panel.set_bar(&"fire", 100.0)
		ground.dragon_panel.set_bar(&"water", 100.0)
	elif ground.dragon_panel != null:
		ground.dragon_panel.set_bar(&"fire", 80.0)
		ground.dragon_panel.set_bar(&"air", 50.0)
	await _frames(roundi(2.0 * 60))
	await _save("sandbox_wave.png")
	ground.player.teleport(ground.level.cell_center(Sandbox.ARENA.position + Vector2i(5, 9)))
	await _frames(roundi(1.0 * 60))
	await _save("sandbox_arena.png")
	get_tree().quit()


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _save(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var path: String = _out_dir.path_join(file_name)
	get_viewport().get_texture().get_image().save_png(path)
	print("Saved ", ProjectSettings.globalize_path(path))
