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
##   godot --path . --script dev_tools/scripted_playthrough_capture.gd -- <out_dir> [route]
##
## route: "l4" (default) or "l10".
##   l4  = res://levels/scenes/l4_first_cooperation.tscn. ANY-actor Plate.
##         Full loop: Player action -> committed Echo -> Echo holds the
##         Plate -> live Player takes a different route through the now-
##         open Door -> Exit. Verified to reach genuine level completion.
##   l10 = res://levels/scenes_v3/v3_l10_undo_echo.tscn. ECHO-ONLY Plate
##         (actor_filter=2) — intended to capture the beats l4 cannot: an
##         Echo-specific interaction actually accepting the Echo, and the
##         causal pulse/Door response that follows.
##         NOT YET WORKING — root cause now actually diagnosed (not just
##         guessed): spawn_position/player.global_position match the
##         .tres exactly (300,450), so it is NOT a coordinate mismatch.
##         Instrumented MovementInput directly and found `_active` flips
##         to false partway through the held drag — around frame 20-50 of
##         a still-held press, with no `release()` ever called — stopping
##         the Player at roughly (561,477), well short of the Plate at
##         (760,600). This does NOT happen on l4's route (holds up to 78
##         frames fine). MovementInput._stop() only has one call site
##         (`_notification` on FOCUS_OUT/PAUSED/WM_CLOSE_REQUEST), which
##         should fire identically across scenes if it fires at all — so
##         either something in v3_l10 specifically triggers one of those
##         notifications (unlikely, but unconfirmed), or `_active` is
##         being cleared through some path not yet found. Next step:
##         connect to MovementInput's own signals/notification handler
##         directly (not just poll `_active` after the fact) to catch the
##         exact tick and call site where it flips.

const TouchInputSimulator = preload("res://tests/touch_input_helper.gd")

var _out_dir: String
var _frame_num: int = 0

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 1:
		push_error("Usage: scripted_playthrough_capture.gd -- <out_dir> [route]")
		quit(1)
		return
	_out_dir = args[0]
	var route: String = args[1] if args.size() > 1 else "l4"
	DirAccess.make_dir_recursive_absolute(_out_dir)

	match route:
		"l10":
			await _run_l10()
		_:
			await _run_l4()

	print("Done. %d frames captured to %s" % [_frame_num, _out_dir])
	quit(0)

func _run_l4() -> void:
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

func _run_l10() -> void:
	var scene: PackedScene = load("res://levels/scenes_v3/v3_l10_undo_echo.tscn")
	var level: Node = scene.instantiate()
	root.add_child(level)
	for i in 10:
		await process_frame

	await _capture("l10_01_spawn")

	var player: CharacterBody2D = level.get("_player")
	var input: MovementInput = player.get_node("MovementInput")
	var session: GameSession = level.get("_session")

	# Beat 2: live Player walks straight at the Plate (760,600) from spawn
	# (300,450) and stands on it — since it's Echo-only, this should
	# produce a visible WRONG-ACTOR rejection, not activation.
	TouchInputSimulator.press_and_hold_drag(input, Vector2(500, 500), Vector2(618, 512))
	for i in 100:
		await physics_frame
	TouchInputSimulator.release(input, Vector2(618, 512))
	for i in 10:
		await physics_frame
	await _capture("l10_02_player_touches_echo_only_plate_rejected")

	# Beat 3: commit the loop right here — the Echo will replay this exact
	# "walk to the plate, stand on it" path.
	session.commit_loop()
	for i in 8:
		await physics_frame
	await _capture("l10_03_loop_committed_echo_appears")

	# Beat 4: do nothing with the live Player (fresh at spawn) and just
	# watch the Echo retrace its path toward the Plate. The Echo takes the
	# same ~110 physics ticks the live Player took in Loop 1 to get there.
	for i in 70:
		await physics_frame
	await _capture("l10_04_echo_approaches_plate")

	# Beat 5: the Echo reaches the Plate — this time it IS the accepted
	# actor. Causal pulse should be visible, Door should open.
	for i in 40:
		await physics_frame
	await _capture("l10_05_echo_accepted_causal_pulse_door_opens")

func _capture(name: String) -> void:
	for i in 3:
		await process_frame
	var image := root.get_texture().get_image()
	var path := "%s/%s.png" % [_out_dir, name]
	image.save_png(path)
	_frame_num += 1
	print("Saved ", path)
