extends SceneTree

## DEV-ONLY calibration loop: re-renders the SAME real production level
## (l4_first_cooperation, mid-playthrough — Echo holding the Plate, Door
## open) under different camera-tilt/depth-scale/light settings, so the
## right values can be picked from actual rendered evidence instead of
## guessed. Each variant gets its own PNG; inspect them side by side.
##
## Usage: godot --path . --script dev_tools/depth_calibration_capture.gd -- <out_dir>

const TouchInputSimulator = preload("res://tests/touch_input_helper.gd")

var _out_dir: String
var _level: Node2D

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_out_dir = args[0] if args.size() > 0 else "dev_tools/screenshots/calib"
	DirAccess.make_dir_recursive_absolute(_out_dir)
	await _setup_level()

	# Round 1 (already inspected): tilt alone (5-20deg) and 2x depth alone
	# did almost nothing — orthographic parallax on a 28px-collision-thick
	# interior wall is a sliver regardless of angle, and 2x wall height
	# with unchanged light contrast didn't create a visible top/side value
	# split. Round 2: attack the actual levers together — fatten walls
	# VISUALLY (not collision), push light contrast harder (bright top
	# face / dark side face), and go much steeper on tilt since even 20deg
	# read as flat once the wall was still razor-thin.
	# Round 3: 40deg visibly distorted circles (Plate/Exit read as ellipses,
	# corners skewed) — too close to isometric, exactly what the brief said
	# to avoid. 30deg + thickness*2.4 + light contrast was the best of
	# round 2; refine around it with slightly less depth exaggeration
	# (thickness+light did most of the work, not raw wall-height) and a
	# gentler tilt to keep circles reading as circles.
	await _render("r3_refined", 24.0, 1.3, 1.3, 1.7, 2.2, 1.6, 1.3, 0.045)

	print("Done, captured to %s" % _out_dir)
	quit(0)

func _setup_level() -> void:
	var scene: PackedScene = load("res://levels/scenes/l4_first_cooperation.tscn")
	_level = scene.instantiate()
	root.add_child(_level)
	for i in 10:
		await process_frame

	var player: CharacterBody2D = _level.get("_player")
	var input: MovementInput = player.get_node("MovementInput")
	var session: GameSession = _level.get("_session")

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

func _render(name: String, tilt_deg: float, wall_height_mult: float, floor_recess_mult: float, player_scale: float, wall_thickness_mult: float = 1.0, exit_scale: float = 1.0, key_energy: float = 1.05, ambient_energy: float = 0.08) -> void:
	Board3D.WALL_HEIGHT = 0.62 * wall_height_mult
	Board3D.FLOOR_RECESS = 0.30 * floor_recess_mult
	Board3D.recompute()
	CameraRig3D.TILT_DEGREES = tilt_deg
	Player3D.VISUAL_SCALE = player_scale
	Wall3D.VISUAL_THICKNESS_MULT = wall_thickness_mult
	Exit3D.VISUAL_SCALE = exit_scale
	StudioLighting3D.KEY_ENERGY = key_energy
	StudioLighting3D.AMBIENT_ENERGY = ambient_energy

	var bridge := LevelBridge3D.new()
	root.add_child(bridge)
	bridge.bind(_level)
	StudioLighting3D.build(bridge)
	var cam := CameraRig3D.build(root.get_visible_rect().size, bridge.get_arena_rect().size)
	bridge.add_child(cam)
	CameraRig3D.place(cam)

	for i in 5:
		await process_frame
	var image := root.get_texture().get_image()
	var path := "%s/%s.png" % [_out_dir, name]
	image.save_png(path)
	print("Saved ", path)

	bridge.queue_free()
	_level.visible = true # undo the hide so the next variant starts clean.
	for i in 3:
		await process_frame
