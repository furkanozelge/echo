extends SceneTree

## Safe Godot-viewport frame-SEQUENCE captures (In-Motion Game Feel pass):
## drives real gameplay/tick state and saves multiple consecutive frames
## per interaction into dev_tools/captures/in_motion/<name>/, so timing
## and state readability can be inspected as a sequence, not one frame.
## Also finally captures the isolated Plate states the last two passes
## deferred (plate_released, plate_pressed_player) and a real
## door_closed/open pair from the same run.
##
## Usage (must run WITHOUT --headless):
##   godot --path . --script dev_tools/in_motion_capture.gd -- <out_root>

const TouchInputSimulator = preload("res://tests/touch_input_helper.gd")

var _out_root: String

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_out_root = args[0] if args.size() > 0 else "dev_tools/captures/in_motion"

	await _plate_door_echo_sequence()
	await _timed_laser_sequence()
	await _rotating_hazard_sequence()
	await _exit_completion_sequence()
	await _death_retry_sequence()

	print("Done, captured to %s" % _out_root)
	quit(0)

func _mkdir(sub: String) -> String:
	var d := "%s/%s" % [_out_root, sub]
	DirAccess.make_dir_recursive_absolute(d)
	return d

func _shot(dir: String, name: String) -> void:
	for i in 3:
		await process_frame
	var image := root.get_texture().get_image()
	image.save_png("%s/%s.png" % [dir, name])
	print("Saved %s/%s.png" % [dir, name])

## Plate released -> Player approaches/presses -> loop commits (Echo now
## holds it, Door opens) -> live Player crosses. One continuous run,
## covering every state the last two passes left isolated/missing.
func _plate_door_echo_sequence() -> void:
	var dir := _mkdir("plate_door")
	var scene: PackedScene = load("res://levels/scenes/l4_first_cooperation.tscn")
	var level: Node2D = scene.instantiate()
	root.add_child(level)
	for i in 10:
		await process_frame

	await _shot(dir, "01_plate_released_door_closed")

	var player: CharacterBody2D = level.get("_player")
	var input: MovementInput = player.get_node("MovementInput")
	var session: GameSession = level.get("_session")

	TouchInputSimulator.press_and_hold_drag(input, Vector2(500, 500), Vector2(620, 510))
	for i in 78:
		await physics_frame
	await _shot(dir, "02_plate_pressed_by_player_door_opening")

	TouchInputSimulator.release(input, Vector2(620, 510))
	for i in 10:
		await physics_frame
	await _shot(dir, "03_player_still_on_plate_before_commit")

	# Echo commit transition — a short sequence around the actual moment.
	session.commit_loop()
	await _shot(dir, "04_commit_frame_echo_born")
	for i in 6:
		await physics_frame
	await _shot(dir, "05_just_after_commit_echo_settles")
	for i in 10:
		await physics_frame
	await _shot(dir, "06_echo_holds_plate_door_open")

	TouchInputSimulator.press_and_hold_drag(input, Vector2(500, 500), Vector2(540, 610))
	for i in 60:
		await physics_frame
	TouchInputSimulator.release(input, Vector2(540, 610))
	for i in 10:
		await physics_frame
	await _shot(dir, "07_live_player_crossing_open_door")

	level.queue_free()
	for i in 3:
		await process_frame

func _timed_laser_sequence() -> void:
	var dir := _mkdir("timed_laser")
	var scene: PackedScene = load("res://levels/scenes_v2/v2_l9_hazard.tscn")
	var level: Node2D = scene.instantiate()
	root.add_child(level)
	for i in 10:
		await process_frame

	await _shot(dir, "01_safe_tick000")
	for i in 170: # -> tick ~170, still SAFE (safe_ticks=180) but close to warning.
		await physics_frame
	await _shot(dir, "02_safe_near_warning_tick170")
	for i in 25: # -> tick ~195, inside warning_ticks window (180-210).
		await physics_frame
	await _shot(dir, "03_warning_tick195")
	for i in 30: # -> tick ~225, ACTIVE (past 210).
		await physics_frame
	await _shot(dir, "04_active_tick225")
	for i in 90: # -> tick ~315 -> wraps past cycle_ticks(300) back to SAFE.
		await physics_frame
	await _shot(dir, "05_back_to_safe_next_cycle")

	level.queue_free()
	for i in 3:
		await process_frame

func _rotating_hazard_sequence() -> void:
	var dir := _mkdir("rotating_hazard")
	var scene: PackedScene = load("res://levels/scenes_v3/v3_l14_rotating_job.tscn")
	var level: Node2D = scene.instantiate()
	root.add_child(level)
	for i in 10:
		await process_frame

	await _shot(dir, "01_rotation_0deg")
	for i in 90: # period_ticks=360 -> quarter turn.
		await physics_frame
	await _shot(dir, "02_rotation_90deg")
	for i in 90:
		await physics_frame
	await _shot(dir, "03_rotation_180deg")
	for i in 90:
		await physics_frame
	await _shot(dir, "04_rotation_270deg")

	level.queue_free()
	for i in 3:
		await process_frame

func _exit_completion_sequence() -> void:
	var dir := _mkdir("exit_completion")
	var scene: PackedScene = load("res://levels/scenes_v2/v2_l1_move.tscn")
	var level: Node2D = scene.instantiate()
	root.add_child(level)
	for i in 10:
		await process_frame
	await _shot(dir, "01_approach_start")

	var player: CharacterBody2D = level.get("_player")
	var input: MovementInput = player.get_node("MovementInput")
	TouchInputSimulator.press_and_hold_drag(input, Vector2(500, 500), Vector2(500, 620))
	for i in 70:
		await physics_frame
	await _shot(dir, "02_approach_midway")
	for i in 55:
		await physics_frame
	await _shot(dir, "03_entering_exit")
	TouchInputSimulator.release(input, Vector2(500, 620))
	for i in 20:
		await physics_frame
	await _shot(dir, "04_completion_response")

	level.queue_free()
	for i in 3:
		await process_frame

## One real hazard death via Timed Laser's ACTIVE beam, then retry.
func _death_retry_sequence() -> void:
	var dir := _mkdir("death_retry")
	var scene: PackedScene = load("res://levels/scenes_v2/v2_l9_hazard.tscn")
	var level: Node2D = scene.instantiate()
	root.add_child(level)
	for i in 10:
		await process_frame

	var player: CharacterBody2D = level.get("_player")
	var input: MovementInput = player.get_node("MovementInput")
	var session: GameSession = level.get("_session")
	var died := false
	session.player_died.connect(func() -> void: died = true)

	# Wait until ACTIVE (past safe+warning), then walk straight into the beam.
	for i in 215:
		await physics_frame
	await _shot(dir, "01_pre_death_beam_active")

	TouchInputSimulator.press_and_hold_drag(input, Vector2(500, 500), Vector2(540, 620))
	var waited := 0
	while not died and waited < 120:
		await physics_frame
		waited += 1
	await _shot(dir, "02_death_moment")
	for i in 4:
		await physics_frame
	await _shot(dir, "03_death_burst_feedback")
	TouchInputSimulator.release(input, Vector2(540, 620))
	for i in 10:
		await physics_frame
	await _shot(dir, "04_control_restored_after_retry")

	level.queue_free()
	for i in 3:
		await process_frame
