extends RefCounted

## L7's lesson depends on a real AND condition: the Door must stay closed
## if only one Plate is active, and open only when both are — proving
## "simultaneous," not "either."

const L7_SCENE: PackedScene = preload("res://levels/scenes/l7_simultaneous_intentions.tscn")

func _instantiate(tree: SceneTree) -> Node:
	var level := L7_SCENE.instantiate()
	tree.root.add_child(level)
	await tree.physics_frame
	await tree.physics_frame
	return level

func _plates(level: Node) -> Array:
	# _build_level() creates plate1/plate2 as locals, not fields — reach
	# them the same way the real game does: by node position in the tree.
	var found: Array = []
	for child in level.get_children():
		if child is PressurePlate:
			found.append(child)
	return found

func test_door_stays_closed_with_only_plate1_active() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level := await _instantiate(tree)
	var door: Door = level.get("_door")
	var plates: Array = _plates(level)

	plates[0]._on_body_entered(null)
	await tree.physics_frame
	var still_closed: bool = not door.is_open

	level.queue_free()
	await tree.physics_frame
	return still_closed

func test_door_stays_closed_with_only_plate2_active() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level := await _instantiate(tree)
	var door: Door = level.get("_door")
	var plates: Array = _plates(level)

	plates[1]._on_body_entered(null)
	await tree.physics_frame
	var still_closed: bool = not door.is_open

	level.queue_free()
	await tree.physics_frame
	return still_closed

## The intended solution: both Plates active at once opens the Door, and
## either one alone releasing closes it again — proves the AND is live,
## not latched.
func test_door_opens_only_while_both_plates_are_active_simultaneously() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level := await _instantiate(tree)
	var door: Door = level.get("_door")
	var plates: Array = _plates(level)

	plates[0]._on_body_entered(null)
	plates[1]._on_body_entered(null)
	await tree.physics_frame
	var open_with_both: bool = door.is_open

	plates[0]._on_body_exited(null) # only one lets go
	await tree.physics_frame
	var closed_when_either_releases: bool = not door.is_open

	level.queue_free()
	await tree.physics_frame
	return open_with_both and closed_when_either_releases

## Plate2 is meant to cover the Door's approach widely enough that simply
## walking toward the Door (real touch input, no special aim) satisfies it
## on its own — the Player's "own job" here is automatic, not a second
## precision task layered on top of the first.
func test_plate2_activates_automatically_by_walking_toward_the_door() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level := await _instantiate(tree)

	var player: CharacterBody2D = level.get("_player")
	var spawn: Vector2 = level.get("spawn_position")
	var door: Door = level.get("_door")
	var movement_input: Object = player.get_node("MovementInput")
	var plates: Array = _plates(level)
	var plate2: PressurePlate = plates[1] # PLATE2_POSITION is near the Door, PLATE1 is off to the side.

	# Drive input isn't adaptive (constant direction for the held duration),
	# so stop around Plate2's own position rather than cruising past it
	# toward the Door and out the far side of Plate2's radius.
	var plate2_pos: Vector2 = plate2.global_position
	var travel_distance: float = spawn.distance_to(plate2_pos)
	var frames_to_arrive: int = int(ceil((travel_distance / 420.0) * 60.0))
	var toward_door: Vector2 = (door.global_position - spawn).normalized() * 500.0
	await TouchInputSimulator.drive_through_real_input(tree, movement_input, toward_door, frames_to_arrive)

	var plate2_active: bool = plate2.is_active

	level.queue_free()
	await tree.physics_frame
	return plate2_active

## L7's AND-gate introduces level-local state (_plate1_active/_plate2_active
## bools) that no generic Door/PressurePlate test covers. A loop boundary
## must clear it completely — both Plates inactive, Door closed — even
## though the underlying PressurePlate.force_reset() calls run independently
## of each other and of the Door's own reset.
func test_loop_reset_clears_both_plates_and_closes_door() -> bool:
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

	var closed_after_reset: bool = not door.is_open
	var plate1_still_reads_active: bool = plates[0].is_active
	var plate2_still_reads_active: bool = plates[1].is_active

	level.queue_free()
	await tree.physics_frame
	return was_open and closed_after_reset and not plate1_still_reads_active and not plate2_still_reads_active
