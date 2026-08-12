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
##         PARTIALLY WORKING, TUNING ABANDONED (by explicit decision, not
##         an architecture problem). Root cause of the original stall
##         diagnosed by instrumenting MovementInput directly (not
##         guessed): the held drag's `_active` flag silently flips to
##         false once, early (~frame 20-50), via MovementInput._stop()'s
##         ONE call site — `_notification()` on FOCUS_OUT/PAUSED/
##         WM_CLOSE_REQUEST — which only l4's shorter early holds happen
##         to avoid. A single recovery re-press after the stall window
##         fixes it. Then replaced hand-tuned frame counts entirely with a
##         live-distance approach (watch player/echo.global_position vs.
##         the Plate's own position+radius, stop input once actually
##         within range) — robust to exact speed instead of a guessed
##         tick count. Result: both the live Player (beat 2) and the
##         replaying Echo (beat 4) visibly land on the Plate's exact
##         recorded position (760,600), screenshot-confirmed. The Door
##         (beat 5) is STILL not confirmed opening after two tolerance
##         passes (plate.radius * 0.6, then 0.3) — tried and stopped per
##         explicit direction not to chase pixel precision further. Likely
##         cause (untested): EchoPlayback's monitorable Area2D shape/
##         layer may not actually be positioned/sized to match its visual
##         root at capture time, or the Plate's actor_filter=2 check reads
##         a body/area type EchoPlayback doesn't present the same way a
##         live Player CharacterBody2D does — a real question for whoever
##         next touches Echo/Plate collision layers, NOT something this
##         driver script should keep guessing at via tolerance numbers.
##         The first 4 beats (rejection, commit, Echo approach) remain
##         valid and captured.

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
		"l17":
			await _run_l17()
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
	# Untyped on purpose: a typed PressurePlate/Door/EchoPlayback local
	# forces Godot to eagerly compile that global class at THIS script's
	# own parse time, before autoloads are registered as identifiers —
	# the exact "Identifier not found: GameAudio" compile error hit
	# earlier with a standalone debug script. `Node` + `.get()`/duck-
	# typed calls sidesteps it entirely.
	var plate: Node = null
	for child in level.get_children():
		if child.get_script() != null and child.get_script().resource_path.ends_with("pressure_plate.gd"):
			plate = child

	# Beat 2: live Player walks straight at the Plate (760,600) from spawn
	# (300,450) and stands on it — since it's Echo-only, this should
	# produce a visible WRONG-ACTOR rejection, not activation.
	# Workaround for a diagnosed stall (see the route doc comment above):
	# MovementInput._active silently flips false once, early (~frame
	# 20-50) via a `_notification()`-driven _stop() — a single recovery
	# re-press resumes movement. Rather than guess a fixed frame count to
	# reach the Plate afterward (four attempts, still landing a few px
	# short each time — see git history), drive live and watch
	# player.global_position directly, stopping input once actually
	# within the Plate's own radius. Robust to exactly how fast the
	# Player is moving, not to a hand-tuned tick count.
	TouchInputSimulator.press_and_hold_drag(input, Vector2(500, 500), Vector2(618, 512))
	for i in 60:
		await physics_frame
	TouchInputSimulator.press_and_hold_drag(input, Vector2(500, 500), Vector2(618, 512)) # recovery re-press.
	for i in 200:
		await physics_frame
		if player.global_position.distance_to(plate.global_position) <= plate.radius * 0.3:
			break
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
	# watch the Echo retrace its path toward the Plate. Same live-distance
	# approach as beat 2 — wait until the Echo is actually getting close,
	# not a hand-tuned tick count.
	var echoes: Array = level.get("_echoes")
	var echo: Node = echoes[0] if echoes.size() > 0 else null
	if echo != null:
		for i in 200:
			await physics_frame
			if echo.global_position.distance_to(plate.global_position) <= plate.radius * 1.5:
				break
	await _capture("l10_04_echo_approaches_plate")

	# Beat 5: the Echo reaches the Plate — this time it IS the accepted
	# actor. Causal pulse should be visible, Door should open.
	var door: Node = null
	for child in level.get_children():
		if child.get_script() != null and child.get_script().resource_path.ends_with("door.gd"):
			door = child
	if echo != null and door != null:
		for i in 60:
			await physics_frame
			if door.is_open:
				break
	await _capture("l10_05_echo_accepted_causal_pulse_door_opens")

## l17 = res://levels/scenes_v3/v3_l17_movingobstacle_intro.tscn. Not a
## cooperation puzzle (no plate/door) — this route exists to put a real
## screenshot behind an already-documented invariant: MovingObstacle.gd's
## own doc comment says the obstacle's position is a pure function of
## tick, so a committed Echo's recorded position at tick T can never
## visually contradict where the obstacle currently is when that Echo
## replays. Beat 1: live Player dodges it for real (waits for the gap,
## crosses). Beat 2: commit. Beat 3: do nothing and watch the replaying
## Echo cross the same corridor at the same ticks — it should read as
## exactly as safe as the live crossing did, never snagging or fighting
## the obstacle's current position.
func _run_l17() -> void:
	var scene: PackedScene = load("res://levels/scenes_v3/v3_l17_movingobstacle_intro.tscn")
	var level: Node = scene.instantiate()
	root.add_child(level)
	for i in 10:
		await process_frame

	await _capture("l17_01_spawn")

	var player: CharacterBody2D = level.get("_player")
	var input: MovementInput = player.get_node("MovementInput")
	var session: GameSession = level.get("_session")
	var obstacle: Node = null
	for child in level.get_children():
		if child.get_script() != null and child.get_script().resource_path.ends_with("moving_obstacle.gd"):
			obstacle = child

	# Beat 2: wait for the obstacle to clear the player's straight-down
	# corridor (both centered on x=540), then dash through. Live-distance
	# driven, same pattern as l10 — robust to exact obstacle speed/phase
	# rather than a guessed tick count.
	for i in 300:
		await physics_frame
		if absf(obstacle.global_position.x - player.global_position.x) > 160.0:
			break
	TouchInputSimulator.press_and_hold_drag(input, Vector2(500, 500), Vector2(500, 640))
	for i in 90:
		await physics_frame
		if player.global_position.y >= 900.0:
			break
	TouchInputSimulator.release(input, Vector2(500, 640))
	for i in 10:
		await physics_frame
	await _capture("l17_02_player_crossed_live")

	# Beat 3: commit right here — the Echo will replay "wait, then dash
	# through the corridor" at the exact same ticks.
	session.commit_loop()
	for i in 8:
		await physics_frame
	await _capture("l17_03_loop_committed_echo_appears")

	# Beat 4: do nothing with the live Player and watch the Echo retrace
	# its crossing. Capture the moment it's nearest the obstacle's current
	# footprint — the interesting frame for the invariant this route exists
	# to document.
	var echoes: Array = level.get("_echoes")
	var echo: Node = echoes[0] if echoes.size() > 0 else null
	if echo != null and obstacle != null:
		var closest := INF
		for i in 400:
			await physics_frame
			var d: float = echo.global_position.distance_to(obstacle.global_position)
			if d < closest:
				closest = d
			elif d > closest + 40.0: # past the closest approach — stop.
				break
	await _capture("l17_04_echo_crosses_near_obstacle")

func _capture(name: String) -> void:
	for i in 3:
		await process_frame
	var image := root.get_texture().get_image()
	var path := "%s/%s.png" % [_out_dir, name]
	image.save_png(path)
	_frame_num += 1
	print("Saved ", path)
