extends SceneTree

## DEV-ONLY: level_select.tscn renders nothing until show_progress() is
## called with a CampaignProgress — a plain screenshot_capture.gd run
## against the bare scene is an empty page. This builds an in-memory
## fixture (several completed/available/locked levels for realistic
## variety) WITHOUT touching the real save file, so the real populated
## screen can be captured and inspected like any other real screenshot.
##
## Usage: godot --path . --script dev_tools/level_select_capture.gd -- <out.png>

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 1:
		push_error("Usage: level_select_capture.gd -- <out.png>")
		quit(1)
		return
	var out_path: String = args[0]

	var scene: PackedScene = load("res://ui/level_select.tscn")
	var instance: Node = scene.instantiate()
	root.add_child(instance)
	await process_frame # let _ready() run so @onready vars resolve before show_progress().

	var progress := CampaignProgress.new()
	var order := CampaignRegistryFinal.ORDER
	for i in mini(6, order.size()):
		progress.completed.append(order[i])
		progress.unlocked.append(order[i])
	if order.size() > 6:
		progress.unlocked.append(order[6]) # current, available, not completed.
	progress.current = order[mini(6, order.size() - 1)]

	instance.show_progress(progress)

	for i in 12:
		await process_frame

	var image := root.get_texture().get_image()
	var err := image.save_png(out_path)
	if err != OK:
		push_error("save_png failed: %d" % err)
		quit(1)
		return
	print("Saved %s" % out_path)
	quit(0)
