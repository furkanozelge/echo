extends SceneTree

## DEV-ONLY: instantiates several small interactables directly (no full
## level, no simulated touch input) side by side in different STATES so
## their geometry can be visually QA'd without scripting a full gameplay
## route per mechanic. Forces state directly via each script's own public
## API/signals — same objects the real game uses, just posed.
##
## Usage: godot --path . --script dev_tools/mechanic_states_capture.gd -- <which> <out.png>
## which: "toggle" | "oneway"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		push_error("Usage: mechanic_states_capture.gd -- <which> <out.png>")
		quit(1)
		return
	var which: String = args[0]
	var out_path: String = args[1]

	await process_frame # let autoload singletons finish registering before anything references them.

	var bg := ColorRect.new()
	bg.color = Palette.BACKGROUND
	bg.size = Vector2(1080, 1920)
	root.add_child(bg)

	match which:
		"toggle":
			await _capture_toggle()
		"oneway":
			await _capture_oneway()

	for i in 3:
		await process_frame
	var image := root.get_texture().get_image()
	var err := image.save_png(out_path)
	if err != OK:
		push_error("save_png failed: %d" % err)
		quit(1)
		return
	print("Saved %s" % out_path)
	quit(0)

func _capture_toggle() -> void:
	var ToggleScene: PackedScene = load("res://interactions/toggle_switch.tscn")

	var off_toggle: Area2D = ToggleScene.instantiate()
	off_toggle.position = Vector2(200, 400)
	root.add_child(off_toggle)

	var on_toggle: Area2D = ToggleScene.instantiate()
	on_toggle.position = Vector2(500, 400)
	root.add_child(on_toggle)
	on_toggle._on_entered(Node2D.new()) # forces is_active=true, same path a real body_entered/area_entered takes.

	var locked_toggle: Area2D = ToggleScene.instantiate()
	locked_toggle.position = Vector2(800, 400)
	root.add_child(locked_toggle)
	locked_toggle.set_locked(true)

	for i in 20:
		await process_frame

func _capture_oneway() -> void:
	var GateScene: PackedScene = load("res://interactions/one_way_gate.tscn")

	var horizontal: StaticBody2D = GateScene.instantiate()
	horizontal.position = Vector2(400, 400)
	horizontal.size = Vector2(200, 28)
	horizontal.passable_direction = Vector2.DOWN
	root.add_child(horizontal)

	var vertical: StaticBody2D = GateScene.instantiate()
	vertical.position = Vector2(700, 400)
	vertical.size = Vector2(28, 200)
	vertical.passable_direction = Vector2.RIGHT
	root.add_child(vertical)

	for i in 5:
		await process_frame
