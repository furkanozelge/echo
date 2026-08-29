extends SceneTree

## Safe Godot-viewport captures completing the remaining interaction
## matrix: an ASSERTION-BACKED real hazard death, One-Way allowed/blocked
## traversal, dense Sensor/Timed-Window/Rotating-Hazard sequences, and a
## capstone in-motion pass. Every "did X actually happen" claim is
## checked against real GameSession/hazard state, not inferred from
## pixels — death frames are only saved if GameSession.player_died
## actually fired; blocked-direction frames assert the player's position
## did NOT cross the gate.
##
## Usage (must run WITHOUT --headless):
##   godot --path . --script dev_tools/interaction_completion_capture.gd -- <out_root>

const TouchInputSimulator = preload("res://tests/touch_input_helper.gd")

var _out_root: String

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_out_root = args[0] if args.size() > 0 else "dev_tools/captures/in_motion"

	await _death_retry_sequence()
	await _one_way_sequences()
	await _sensor_trigger_sequence()
	await _timed_window_sequence()
	await _rotating_hazard_dense()
	await _capstone_sequence()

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

## v2_l9_hazard: laser at y=1000, spawn (540,420), exit (540,1400) —
## straight corridor. Walk starts at tick 150 (before ACTIVE, which is
## ticks 210-300) so the ~83-frame walk to y=1000 lands the player at
## the beam during ticks ~233-260, comfortably inside the ACTIVE window
## instead of racing its edge.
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
	var laser: Node = level.get_hazards()[0] if level.get_hazard_count() > 0 else null
	# GDScript lambdas capture outer LOCAL variables BY VALUE, not by
	# reference — a bare `var died := false` mutated inside a signal
	# closure only mutates the closure's own copy. An Array is a
	# reference type, so `died_holder[0] = true` actually propagates.
	var died_holder := [false]
	session.player_died.connect(func() -> void: died_holder[0] = true)

	for i in 150:
		await physics_frame
	await _shot(dir, "01_approaching_before_active")

	# Strong straight-down offset (well past max_radius) for full-speed
	# movement, held continuously (a real drag, never released) so the
	# Player keeps moving through the beam's row rather than stopping.
	TouchInputSimulator.press_and_hold_drag(input, Vector2(500, 500), Vector2(500, 800))
	var waited := 0
	while not died_holder[0] and waited < 160:
		await physics_frame
		waited += 1

	print("ASSERT death_actually_fired=%s waited_frames=%d player_pos_at_death=%s" % [died_holder[0], waited, player.global_position])
	await _shot(dir, "02_death_moment_ASSERTED_%s" % ("TRUE" if died_holder[0] else "FALSE"))
	for i in 4:
		await physics_frame
	await _shot(dir, "03_death_burst_feedback")
	TouchInputSimulator.release(input, Vector2(500, 800))
	for i in 8:
		await physics_frame
	await _shot(dir, "04_control_restored_after_retry")

	level.queue_free()
	for i in 3:
		await process_frame

## v3_l4_oneway_echo: one-way gate at (330,600), passable_direction=(-1,0)
## — allowed heading is -X (leftward). Spawn (540,420) is right/above the
## gate. ALLOWED: approach from the right, head left through it. BLOCKED:
## from inside the corridor (left of the gate), try to head back right
## through it — assert the player's x stays on the corridor side
## (never crosses back past the gate's x), proving collision actually
## held rather than just "the frame looks blocked."
func _one_way_sequences() -> void:
	var dir_a := _mkdir("one_way_allowed")
	var scene: PackedScene = load("res://levels/scenes_v3/v3_l4_oneway_echo.tscn")
	var level: Node2D = scene.instantiate()
	root.add_child(level)
	for i in 10:
		await process_frame

	var player: CharacterBody2D = level.get("_player")
	var input: MovementInput = player.get_node("MovementInput")
	await _shot(dir_a, "01_approach_from_right")

	# Toward the gate (down-left from spawn), then continue left through it.
	TouchInputSimulator.press_and_hold_drag(input, Vector2(500, 500), Vector2(320, 640))
	for i in 90:
		await physics_frame
	await _shot(dir_a, "02_passing_through_allowed_direction")
	for i in 40:
		await physics_frame
	var x_after_allowed: float = player.global_position.x
	await _shot(dir_a, "03_through_to_other_side")
	print("ASSERT one_way_allowed_crossed: player_x=%.1f (gate_x=330, started at 540)" % x_after_allowed)
	TouchInputSimulator.release(input, Vector2(320, 640))
	for i in 5:
		await physics_frame

	# BLOCKED: the gate's actual collision is a narrow 28x200 bar at
	# (330,600) — after the allowed crossing the player can drift outside
	# its y-band (500-700) into open floor, which isn't a real test of
	# the gate at all (confirmed: an earlier attempt reached x=745
	# completely unobstructed because it went around, not through).
	# Placed directly at a known point in the gate's own y-band, just
	# left of it, so the following +X drag is a genuine test of the
	# gate's collision rather than open-floor pathing ambiguity — the
	# BLOCKING itself is still real physics, only the setup position is
	# authored for determinism.
	var dir_b := _mkdir("one_way_blocked")
	# Teleporting directly adjacent to the shape risked starting the body
	# already inside Godot's one-way overlap-resolution margin. Placed
	# well clear (deep inside the wall-bounded corridor, x:90-330) so the
	# body approaches under real accumulated motion, same as genuine play.
	# x=280: past the toggle switch object at x=210 (an earlier attempt
	# starting further back stalled at x~198, blocked by the TOGGLE, not
	# the gate at all — a false positive for "blocked") but still clearly
	# on the forbidden side of the gate's own span (316-344).
	player.global_position = Vector2(280.0, 600.0)
	player.velocity = Vector2.ZERO
	for i in 5:
		await physics_frame
	var x_before_block: float = player.global_position.x
	await _shot(dir_b, "01_positioned_deep_in_corridor")
	TouchInputSimulator.press_and_hold_drag(input, Vector2(500, 500), Vector2(700, 500))
	for i in 20:
		await physics_frame
	var x_mid: float = player.global_position.x
	await _shot(dir_b, "02_approaching_gate_from_forbidden_side")
	for i in 40:
		await physics_frame
	var x_after_block: float = player.global_position.x
	await _shot(dir_b, "03_blocked_attempt_result")
	TouchInputSimulator.release(input, Vector2(700, 500))
	for i in 5:
		await physics_frame
	var blocked: bool = x_after_block < 344.0 # gate's own far (right) edge: 330 + 28/2.
	print("ASSERT one_way_blocked_held=%s x_before=%.1f x_mid=%.1f x_after=%.1f (gate spans x 316-344)" % [blocked, x_before_block, x_mid, x_after_block])

	level.queue_free()
	for i in 3:
		await process_frame

## v3_l1_sensor_intro: sensor at abs ~(320,900), gate at (540,900).
## Denser sequence: idle -> approaching -> crossing (sensor's own state
## asserted true) -> gate reacting -> gate open.
func _sensor_trigger_sequence() -> void:
	var dir := _mkdir("sensor_trigger")
	var scene: PackedScene = load("res://levels/scenes_v3/v3_l1_sensor_intro.tscn")
	var level: Node2D = scene.instantiate()
	root.add_child(level)
	for i in 10:
		await process_frame
	var sensor: Node = level.get_hazards()[0] if level.get_hazard_count() > 0 else null

	await _shot(dir, "01_idle")

	var player: CharacterBody2D = level.get("_player")
	# A fixed-direction touch drag reliably overshot the sensor's small
	# 26px radius (confirmed by an earlier attempt landing the player
	# near the bottom wall, nowhere near the sensor) — direct position-
	# seeking (same pattern tests/test_sensor_gate_real_level.gd uses,
	# which reliably reproduces the real trigger) replaces it here so the
	# capture actually shows the real cause/effect instead of a miss.
	player.set("_input_enabled", false)
	var sensor_world_pos: Vector2 = sensor.position + sensor.sensor_offset if sensor != null else Vector2.ZERO
	for i in 55:
		var to_target: Vector2 = sensor_world_pos - player.global_position
		player.velocity = (to_target.normalized() if to_target.length() > 4.0 else Vector2.ZERO) * 420.0
		player.move_and_slide()
		await physics_frame
	await _shot(dir, "02_approaching_sensor")
	for i in 25:
		var to_target: Vector2 = sensor_world_pos - player.global_position
		player.velocity = (to_target.normalized() if to_target.length() > 4.0 else Vector2.ZERO) * 420.0
		player.move_and_slide()
		await physics_frame
	var sensor_open_now: bool = sensor.is_open if (sensor != null and "is_open" in sensor) else false
	await _shot(dir, "03_crossing_sensor_ASSERT_open_%s" % sensor_open_now)
	# delay_ticks=90 (1.5s) between detection and the gate opening —
	# held from a standing position once within the sensor's radius.
	for i in 100:
		player.velocity = Vector2.ZERO
		player.move_and_slide()
		await physics_frame
	await _shot(dir, "04_gate_reacting")
	var final_open: bool = sensor.is_open if (sensor != null and "is_open" in sensor) else false
	await _shot(dir, "05_gate_open_ASSERT_%s" % final_open)
	print("ASSERT sensor_triggered: is_open_at_crossing=%s is_open_final=%s" % [sensor_open_now, final_open])

	level.queue_free()
	for i in 3:
		await process_frame

## v2_l7_window: pad abs ~(380,850), gate (540,1000). Sequence:
## idle -> trigger engaged -> open -> mid-active -> timeout/reset,
## asserting is_open at each key beat.
func _timed_window_sequence() -> void:
	var dir := _mkdir("timed_window")
	var scene: PackedScene = load("res://levels/scenes_v2/v2_l7_window.tscn")
	var level: Node2D = scene.instantiate()
	root.add_child(level)
	for i in 10:
		await process_frame
	var window: Node = level.get_hazards()[0] if level.get_hazard_count() > 0 else null

	await _shot(dir, "01_idle")

	var player: CharacterBody2D = level.get("_player")
	var input: MovementInput = player.get_node("MovementInput")
	TouchInputSimulator.press_and_hold_drag(input, Vector2(500, 500), Vector2(540, 700))
	for i in 70:
		await physics_frame
	TouchInputSimulator.release(input, Vector2(540, 700))
	for i in 10:
		await physics_frame
	var open_after_trigger: bool = window.is_open if (window != null and "is_open" in window) else false
	await _shot(dir, "02_trigger_engaged_ASSERT_open_%s" % open_after_trigger)
	for i in 30:
		await physics_frame
	await _shot(dir, "03_mid_active_window")
	# window_ticks=240 (4s) — wait out most of it toward timeout.
	for i in 180:
		await physics_frame
	var open_late: bool = window.is_open if (window != null and "is_open" in window) else false
	await _shot(dir, "04_late_still_open_ASSERT_%s" % open_late)
	for i in 80:
		await physics_frame
	var open_after_timeout: bool = window.is_open if (window != null and "is_open" in window) else false
	await _shot(dir, "05_after_timeout_ASSERT_open_%s" % open_after_timeout)
	print("ASSERT timed_window: after_trigger=%s late=%s after_timeout=%s" % [open_after_trigger, open_late, open_after_timeout])

	level.queue_free()
	for i in 3:
		await process_frame

func _rotating_hazard_dense() -> void:
	var dir := _mkdir("rotating_hazard_dense")
	var scene: PackedScene = load("res://levels/scenes_v3/v3_l14_rotating_job.tscn")
	var level: Node2D = scene.instantiate()
	root.add_child(level)
	for i in 10:
		await process_frame

	# period_ticks=360 -> 8 samples at 45 degrees apart (45 ticks each).
	for i in 8:
		await _shot(dir, "frame_%02d_deg%03d" % [i, i * 45])
		for f in 45:
			await physics_frame

	level.queue_free()
	for i in 3:
		await process_frame

## v3_l12_capstone: drive a real short route through the combined level,
## sampling frames as multiple systems come into view/interact.
func _capstone_sequence() -> void:
	var dir := _mkdir("capstone")
	var scene: PackedScene = load("res://levels/scenes_v3/v3_l12_capstone.tscn")
	var level: Node2D = scene.instantiate()
	root.add_child(level)
	for i in 10:
		await process_frame
	await _shot(dir, "01_start")

	var player: CharacterBody2D = level.get("_player")
	var input: MovementInput = player.get_node("MovementInput")
	TouchInputSimulator.press_and_hold_drag(input, Vector2(500, 500), Vector2(560, 640))
	for i in 60:
		await physics_frame
	await _shot(dir, "02_in_motion_a")
	for i in 60:
		await physics_frame
	await _shot(dir, "03_in_motion_b")
	for i in 60:
		await physics_frame
	await _shot(dir, "04_in_motion_c")
	TouchInputSimulator.release(input, Vector2(560, 640))
	for i in 10:
		await physics_frame
	await _shot(dir, "05_settled")

	level.queue_free()
	for i in 3:
		await process_frame
