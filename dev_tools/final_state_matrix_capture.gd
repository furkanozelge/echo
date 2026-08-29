extends SceneTree

## Safe Godot-viewport captures completing the dynamic-state matrix:
## Sensor idle/active, Timed Window idle/active, Moving Laser start/mid/
## end, Moving Obstacle start/mid/end, Exit idle/completion. Drives real
## input via TouchInputSimulator (same pattern as production_3d_capture.gd
## /scripted_playthrough_capture.gd) or real tick advancement — never
## fabricates a state.
##
## Usage (must run WITHOUT --headless):
##   godot --path . --script dev_tools/final_state_matrix_capture.gd -- <out_dir>

const TouchInputSimulator = preload("res://tests/touch_input_helper.gd")

var _out_dir: String

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_out_dir = args[0] if args.size() > 0 else "dev_tools/captures/visual_overhaul/states"
	DirAccess.make_dir_recursive_absolute(_out_dir)

	await _sensor_states()
	await _window_states()
	await _moving_laser_states()
	await _moving_obstacle_states()
	await _exit_states()

	print("Done, captured to %s" % _out_dir)
	quit(0)

func _capture(name: String) -> void:
	for i in 5:
		await process_frame
	var image := root.get_texture().get_image()
	var path := "%s/%s.png" % [_out_dir, name]
	image.save_png(path)
	print("Saved ", path)

func _sensor_states() -> void:
	var scene: PackedScene = load("res://levels/scenes_v3/v3_l1_sensor_intro.tscn")
	var level: Node2D = scene.instantiate()
	root.add_child(level)
	for i in 10:
		await process_frame
	await _capture("sensor_idle")

	var player: CharacterBody2D = level.get("_player")
	var input: MovementInput = player.get_node("MovementInput")
	# spawn (540,420) -> sensor at ~(320,900): drag toward it.
	TouchInputSimulator.press_and_hold_drag(input, Vector2(500, 500), Vector2(430, 600))
	for i in 100:
		await physics_frame
	TouchInputSimulator.release(input, Vector2(430, 600))
	for i in 15:
		await physics_frame
	await _capture("sensor_active")
	level.queue_free()
	for i in 3:
		await process_frame

func _window_states() -> void:
	var scene: PackedScene = load("res://levels/scenes_v2/v2_l7_window.tscn")
	var level: Node2D = scene.instantiate()
	root.add_child(level)
	for i in 10:
		await process_frame
	await _capture("timed_window_idle")

	var player: CharacterBody2D = level.get("_player")
	var input: MovementInput = player.get_node("MovementInput")
	# spawn (300,500) -> pad at ~(380,850): drag toward it.
	TouchInputSimulator.press_and_hold_drag(input, Vector2(500, 500), Vector2(540, 700))
	for i in 90:
		await physics_frame
	TouchInputSimulator.release(input, Vector2(540, 700))
	for i in 15:
		await physics_frame
	await _capture("timed_window_active")
	level.queue_free()
	for i in 3:
		await process_frame

func _moving_laser_states() -> void:
	var scene: PackedScene = load("res://levels/scenes_v3/v3_l5_movinglaser_intro.tscn")
	var level: Node2D = scene.instantiate()
	root.add_child(level)
	for i in 10:
		await process_frame
	await _capture("moving_laser_start")
	for i in 60: # ~period_ticks(240)*0.25
		await physics_frame
	await _capture("moving_laser_midtravel")
	for i in 60: # -> ~0.5 period, other extreme.
		await physics_frame
	await _capture("moving_laser_end")
	level.queue_free()
	for i in 3:
		await process_frame

func _moving_obstacle_states() -> void:
	var scene: PackedScene = load("res://levels/scenes_v3/v3_l17_movingobstacle_intro.tscn")
	var level: Node2D = scene.instantiate()
	root.add_child(level)
	for i in 10:
		await process_frame
	await _capture("moving_obstacle_start")
	for i in 75: # ~period_ticks(300)*0.25
		await physics_frame
	await _capture("moving_obstacle_midtravel")
	for i in 75: # -> ~0.5 period.
		await physics_frame
	await _capture("moving_obstacle_end")
	level.queue_free()
	for i in 3:
		await process_frame

func _exit_states() -> void:
	var scene: PackedScene = load("res://levels/scenes/l4_first_cooperation.tscn")
	var level: Node2D = scene.instantiate()
	root.add_child(level)
	for i in 10:
		await process_frame
	await _capture("exit_idle")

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

	# Live Player: straight for the (now-open) Door, then down to the Exit.
	TouchInputSimulator.press_and_hold_drag(input, Vector2(500, 500), Vector2(500, 610))
	for i in 260:
		await physics_frame
	TouchInputSimulator.release(input, Vector2(500, 610))
	for i in 20:
		await physics_frame
	await _capture("exit_completion")
	level.queue_free()
	for i in 3:
		await process_frame
