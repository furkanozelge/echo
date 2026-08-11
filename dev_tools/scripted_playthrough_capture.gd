extends SceneTree

## DEV-ONLY scripted gameplay driver for visual QA — NOT a solver, NOT
## shipped, NOT reusable across arbitrary levels. Drives one specific,
## hand-tuned route through a level using the exact same input path real
## touch input takes (TouchInputSimulator, already used by several test
## files), then captures real rendered frames at named story beats.
##
## This exists because `screenshot_capture.gd` only waits N frames with
## no input — it can capture a level's static initial state but not a
## sequence of "Player commits, Echo appears, cooperates" moments. This
## script is the first thing in the project that can.
##
## Usage (must run WITHOUT --headless — see screenshot_capture.gd's own
## note on why):
##   godot --path . --script dev_tools/scripted_playthrough_capture.gd -- <out_dir>
##
## Hardcoded to res://levels/scenes/l4_first_cooperation.tscn: spawn(300,650),
## Plate(760,700) gates Door0(divider y=1050), Exit(540,1500). Chosen because
## it is the smallest level that exercises the full core loop (Player action
## -> committed Echo -> Echo's frozen action -> live Player uses the
## consequence -> Exit) with nothing else competing for attention.

const TouchInputSimulator = preload("res://tests/touch_input_helper.gd")

var _out_dir: String
var _frame_num: int = 0

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 1:
		push_error("Usage: scripted_playthrough_capture.gd -- <out_dir>")
		quit(1)
		return
	_out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(_out_dir)

	var scene: PackedScene = load("res://levels/scenes/l4_first_cooperation.tscn")
	var level: Node = scene.instantiate()
	root.add_child(level)
	for i in 10:
		await process_frame

	await _capture("01_spawn")

	var player: CharacterBody2D = level.get("_player")
	var input: MovementInput = player.get_node("MovementInput")
	var session: GameSession = level.get("_session")

	# Beat 2: Player moves toward the Plate (spawn 300,650 -> plate 760,700).
	TouchInputSimulator.press_and_hold_drag(input, Vector2(500, 500), Vector2(620, 510))
	for i in 40:
		await physics_frame
	await _capture("02_player_moving")

	# Beat 3: Player reaches and stands on the Plate — Door should be open.
	# Distance ~460px at ~0.84 magnitude * 420px/s =~353px/s => ~1.3s =~78
	# physics frames total; stop the drag there so the Player actually
	# rests on the Plate instead of overshooting it toward the wall.
	for i in 38:
		await physics_frame
	TouchInputSimulator.release(input, Vector2(620, 510))
	for i in 10:
		await physics_frame
	await _capture("03_player_on_plate_door_open")

	# Beat 4: manual loop commit while standing on the Plate — an Echo is
	# born that will replay "walk to the Plate, then hold it" forever.
	session.commit_loop()
	for i in 8:
		await physics_frame
	await _capture("04_loop_committed_echo_appears")

	# Beat 5: new live Player (reset to spawn) takes a DIFFERENT route this
	# time — it doesn't need to touch the Plate, the Echo already holds it.
	TouchInputSimulator.press_and_hold_drag(input, Vector2(500, 500), Vector2(540, 610))
	for i in 60:
		await physics_frame
	TouchInputSimulator.release(input, Vector2(540, 610))
	for i in 5:
		await physics_frame
	await _capture("05_echo_holds_plate_new_route")

	# Beat 6: drive the Player down through the now-open Door toward Exit.
	TouchInputSimulator.press_and_hold_drag(input, Vector2(500, 500), Vector2(500, 640))
	for i in 140:
		await physics_frame
	TouchInputSimulator.release(input, Vector2(500, 640))
	for i in 5:
		await physics_frame
	await _capture("06_crossing_through_door")

	# Beat 7: continue toward the Exit aperture.
	TouchInputSimulator.press_and_hold_drag(input, Vector2(500, 500), Vector2(540, 620))
	for i in 160:
		await physics_frame
	TouchInputSimulator.release(input, Vector2(540, 620))
	for i in 10:
		await physics_frame
	await _capture("07_exit_resolves")

	print("Done. %d frames captured to %s" % [_frame_num, _out_dir])
	quit(0)

func _capture(name: String) -> void:
	for i in 3:
		await process_frame
	var image := root.get_texture().get_image()
	var path := "%s/%s.png" % [_out_dir, name]
	image.save_png(path)
	_frame_num += 1
	print("Saved ", path)
