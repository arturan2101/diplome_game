extends Node
## Manual preview of stage 63: the camp with the egg in the nest (nest_egg.png), the
## nest's choice without and with the shards (nest_poor.png, nest_choice.png), the bought dragon beside the hero (nest_dragon.png),
## and the glade's spring with its choice (spring.png, spring_choice.png), then quits.
## Not part of the test suite; the save is not touched.
## Usage: godot --path . res://tests/manual/dragon_nest_preview.tscn -- <folder>

const CAMP_SCENE: PackedScene = preload("res://camp/camp.tscn")
const GAME_SCENE: PackedScene = preload("res://main/main.tscn")
const RUN_SEED: int = 25

var _out_dir: String = "user://dragon_nest_preview"


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		_out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(_out_dir)
	Telemetry.write_enabled = false
	Progress.persist = false
	Progress.unlock_all = false
	Progress.reset()
	var camp: Camp = await _camp()
	await _save("nest_egg.png")
	camp.nest.interact(camp.player)
	await _save("nest_poor.png")
	camp.choice_screen.close()
	Progress.add_shards(45)
	camp.nest.interact(camp.player)
	await _save("nest_choice.png")
	camp.choice_screen.get_buttons()[2].pressed.emit()
	await _frames(20)
	await _save("nest_dragon.png")
	camp.queue_free()
	GameManager.set_dragon_companion(true)
	GameManager.start_run(RUN_SEED)
	var game: Game = GAME_SCENE.instantiate() as Game
	game.death_screen_enabled = false
	add_child(game)
	await _frames(2)
	game._start_glade()
	game.player.teleport(game.essence_spring.global_position + Vector2(-20.0, 0.0))
	await _frames(150)
	await _save("spring.png")
	game.essence_spring.interact(game.player)
	await _save("spring_choice.png")
	get_tree().quit()


func _camp() -> Camp:
	var camp: Camp = CAMP_SCENE.instantiate() as Camp
	camp.change_scene_on_enter = false
	add_child(camp)
	await _frames(2)
	camp.player.teleport(camp.level.cell_center(camp.marks[Camp.MARK_NEST] + Vector2i(-1, 1)))
	await _frames(150)
	return camp


func _frames(count: int) -> void:
	for _i in count:
		await get_tree().physics_frame


func _save(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out_dir.path_join(file_name))
