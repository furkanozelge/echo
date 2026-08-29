extends SceneTree

## Captures the SAME real level/beat (l4_first_cooperation, Echo holding
## the Plate, Door open) twice from the SAME running instance: once with
## the OLD 2D presentation still visible (A), once with LevelBridge3D
## bound and the old layer hidden (B) — a true apples-to-apples pair,
## not two different moments.
##
## Usage: godot --path . --script dev_tools/ab_comparison_capture.gd -- <out_dir>

const TouchInputSimulator = preload("res://tests/touch_input_helper.gd")

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir: String = args[0] if args.size() > 0 else "dev_tools/screenshots/ab"
	DirAccess.make_dir_recursive_absolute(out_dir)

	var scene: PackedScene = load("res://levels/scenes/l4_first_cooperation.tscn")
	var level: Node2D = scene.instantiate()
	root.add_child(level)
	for i in 10:
		await process_frame

	var player: CharacterBody2D = level.get("_player")
	var input: MovementInput = player.get_node("MovementInput")
	var session: GameSession = level.get("_session")
	TouchInputSimulator.press_and_hold_drag(input, Vector2(500, 500), Vector2(620, 510))
	for i in 78:
		await physics_frame
	TouchInputSimulator.release(input, Vector2(620, 510))
	for i in 10:
		await physics_frame
	session.commit_loop()
	for i in 8:
		await physics_frame
	TouchInputSimulator.press_and_hold_drag(input, Vector2(500, 500), Vector2(540, 610))
	for i in 60:
		await physics_frame
	TouchInputSimulator.release(input, Vector2(540, 610))
	for i in 10:
		await physics_frame

	# A: OLD 2D, unmodified.
	for i in 3:
		await process_frame
	root.get_texture().get_image().save_png("%s/A_old_2d.png" % out_dir)
	print("Saved A")

	# B: NEW 3D bridge, old layer hidden.
	var bridge := LevelBridge3D.new()
	root.add_child(bridge)
	bridge.bind(level)
	StudioLighting3D.build(bridge)
	var cam := CameraRig3D.build(root.get_visible_rect().size, bridge.get_arena_rect().size)
	bridge.add_child(cam)
	CameraRig3D.place(cam)
	for i in 5:
		await process_frame
	root.get_texture().get_image().save_png("%s/B_new_3d.png" % out_dir)
	print("Saved B")

	quit(0)
