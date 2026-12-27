extends Node
## Manual preview of the boss's rewards (stage 65): saves the screen with three boons and
## with the longest titles (boon_choice_0.png, boon_choice_1.png), then quits. Not part of
## the test suite.
## Usage: godot --path . res://tests/manual/boon_choice_preview.tscn -- <folder>

const POOL: BossRewardPool = preload("res://progression/boss_rewards_boons.tres")


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out_dir: String = args[0] if args.size() > 0 else "user://boon_choice_preview"
	DirAccess.make_dir_recursive_absolute(out_dir)
	var screen: BossRewardChoice = BossRewardChoice.new()
	add_child(screen)
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 2:
		screen.open(POOL.rewards.slice(2 + 3 * i, 5 + 3 * i))
		for frame in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out_dir.path_join("boon_choice_%d.png" % i))
	get_tree().paused = false
	get_tree().quit()
