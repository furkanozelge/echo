extends SceneTree

## DEV-ONLY internal viewport capture for controller-driven UI screens that
## do nothing when bare-instantiated (they wait for an external
## show_progress()/populate() call from their real controller — see
## ui/level_select.gd, ui/campaign_complete.gd). screenshot_capture.gd
## alone is enough for self-contained scenes (Home, Settings, Pause); this
## variant exists for the ones that need seeded data first.
##
## Usage:
##   godot --path . --script dev_tools/screenshot_ui_capture.gd -- level_select <out.png> [wait_frames]
##
## Screen names supported: level_select

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		push_error("Usage: screenshot_ui_capture.gd -- <screen> <out.png> [wait_frames]")
		quit(1)
		return

	var screen: String = args[0]
	var out_path: String = args[1]
	var wait_frames: int = int(args[2]) if args.size() > 2 else 12

	var instance: Node = null
	match screen:
		"level_select":
			var scene: PackedScene = load("res://ui/level_select.tscn")
			instance = scene.instantiate()
			root.add_child(instance)
			await process_frame
			var progress := CampaignProgress._default()
			progress.completed = [&"l1", &"l2", &"l3"]
			progress.current = &"l4"
			instance.show_progress(progress)
		_:
			push_error("Unknown screen: %s" % screen)
			quit(1)
			return

	for i in wait_frames:
		await process_frame

	var image := root.get_texture().get_image()
	var err := image.save_png(out_path)
	if err != OK:
		push_error("save_png failed: %d" % err)
		quit(1)
		return

	print("Saved %s" % out_path)
	quit(0)
