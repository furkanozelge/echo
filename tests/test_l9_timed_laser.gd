extends RefCounted

## End-to-end tests against the real L9 level: real Player, real
## TimedLaser, real GameSession — driven with real touch input wherever
## practical, not booleans alone.

const L9_SCENE: PackedScene = preload("res://levels/scenes/l9_timed_laser.tscn")
const SPAWN_POSITION := Vector2(540, 450) # must match l9_timed_laser.gd
const LASER_POSITION := Vector2(540, 1050)
const EXIT_POSITION := Vector2(540, 1650)

func _instantiate(tree: SceneTree) -> Node:
	var level := L9_SCENE.instantiate()
	tree.root.add_child(level)
	await tree.physics_frame
	await tree.physics_frame
	return level

func _laser(level: Node) -> TimedLaser:
	for child in level.get_children():
		if child is TimedLaser:
			return child
	return null

## C. Crossing while the real laser is ACTIVE triggers a real current-loop
## retry: the Player ends up back at spawn, not wherever they died.
func test_crossing_during_active_triggers_retry() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level := await _instantiate(tree)

	var session: GameSession = level.get("_session")
	var player: CharacterBody2D = level.get("_player")
	var movement_input: Object = player.get_node("MovementInput")
	var laser := _laser(level)

	# Drive the clock forward (idle, Player stays at spawn) to a point deep
	# in the ACTIVE window, timed so the Player's travel to the laser lands
	# comfortably inside it.
	var frames_to_reach_laser: int = int(ceil((SPAWN_POSITION.distance_to(LASER_POSITION) / 420.0) * 60.0))
	var target_tick_at_arrival := 230 # comfortably inside ACTIVE ([210,300)).
	var idle_ticks: int = target_tick_at_arrival - frames_to_reach_laser
	for i in range(idle_ticks):
		await tree.physics_frame

	var reset_fired := []
	session.loop_reset.connect(func() -> void: reset_fired.append(true))

	# Drive frame-by-frame (not the all-at-once helper) and stop the moment
	# a retry fires — held input continuing afterward would walk the Player
	# away from spawn again and make "did the reset actually land correctly"
	# unobservable.
	var press_pos := Vector2(500, 500)
	var toward_laser: Vector2 = (LASER_POSITION - SPAWN_POSITION).normalized() * 500.0
	TouchInputSimulator.press_and_hold_drag(movement_input, press_pos, press_pos + toward_laser)
	for i in range(frames_to_reach_laser + 20):
		await tree.physics_frame
		if reset_fired.size() >= 1:
			break
	TouchInputSimulator.release(movement_input, press_pos + toward_laser)
	await tree.physics_frame

	var retried: bool = reset_fired.size() >= 1
	var back_at_spawn: bool = player.global_position.distance_to(SPAWN_POSITION) < 1.0

	level.queue_free()
	await tree.physics_frame
	return retried and back_at_spawn

## D. Crossing during SAFE does not retry — the Player actually clears the
## laser's line and keeps moving toward Exit.
func test_crossing_during_safe_does_not_retry() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level := await _instantiate(tree)

	var session: GameSession = level.get("_session")
	var player: CharacterBody2D = level.get("_player")
	var movement_input: Object = player.get_node("MovementInput")

	# Tick 0 is SAFE; cross immediately, no waiting required.
	var frames_to_cross: int = int(ceil((SPAWN_POSITION.distance_to(LASER_POSITION) / 420.0) * 60.0)) + 20
	var toward_laser: Vector2 = (LASER_POSITION - SPAWN_POSITION).normalized() * 500.0
	await TouchInputSimulator.drive_through_real_input(tree, movement_input, toward_laser, frames_to_cross)

	var crossed: bool = player.global_position.y > LASER_POSITION.y
	var never_retried: bool = session.loop_index == 0 and session.state == GameSession.State.LOOP_ACTIVE

	level.queue_free()
	await tree.physics_frame
	return crossed and never_retried

## F. An Echo standing inside the beam during ACTIVE is never affected —
## no kill signal, no change to its recording, it just keeps replaying.
func test_echo_inside_active_beam_is_unaffected() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level := await _instantiate(tree)

	var laser := _laser(level)
	var echo_scene: PackedScene = load("res://timeline/echo_playback.tscn")
	var echo: EchoPlayback = echo_scene.instantiate()
	level.add_child(echo)
	var recording := PackedVector2Array([LASER_POSITION, LASER_POSITION, LASER_POSITION])
	echo.set_recording(recording)
	echo.set_tick(1) # parked exactly on the laser's position.
	await tree.physics_frame

	var killed := []
	laser.player_killed.connect(func() -> void: killed.append(true))

	for t in range(180, 260): # sweep through WARNING and deep into ACTIVE.
		laser.set_tick(t)
		await tree.physics_frame

	var never_killed: bool = killed.is_empty()
	var recording_unchanged: bool = echo.frame_count() == 3
	var echo_still_visible: bool = echo.visible

	level.queue_free()
	await tree.physics_frame
	return never_killed and recording_unchanged and echo_still_visible

## G. A hazard death is a current-loop retry like any other: committed
## Echoes from an earlier loop survive it.
func test_hazard_death_preserves_previously_committed_echoes() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level := await _instantiate(tree)
	var session: GameSession = level.get("_session")

	for i in range(500): # past the 480-tick loop -> Loop 1 commits (idle recording).
		await tree.physics_frame
	var had_a_committed_recording: bool = session.committed_recordings.size() >= 1

	session.retry_current_loop() # stands in for a hazard death during Loop 2.
	await tree.physics_frame

	var still_has_it: bool = session.committed_recordings.size() >= 1
	var index_unchanged: bool = session.loop_index >= 1

	level.queue_free()
	await tree.physics_frame
	return had_a_committed_recording and still_has_it and index_unchanged

## H. Retry restores Player, clock, and hazard to loop-time baseline —
## nothing stale left over from the death.
func test_retry_restores_baseline_with_no_leakage() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level := await _instantiate(tree)

	var session: GameSession = level.get("_session")
	var player: CharacterBody2D = level.get("_player")
	var laser := _laser(level)

	# Standing inside the beam as it goes ACTIVE triggers the hazard's own
	# kill -> retry automatically (already proven by test E and the
	# TimedLaser unit tests) — ride that real trigger rather than calling
	# retry_current_loop() directly, and check state right as it lands,
	# before any further ticks can move the clock past 0 again.
	player.global_position = LASER_POSITION
	var retried := []
	session.loop_reset.connect(func() -> void: retried.append(true))
	for i in range(230): # into ACTIVE; the auto-retry fires partway through.
		await tree.physics_frame
		if retried.size() >= 1:
			break

	var clock_reset: bool = session.clock.current_tick == 0
	var player_reset: bool = player.global_position.distance_to(SPAWN_POSITION) < 1.0
	await tree.physics_frame # one frame so the hazard's own set_tick(0) call lands.
	var laser_reset: bool = laser.phase == TimedLaser.Phase.SAFE

	level.queue_free()
	await tree.physics_frame
	return clock_reset and player_reset and laser_reset

## I. Full restart clears the entire timeline, same contract as every
## other level.
func test_full_restart_clears_timeline() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level := await _instantiate(tree)
	var session: GameSession = level.get("_session")

	for i in range(500):
		await tree.physics_frame
	var had_recording: bool = session.committed_recordings.size() >= 1

	session.full_restart()
	await tree.physics_frame

	var cleared: bool = session.committed_recordings.is_empty() and session.loop_index == 0

	level.queue_free()
	await tree.physics_frame
	return had_recording and cleared

## J. The intended solution actually works: cross during a SAFE window and
## reach Exit, real physics throughout.
func test_can_complete_through_the_safe_window() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level := await _instantiate(tree)

	var session: GameSession = level.get("_session")
	var player: CharacterBody2D = level.get("_player")
	var movement_input: Object = player.get_node("MovementInput")

	var frames_to_exit: int = int(ceil((SPAWN_POSITION.distance_to(EXIT_POSITION) / 420.0) * 60.0)) + 20
	var toward_exit: Vector2 = (EXIT_POSITION - SPAWN_POSITION).normalized() * 600.0
	await TouchInputSimulator.drive_through_real_input(tree, movement_input, toward_exit, frames_to_exit)

	var completed: bool = session.state == GameSession.State.LEVEL_COMPLETE

	level.queue_free()
	await tree.physics_frame
	return completed
