extends Node
## Manual preview of stage 70: the dragon's flight about the hero in the camp. Saves
## flight_small.png and flight_big.png: the path of ten seconds (first the hero stands,
## then walks right and back) with the hero's path in white, and small_*.png and big_*.png: the
## small and the big dragon on their way (look 4, the beast, walks). Then quits. Not part of the test suite; the save is not touched.
## Usage: godot --path . res://tests/manual/dragon_flight_preview.tscn -- <folder> [look index]

const CAMP_SCENE: PackedScene = preload("res://camp/camp.tscn")
const STAND_FRAMES: int = 300
const WALK_FRAMES: int = 90
const SHOT_EVERY: int = 75

var _out_dir: String = "user://dragon_flight_preview"


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		_out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(_out_dir)
	Telemetry.write_enabled = false
	Progress.persist = false
	Progress.unlock_all = true
	Progress.dragon_look = int(args[1]) if args.size() > 1 else 0
	var camp: Camp = CAMP_SCENE.instantiate() as Camp
	camp.change_scene_on_enter = false
	add_child(camp)
	await _frames(5)
	camp.player.teleport(camp.level.cell_center(camp.marks[Camp.MARK_START]) + Vector2(0.0, -24.0))
	camp.dragon.snap_to_player()
	await _fly(camp, "flight_small.png", "small_%d.png")
	camp.dragon.essence.set_fill(&"fire", 100.0)
	camp.dragon.essence.set_fill(&"earth", 100.0)
	await _frames(60)
	await _fly(camp, "flight_big.png", "big_%d.png")
	get_tree().quit()


func _fly(camp: Camp, path_name: String, shot_name: String) -> void:
	var dragon_path: Line2D = _line(Color.YELLOW)
	var hero_path: Line2D = _line(Color.WHITE)
	for i in STAND_FRAMES + WALK_FRAMES * 2:
		if i == STAND_FRAMES:
			Input.action_press(&"move_right")
		elif i == STAND_FRAMES + WALK_FRAMES:
			Input.action_release(&"move_right")
			Input.action_press(&"move_left")
		await get_tree().physics_frame
		dragon_path.add_point(camp.dragon.global_position)
		hero_path.add_point(camp.player.global_position)
		if shot_name != "" and i % SHOT_EVERY == 0:
			dragon_path.visible = false
			hero_path.visible = false
			await _save(shot_name % (i / SHOT_EVERY))
			dragon_path.visible = true
			hero_path.visible = true
	Input.action_release(&"move_left")
	await _save(path_name)
	dragon_path.queue_free()
	hero_path.queue_free()


func _line(color: Color) -> Line2D:
	var line: Line2D = Line2D.new()
	line.width = 1.0
	line.default_color = color
	line.z_index = 100
	add_child(line)
	return line


func _frames(count: int) -> void:
	for _i in count:
		await get_tree().physics_frame


func _save(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out_dir.path_join(file_name))
