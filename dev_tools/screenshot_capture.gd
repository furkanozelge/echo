extends SceneTree

## DEV-ONLY internal viewport capture — never referenced by any
## player-facing scene or shipped in a build. Exists because this sandbox
## cannot grant macOS Accessibility/Screen Recording permission, so OS-level
## `screencapture` cannot see the Godot window at all (confirmed in an
## earlier V4 session: it captured the desktop wallpaper, not the app).
## get_viewport().get_texture().get_image() reads the actual rendered
## framebuffer from INSIDE the engine — no OS permission involved — so it
## works as long as the process actually renders (i.e. NOT run with
## --headless, which uses a dummy rendering driver and produces blank
## frames).
##
## Usage:
##   godot --path . --script dev_tools/screenshot_capture.gd -- <scene.tscn> <out.png> [wait_frames]
##
## wait_frames (default 12) lets one physics/render cycle settle layout
## (SafeAreaRoot, ScrollContainer sizing, etc.) before capture.

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		push_error("Usage: screenshot_capture.gd -- <scene.tscn> <out.png> [wait_frames]")
		quit(1)
		return

	var scene_path: String = args[0]
	var out_path: String = args[1]
	var wait_frames: int = int(args[2]) if args.size() > 2 else 12

	var scene: PackedScene = load(scene_path)
	if scene == null:
		push_error("Failed to load scene: %s" % scene_path)
		quit(1)
		return

	var instance: Node = scene.instantiate()
	root.add_child(instance)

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
