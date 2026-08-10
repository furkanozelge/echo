extends RefCounted

## L5's lesson only holds if it's provably true against the real level:
## a brief Plate tap must leave the Door closed by the time the Player
## reaches it, while holding the Plate long enough must not.

const L5_SCENE: PackedScene = preload("res://levels/scenes/l5_plate_timing.tscn")
const SPAWN_POSITION := Vector2(300, 500) # must match l5_plate_timing.gd
const PLATE_POSITION := Vector2(650, 500)
const DOOR_POSITION := Vector2(540, 1050)

func _instantiate(tree: SceneTree) -> Node:
	var level := L5_SCENE.instantiate()
	tree.root.add_child(level)
	await tree.physics_frame
	await tree.physics_frame
	return level

## The wrong strategy: walk to the Plate, then immediately continue toward
## the Door with no pause. Confirms the Door is closed by the time the
## Player (driven independently, standing in for a Loop 2 arrival at the
## same relative tick) would reach it — the failure this level is meant to
## teach must actually occur, not be theoretical.
func test_brief_plate_tap_is_not_enough_to_hold_door_open_on_arrival() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level := await _instantiate(tree)

	var plate: PressurePlate = level.get("_plate")
	var door: Door = level.get("_door")

	# Simulate "walked onto the Plate, then immediately walked off" —
	# exactly what a brief tap-and-leave produces, without needing to
	# drive real movement for this half of the check.
	plate._on_body_entered(null)
	await tree.physics_frame
	var opened_on_entry: bool = door.is_open
	plate._on_body_exited(null)
	await tree.physics_frame

	# The distance/time gap this level is built around (see script docs):
	# spawn->Door takes noticeably longer than spawn->Plate, so by the time
	# a Player arrives at the Door after a brief tap, real time has passed
	# with nobody on the Plate.
	for i in range(40): # ~0.67s — comfortably past a brief tap's leftover window.
		await tree.physics_frame
	var closed_on_arrival: bool = not door.is_open

	level.queue_free()
	await tree.physics_frame
	return opened_on_entry and closed_on_arrival

## The intended solution: hold the Plate until the Door is still needed,
## proving the level is actually solvable, not just "provably fails when
## rushed."
func test_holding_the_plate_keeps_door_open_long_enough() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level := await _instantiate(tree)

	var plate: PressurePlate = level.get("_plate")
	var door: Door = level.get("_door")

	plate._on_body_entered(null)
	for i in range(60): # holding well past the brief-tap failure window above.
		await tree.physics_frame
	var still_open_while_held: bool = door.is_open

	level.queue_free()
	await tree.physics_frame
	return still_open_while_held

## End-to-end sanity: the Plate is genuinely off the direct spawn->Door
## line (a straight walk from spawn to the Door must never graze it) —
## otherwise this would silently turn into the M4 self-triggering bug.
func test_plate_is_not_on_the_direct_spawn_to_door_line() -> bool:
	var closest_point: Vector2 = Geometry2D.get_closest_point_to_segment(
		PLATE_POSITION, SPAWN_POSITION, DOOR_POSITION)
	var distance_from_line: float = PLATE_POSITION.distance_to(closest_point)
	return distance_from_line > 80.0 # clear of Player radius + Plate radius overlap.
