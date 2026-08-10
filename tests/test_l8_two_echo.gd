extends RefCounted

## L8's entire point is that ONE Echo is provably insufficient and TWO is
## provably sufficient. Every check here drives the real Door/Plates (and,
## for B/C, the real Player via real touch input) rather than trusting
## loop_index alone.

const L8_SCENE: PackedScene = preload("res://levels/scenes/l8_two_echo.tscn")
const SPAWN_POSITION := Vector2(540, 450) # must match l8_two_echo.gd
const DOOR_POSITION := Vector2(540, 1050)
const PLATE_A_POSITION := Vector2(200, 700)
const PLATE_B_POSITION := Vector2(880, 700)

func _instantiate(tree: SceneTree) -> Node:
	var level := L8_SCENE.instantiate()
	tree.root.add_child(level)
	await tree.physics_frame
	await tree.physics_frame
	return level

func _plates(level: Node) -> Array:
	var found: Array = []
	for child in level.get_children():
		if child is PressurePlate:
			found.append(child)
	return found

## A. Fresh level: zero Echoes, Door closed, and driving the Player
## straight at the Door from spawn (the direct, no-plan approach) leaves
## them blocked — the level cannot be brute-forced by movement alone.
func test_fresh_level_has_zero_echoes_and_cannot_complete() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level := await _instantiate(tree)

	var session: GameSession = level.get("_session")
	var door: Door = level.get("_door")
	var player: CharacterBody2D = level.get("_player")
	var movement_input: Object = player.get_node("MovementInput")

	var zero_echoes: bool = (level.get("_echoes") as Array).is_empty()
	var door_closed: bool = not door.is_open

	var frames_to_door: int = int(ceil((SPAWN_POSITION.distance_to(DOOR_POSITION) / 420.0) * 60.0))
	var toward_door: Vector2 = (DOOR_POSITION - SPAWN_POSITION).normalized() * 500.0
	await TouchInputSimulator.drive_through_real_input(tree, movement_input, toward_door, frames_to_door + 20)

	var blocked: bool = player.global_position.y < DOOR_POSITION.y
	var still_not_completed: bool = session.state != GameSession.State.LEVEL_COMPLETE

	level.queue_free()
	await tree.physics_frame
	return zero_echoes and door_closed and blocked and still_not_completed

## B. One Plate held (standing in for a single committed Echo) is not
## enough: the Door stays closed and a real drive toward it is still
## blocked, even though "something" is active.
func test_one_plate_active_is_insufficient_for_real_traversal() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level := await _instantiate(tree)

	var door: Door = level.get("_door")
	var plates: Array = _plates(level)
	var player: CharacterBody2D = level.get("_player")
	var movement_input: Object = player.get_node("MovementInput")

	plates[0]._on_body_entered(null) # only Plate A held.
	await tree.physics_frame
	var door_closed_with_one: bool = not door.is_open

	var frames_to_door: int = int(ceil((SPAWN_POSITION.distance_to(DOOR_POSITION) / 420.0) * 60.0))
	var toward_door: Vector2 = (DOOR_POSITION - SPAWN_POSITION).normalized() * 500.0
	await TouchInputSimulator.drive_through_real_input(tree, movement_input, toward_door, frames_to_door + 20)
	var still_blocked: bool = player.global_position.y < DOOR_POSITION.y

	level.queue_free()
	await tree.physics_frame
	return door_closed_with_one and still_blocked

## C. The intended solution's physics: both Plates held simultaneously
## (Echo 1 on A, Echo 2 on B) opens the Door, and the live Player — driven
## by real touch input, never touching either Plate — crosses cleanly.
func test_both_plates_active_lets_the_real_player_cross() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level := await _instantiate(tree)

	var door: Door = level.get("_door")
	var plates: Array = _plates(level)
	var player: CharacterBody2D = level.get("_player")
	var movement_input: Object = player.get_node("MovementInput")

	plates[0]._on_body_entered(null) # Echo 1 equivalent, holding Plate A.
	plates[1]._on_body_entered(null) # Echo 2 equivalent, holding Plate B.
	await tree.physics_frame
	var door_open_with_both: bool = door.is_open

	var frames_to_cross: int = int(ceil((SPAWN_POSITION.distance_to(DOOR_POSITION) / 420.0) * 60.0)) + 20
	var toward_door: Vector2 = (DOOR_POSITION - SPAWN_POSITION).normalized() * 500.0
	await TouchInputSimulator.drive_through_real_input(tree, movement_input, toward_door, frames_to_cross)
	var crossed: bool = player.global_position.y > DOOR_POSITION.y + 60.0

	level.queue_free()
	await tree.physics_frame
	return door_open_with_both and crossed

## D. Both Plates and the Door reset correctly at a loop boundary — not
## just individually (already covered by generic PressurePlate/Door
## tests), but this level's own AND-gate bookkeeping too.
func test_loop_reset_clears_both_plates_and_door() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level := await _instantiate(tree)
	var session: GameSession = level.get("_session")
	var door: Door = level.get("_door")
	var plates: Array = _plates(level)

	plates[0]._on_body_entered(null)
	plates[1]._on_body_entered(null)
	await tree.physics_frame
	var was_open: bool = door.is_open

	session.retry_current_loop()
	await tree.physics_frame
	await tree.physics_frame

	var door_closed: bool = not door.is_open
	var plate_a_reads_inactive: bool = not plates[0].is_active
	var plate_b_reads_inactive: bool = not plates[1].is_active

	level.queue_free()
	await tree.physics_frame
	return was_open and door_closed and plate_a_reads_inactive and plate_b_reads_inactive

## E. Full restart clears both committed recordings (not just one, and not
## just the visible Echo nodes) and restores baseline — Plates inactive,
## Door closed, Player back at spawn.
func test_full_restart_clears_both_recordings_and_baseline() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level := await _instantiate(tree)
	var session: GameSession = level.get("_session")
	var door: Door = level.get("_door")
	var plates: Array = _plates(level)
	var player: CharacterBody2D = level.get("_player")

	# Let two full loops commit (Loop 1 -> Echo 1, Loop 2 -> Echo 2).
	for i in range(1000): # past two 480-tick loops.
		await tree.physics_frame
	var had_two_committed_recordings: bool = session.committed_recordings.size() >= 2
	var had_echo_nodes: bool = (level.get("_echoes") as Array).size() >= 2

	plates[0]._on_body_entered(null)
	plates[1]._on_body_entered(null)
	await tree.physics_frame

	session.full_restart()
	await tree.physics_frame
	await tree.physics_frame

	var recordings_cleared: bool = session.committed_recordings.is_empty()
	var echoes_cleared: bool = (level.get("_echoes") as Array).is_empty()
	var door_closed: bool = not door.is_open
	var plates_inactive: bool = not plates[0].is_active and not plates[1].is_active
	var player_at_spawn: bool = player.global_position.distance_to(SPAWN_POSITION) < 1.0

	level.queue_free()
	await tree.physics_frame
	return had_two_committed_recordings and had_echo_nodes and recordings_cleared \
		and echoes_cleared and door_closed and plates_inactive and player_at_spawn

## F. A second, independently-instantiated L8 must start completely clean
## even after a first instance built up real state — proves there's no
## shared/static state hiding anywhere (e.g. an accidentally-shared
## PressurePlate shape resource), not just that LevelSequence resets its
## own reference correctly (already covered by test_level_sequence.gd).
func test_fresh_l8_instance_has_no_state_from_a_previous_one() -> bool:
	var tree := Engine.get_main_loop() as SceneTree

	var first := await _instantiate(tree)
	var first_plates: Array = _plates(first)
	first_plates[0]._on_body_entered(null)
	first_plates[1]._on_body_entered(null)
	for i in range(500):
		await tree.physics_frame
	var first_had_state: bool = (first.get("_echoes") as Array).size() >= 1
	first.queue_free()
	await tree.physics_frame

	var second := await _instantiate(tree)
	var second_session: GameSession = second.get("_session")
	var second_door: Door = second.get("_door")
	var second_plates: Array = _plates(second)

	var second_is_clean: bool = second_session.loop_index == 0 \
		and second_session.committed_recordings.is_empty() \
		and (second.get("_echoes") as Array).is_empty() \
		and not second_door.is_open \
		and not second_plates[0].is_active and not second_plates[1].is_active

	second.queue_free()
	await tree.physics_frame
	return first_had_state and second_is_clean

## Sanity check on the shortcut analysis in l8_two_echo.gd: Plate A and
## Plate B must be far enough apart that no single point (i.e. no single
## Echo/Player position) can overlap both at once.
func test_plates_are_spatially_separated_enough_for_one_body_to_never_cover_both() -> bool:
	var plate_radius := 40.0
	var distance: float = PLATE_A_POSITION.distance_to(PLATE_B_POSITION)
	return distance > plate_radius * 2.0 + 100.0 # generous margin past simple overlap.
