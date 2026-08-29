extends SceneTree

## DEV-ONLY: captures dynamic game-feel sequences (movement, loop/echo,
## hazard, death/retry, completion) plus a first-session strip, from real
## authoritative gameplay states. Same direct-velocity drive pattern used
## throughout this session's verification tooling -- reused, not rebuilt.

var _level: Node2D
var _player: CharacterBody2D
var _session: GameSession
const OUT := "dev_tools/captures/player_experience"

func _seek(target: Vector2, speed: float = 420.0) -> void:
	var d: Vector2 = target - _player.global_position
	var dir: Vector2 = d.normalized() if d.length() > 4.0 else Vector2.ZERO
	_player.velocity = dir * speed
	_player.move_and_slide()

func _hold() -> void:
	_player.velocity = Vector2.ZERO
	_player.move_and_slide()

func _go(target: Vector2, max_ticks: int) -> void:
	var t := 0
	while t < max_ticks:
		_seek(target)
		await physics_frame
		t += 1
		if _player.global_position.distance_to(target) < 16.0:
			break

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
	for i in 3:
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

	# --- Movement strip: move -> turn -> stop (v2_l1). ---
	await _start("res://levels/scenes_v2/v2_l1_move.tscn")
	await _shot("movement_01_start")
	var t := 0
	while t < 40:
		_seek(Vector2(300, 900))
		await physics_frame
		t += 1
	await _shot("movement_02_moving")
	t = 0
	while t < 40:
		_seek(Vector2(780, 900)) # sharp direction change -> turn.
		await physics_frame
		t += 1
	await _shot("movement_03_turning")
	_hold()
	for i in 15:
		await physics_frame
	await _shot("movement_04_stopped")
	await _finish()

	# --- Loop strip: pre-commit -> commit -> Echo born -> replay/hold (v2_l4). ---
	await _start("res://levels/scenes_v2/v2_l4_cooperation.tscn")
	await _go(Vector2(880, 560), 200)
	await _shot("loop_01_precommit_at_plate")
	var start_loop: int = _session.loop_index
	t = 0
	while t < 700:
		_hold()
		await physics_frame
		t += 1
		if t == 3:
			await _shot("loop_02_commit_moment")
		if _session.loop_index > start_loop:
			break
	await _shot("loop_03_echo_born")
	await _go(Vector2(540, 900), 150)
	await _shot("loop_04_echo_holding_player_moving")
	await _finish()

	# --- Hazard strip: safe -> warning -> active -> safe (v2_l9, Timed Laser). ---
	await _start("res://levels/scenes_v2/v2_l9_hazard.tscn")
	await _go(Vector2(540, 800), 200)
	await _shot("hazard_01_safe")
	var laser: Node = null
	for h in _level.get_hazards():
		if "warning_ticks" in h:
			laser = h
	t = 0
	while t < 400 and int(laser.phase) != 1:
		_hold()
		await physics_frame
		t += 1
	await _shot("hazard_02_warning")
	t = 0
	while t < 100 and int(laser.phase) != 2:
		_hold()
		await physics_frame
		t += 1
	await _shot("hazard_03_active")
	t = 0
	while t < 300 and int(laser.phase) != 0:
		_hold()
		await physics_frame
		t += 1
	await _shot("hazard_04_safe_again")
	await _finish()

	# --- Death/retry strip: pre-hit -> hit -> burst -> retry (v3_l5, Moving Laser). ---
	await _start("res://levels/scenes_v3/v3_l5_movinglaser_intro.tscn")
	await _go(Vector2(540, 780), 150)
	await _shot("death_01_prehit")
	# Walk deliberately into the beam's danger zone to trigger a real death.
	t = 0
	while t < 200 and _session.state != GameSession.State.LOOP_RESET:
		_seek(Vector2(540, 820))
		await physics_frame
		t += 1
		if t == 1:
			await _shot("death_02_hit_moment")
	await _shot("death_03_burst")
	for i in 20:
		await physics_frame
	await _shot("death_04_retry_control_restored")
	await _finish()

	# --- Completion strip: approach -> enter -> Exit response -> card (v2_l1). ---
	await _start("res://levels/scenes_v2/v2_l1_move.tscn")
	await _go(Vector2(300, 1300), 250)
	await _shot("completion_01_approach")
	t = 0
	while t < 200 and _session.state != GameSession.State.LEVEL_COMPLETE:
		_seek(Vector2(780, 1450))
		await physics_frame
		t += 1
		if _player.global_position.distance_to(Vector2(780,1450)) < 60 and t % 30 == 0:
			pass
	await _shot("completion_02_exit_response")
	for i in 30:
		await process_frame
	await _shot("completion_03_card")
	await _finish()

	print("Done. All game-feel captures written to ", OUT)
	quit(0)
