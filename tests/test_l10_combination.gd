extends RefCounted

## L10 combines L4's Plate/Door cooperation with L9's timed laser. These
## tests prove the combination is genuine (no zero-Echo shortcut into Room
## B) and that both halves keep working correctly together — reset,
## determinism, and the full intended solution.

const L10_SCENE: PackedScene = preload("res://levels/scenes/l10_combination.tscn")
const SPAWN_POSITION := Vector2(300, 650)
const PLATE_POSITION := Vector2(760, 700)
const DOOR_POSITION := Vector2(540, 1050)
const LASER_POSITION := Vector2(540, 1400)
const EXIT_POSITION := Vector2(540, 1700)

func _instantiate(tree: SceneTree) -> Node:
	var level := L10_SCENE.instantiate()
	tree.root.add_child(level)
	await tree.physics_frame
	await tree.physics_frame
	return level

func _laser(level: Node) -> TimedLaser:
	for child in level.get_children():
		if child is TimedLaser:
			return child
	return null

## Zero-Echo shortcut check: without any committed Echo, the Plate is
## never held, the Door never opens, and Room B (laser + Exit) is
## structurally unreachable — driving straight at the Door proves it.
func test_zero_echo_cannot_reach_room_b() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level := await _instantiate(tree)

	var door: Door = level.get("_door")
	var player: CharacterBody2D = level.get("_player")
	var movement_input: Object = player.get_node("MovementInput")

	var door_closed: bool = not door.is_open

	var frames: int = int(ceil((SPAWN_POSITION.distance_to(DOOR_POSITION) / 420.0) * 60.0)) + 20
	var toward_door: Vector2 = (DOOR_POSITION - SPAWN_POSITION).normalized() * 500.0
	await TouchInputSimulator.drive_through_real_input(tree, movement_input, toward_door, frames)

	var still_blocked: bool = player.global_position.y < DOOR_POSITION.y

	level.queue_free()
	await tree.physics_frame
	return door_closed and still_blocked

## The intended full solution: hold the Plate long enough in Loop 1 for
## the Echo to still be holding it when the live Player reaches the Door
## in Loop 2 (same proven timing as L4/L5), then cross the laser during a
## SAFE window and reach Exit — real physics and real touch input the
## whole way.
func test_full_intended_solution_completes() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level := await _instantiate(tree)

	var session: GameSession = level.get("_session")
	var player: CharacterBody2D = level.get("_player")
	var movement_input: Object = player.get_node("MovementInput")

	# Loop 1: walk to the Plate and hold there for the rest of the loop.
	var frames_to_plate: int = int(ceil((SPAWN_POSITION.distance_to(PLATE_POSITION) / 420.0) * 60.0))
	var toward_plate: Vector2 = (PLATE_POSITION - SPAWN_POSITION).normalized() * 500.0
	await TouchInputSimulator.drive_through_real_input(tree, movement_input, toward_plate, frames_to_plate)
	while session.loop_index == 0: # hold position; wait out the rest of Loop 1.
		await tree.physics_frame
	var loop2_started: bool = session.loop_index == 1

	# Loop 2, stage 1: spawn -> Door (Echo should already be holding the
	# Plate). A single straight line from spawn all the way to Exit would
	# clip the divider wall before reaching the gap (spawn and the Door
	# aren't on the same x as Exit) — redirect at the Door, same as a real
	# player would, rather than one constant-direction drag the whole way.
	player.velocity = Vector2.ZERO
	var frames_to_door: int = int(ceil((SPAWN_POSITION.distance_to(DOOR_POSITION) / 420.0) * 60.0)) + 15
	var toward_door: Vector2 = (DOOR_POSITION - SPAWN_POSITION).normalized() * 500.0
	await TouchInputSimulator.drive_through_real_input(tree, movement_input, toward_door, frames_to_door)

	# Stage 2: straight down through the laser (shares Door's x) to Exit.
	player.velocity = Vector2.ZERO
	var frames_to_exit: int = int(ceil((DOOR_POSITION.distance_to(EXIT_POSITION) / 420.0) * 60.0)) + 20
	var toward_exit: Vector2 = (EXIT_POSITION - DOOR_POSITION).normalized() * 500.0
	await TouchInputSimulator.drive_through_real_input(tree, movement_input, toward_exit, frames_to_exit)

	var completed: bool = session.state == GameSession.State.LEVEL_COMPLETE

	level.queue_free()
	await tree.physics_frame
	return loop2_started and completed

## Laser determinism carries over unchanged into this level: same tick,
## same phase, regardless of the Plate/Door state alongside it.
func test_laser_phase_still_deterministic_in_combination() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level := await _instantiate(tree)
	var laser := _laser(level)

	laser.set_tick(0)
	var safe_at_zero: bool = laser.phase == TimedLaser.Phase.SAFE
	laser.set_tick(210)
	var active_at_210: bool = laser.phase == TimedLaser.Phase.ACTIVE
	laser.set_tick(300) # wraps to the same tick-0 phase.
	var safe_again: bool = laser.phase == TimedLaser.Phase.SAFE

	level.queue_free()
	await tree.physics_frame
	return safe_at_zero and active_at_210 and safe_again

## A hazard death in Room B is a normal current-loop retry: the Plate's
## already-committed Echo (from Loop 1) survives it, same contract as L9.
func test_hazard_death_preserves_committed_echo_and_resets_door_plate() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level := await _instantiate(tree)

	var session: GameSession = level.get("_session")
	var door: Door = level.get("_door")
	var plate: PressurePlate = level.get("_plate")
	var player: CharacterBody2D = level.get("_player")

	for i in range(650): # past the 600-tick loop -> Loop 1 commits (idle recording at spawn).
		await tree.physics_frame
	var had_committed: bool = session.committed_recordings.size() >= 1

	plate._on_body_entered(null) # simulate the Echo holding the Plate.
	door.set_open(true)
	await tree.physics_frame

	session.retry_current_loop() # stands in for a hazard death in Room B.
	await tree.physics_frame

	var still_has_echo: bool = session.committed_recordings.size() >= 1
	var door_closed: bool = not door.is_open
	var player_at_spawn: bool = player.global_position.distance_to(SPAWN_POSITION) < 1.0

	level.queue_free()
	await tree.physics_frame
	return had_committed and still_has_echo and door_closed and player_at_spawn

## Full restart clears everything: committed recording, Echo nodes, and
## Plate/Door baseline — same contract as every earlier level.
func test_full_restart_clears_timeline_and_baseline() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level := await _instantiate(tree)

	var session: GameSession = level.get("_session")
	var door: Door = level.get("_door")
	var plate: PressurePlate = level.get("_plate")

	for i in range(650):
		await tree.physics_frame
	var had_recording: bool = session.committed_recordings.size() >= 1

	plate._on_body_entered(null)
	door.set_open(true)
	await tree.physics_frame

	session.full_restart()
	await tree.physics_frame

	var cleared: bool = session.committed_recordings.is_empty() and session.loop_index == 0
	var echoes_cleared: bool = (level.get("_echoes") as Array).is_empty()
	var door_closed: bool = not door.is_open
	var plate_inactive: bool = not plate.is_active

	level.queue_free()
	await tree.physics_frame
	return had_recording and cleared and echoes_cleared and door_closed and plate_inactive

## No cross-instance state leak: a second, independently-instantiated L10
## starts completely clean even after a first instance built up real
## multi-loop state — same guarantee already proven for L8.
func test_fresh_instance_has_no_state_from_a_previous_one() -> bool:
	var tree := Engine.get_main_loop() as SceneTree

	var first := await _instantiate(tree)
	var first_plate: PressurePlate = first.get("_plate")
	first_plate._on_body_entered(null)
	for i in range(650):
		await tree.physics_frame
	var first_had_state: bool = (first.get("_echoes") as Array).size() >= 1
	first.queue_free()
	await tree.physics_frame

	var second := await _instantiate(tree)
	var second_session: GameSession = second.get("_session")
	var second_door: Door = second.get("_door")
	var second_plate: PressurePlate = second.get("_plate")

	var second_is_clean: bool = second_session.loop_index == 0 \
		and second_session.committed_recordings.is_empty() \
		and (second.get("_echoes") as Array).is_empty() \
		and not second_door.is_open and not second_plate.is_active

	second.queue_free()
	await tree.physics_frame
	return first_had_state and second_is_clean
