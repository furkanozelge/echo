extends SceneTree

## DEV-ONLY: drives each level to a real authoritative active gameplay
## state (Echo hold, Sensor open, hazard mid-cycle, etc.) via the same
## direct-velocity drive pattern already proven in verify_all_26.gd, then
## captures the live viewport. No fabricated posing -- every state is
## reached by actually playing to it.

var _level: Node2D
var _player: CharacterBody2D
var _session: GameSession
const OUT := "dev_tools/captures/campaign_final_convergence"

func _seek(target: Vector2, speed: float = 420.0) -> void:
	var d: Vector2 = target - _player.global_position
	var dir: Vector2 = d.normalized() if d.length() > 4.0 else Vector2.ZERO
	_player.velocity = dir * speed
	_player.move_and_slide()

func _hold() -> void:
	_player.velocity = Vector2.ZERO
	_player.move_and_slide()

func _go(target: Vector2, max_ticks: int, danger: Callable = Callable()) -> void:
	var t := 0
	while t < max_ticks:
		if danger.is_valid() and danger.call():
			_hold()
		else:
			_seek(target)
		await physics_frame
		t += 1
		if _player.global_position.distance_to(target) < 16.0:
			break

func _wait(cond: Callable, max_ticks: int) -> void:
	var t := 0
	while t < max_ticks:
		if cond.call():
			break
		_hold()
		await physics_frame
		t += 1

func _end_loop(max_ticks: int) -> void:
	var start: int = _session.loop_index
	var t := 0
	while t < max_ticks:
		_hold()
		await physics_frame
		t += 1
		if _session.loop_index > start:
			break

func _find(key: String) -> Node:
	for h in _level.get_hazards():
		if key in h:
			return h
	return null

func _start(scene_path: String) -> void:
	var scene: PackedScene = load(scene_path)
	_level = scene.instantiate()
	root.add_child(_level)
	for i in 8:
		await physics_frame
	_player = _level.get("_player")
	_player.set("_input_enabled", false)
	_session = _level.get("_session")

func _shot(name: String) -> void:
	for i in 4:
		await process_frame
	var img := root.get_texture().get_image()
	img.save_png("%s/%s.png" % [OUT, name])
	print("captured ", name)

func _finish() -> void:
	_level.queue_free()
	await physics_frame
	await physics_frame

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)

	# 1. Plate/Door + Echo hold (v2_l4).
	await _start("res://levels/scenes_v2/v2_l4_cooperation.tscn")
	await _go(Vector2(880, 560), 200)
	await _end_loop(600)
	await _go(Vector2(540, 900), 150)
	await _shot("01_plate_door_echo_hold")
	await _finish()

	# 2. Sensor active/open (v3_l1).
	await _start("res://levels/scenes_v3/v3_l1_sensor_intro.tscn")
	await _go(Vector2(320, 900), 200)
	var sens1: Node = _find("open_ticks")
	await _wait(func() -> bool: return sens1 != null and sens1.is_open, 300)
	await _shot("02_sensor_active_open")
	await _finish()

	# 3. Timed Window active (v2_l7).
	await _start("res://levels/scenes_v2/v2_l7_window.tscn")
	await _go(Vector2(380, 850), 200)
	var win: Node = _find("window_ticks")
	await _wait(func() -> bool: return win != null and win.is_open, 120)
	await _shot("03_timed_window_active")
	await _finish()

	# 4/5. One-Way allowed (moving with the permitted direction) and blocked
	# (approaching against it) -- v3_l4.
	await _start("res://levels/scenes_v3/v3_l4_oneway_echo.tscn")
	await _go(Vector2(210, 600), 200)
	await _go(Vector2(330, 500), 150)
	await _shot("04_oneway_allowed_approach")
	await _go(Vector2(330, 700), 150)
	await _shot("04b_oneway_allowed_crossed")
	await _finish()

	await _start("res://levels/scenes_v3/v3_l4_oneway_echo.tscn")
	await _go(Vector2(210, 600), 200)
	await _go(Vector2(330, 700), 200) # approach from the blocked side and push against it.
	var t := 0
	while t < 60:
		_player.velocity = Vector2(1, 0) * 420.0
		_player.move_and_slide()
		await physics_frame
		t += 1
	await _shot("05_oneway_blocked")
	await _finish()

	# 6/7. Timed Laser WARNING then ACTIVE (v2_l9).
	await _start("res://levels/scenes_v2/v2_l9_hazard.tscn")
	await _go(Vector2(540, 800), 200)
	var laser9: Node = _find("warning_ticks")
	await _wait(func() -> bool: return laser9 != null and int(laser9.phase) == 1, 400) # WARNING phase.
	await _shot("06_timed_laser_warning")
	await _wait(func() -> bool: return laser9 != null and int(laser9.phase) == 2, 60) # ACTIVE phase.
	await _shot("07_timed_laser_active")
	await _finish()

	# 8. Moving Laser mid-travel (v3_l5).
	await _start("res://levels/scenes_v3/v3_l5_movinglaser_intro.tscn")
	for i in 30:
		await physics_frame
	await _shot("08_moving_laser_midtravel")
	await _finish()

	# 9. Rotating Hazard active (v3_l14).
	await _start("res://levels/scenes_v3/v3_l14_rotating_job.tscn")
	for i in 20:
		await physics_frame
	await _shot("09_rotating_hazard_active")
	await _finish()

	# 10. Cycling Wall opening/closing (v3_l15).
	await _start("res://levels/scenes_v3/v3_l15_closingwall_intro.tscn")
	await _go(Vector2(540, 700), 200)
	var wall15: Node = _find("open_ticks")
	await _wait(func() -> bool: return wall15 != null and wall15.is_open, 300)
	await _shot("10_cycling_wall_open")
	await _finish()

	# 11. Moving Obstacle mid-travel (v3_l17).
	await _start("res://levels/scenes_v3/v3_l17_movingobstacle_intro.tscn")
	for i in 30:
		await physics_frame
	await _shot("11_moving_obstacle_midtravel")
	await _finish()

	# 12. Timed Laser COMBINE (v3_l11): both toggle door open AND laser active.
	await _start("res://levels/scenes_v3/v3_l11_or_gate.tscn")
	await _go(Vector2(350, 700), 200)
	await _go(Vector2(540, 1000), 150)
	await _go(Vector2(540, 1180), 150)
	var laser11: Node = _find("warning_ticks")
	await _wait(func() -> bool: return laser11 != null and int(laser11.phase) == 2, 400)
	await _shot("12_timed_laser_combine")
	await _finish()

	# 13. Moving Laser COMBINE (v3_l9): toggle door open, echo/player near laser.
	await _start("res://levels/scenes_v3/v3_l9_manual_commit.tscn")
	await _go(Vector2(540, 600), 200)
	await _go(Vector2(360, 900), 150)
	await _go(Vector2(360, 1050), 150)
	for i in 20:
		await physics_frame
	await _shot("13_moving_laser_combine")
	await _finish()

	# 14. Cycling Wall + Echo COMBINE (v3_l10): echo holding plate visible,
	# wall mid-cycle, both gates open at once.
	await _start("res://levels/scenes_v3/v3_l10_undo_echo.tscn")
	await _go(Vector2(760, 600), 200)
	await _end_loop(600)
	await _go(Vector2(540, 1000), 150)
	var wall10: Node = _find("open_ticks")
	await _wait(func() -> bool: return wall10 != null and wall10.is_open, 400)
	await _shot("14_cyclingwall_echo_combine")
	await _finish()

	# 15. Moving Obstacle + toggle COMBINE (v3_l23): toggles done, obstacle
	# mid-sweep in the now-forced corridor.
	await _start("res://levels/scenes_v3/v3_l23_order_three_step.tscn")
	await _go(Vector2(230, 700), 150)
	await _go(Vector2(540, 700), 100)
	await _go(Vector2(850, 700), 100)
	await _go(Vector2(540, 1000), 150)
	for i in 20:
		await physics_frame
	await _shot("15_movingobstacle_toggle_combine")
	await _finish()

	# 16. Capstone mid-solution (v3_l24): echo holding plate, mid toggle chain.
	await _start("res://levels/scenes_v3/v3_l24_order_echo_split.tscn")
	await _go(Vector2(300, 650), 150)
	await _end_loop(900)
	await _go(Vector2(850, 500), 150)
	await _go(Vector2(540, 900), 150)
	await _go(Vector2(540, 1000), 100)
	await _go(Vector2(230, 1150), 150)
	await _shot("16_capstone_midsolution")
	await _finish()

	print("Done. All active-state captures written to ", OUT)
	quit(0)
