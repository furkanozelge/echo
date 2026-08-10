extends RefCounted

## L6's lesson only holds if the two routes genuinely diverge against the
## real level: the obstacle actually blocks the direct line (forcing a
## real choice), the Plate is reachable via the left detour, and it is
## NOT reachable by a route that only goes around the right side.

const L6_SCENE: PackedScene = preload("res://levels/scenes/l6_route_variation.tscn")
const SPAWN_POSITION := Vector2(500, 450) # must match l6_route_variation.gd
const DOOR_POSITION := Vector2(540, 1050)
const OBSTACLE_RECT := Rect2(440, 550, 200, 300)
const PLATE_POSITION := Vector2(300, 700)
const PLATE_RADIUS := 40.0
const PLAYER_RADIUS := 32.0

func test_obstacle_blocks_the_direct_spawn_to_door_line() -> bool:
	var closest_point: Vector2 = Geometry2D.get_closest_point_to_segment(
		OBSTACLE_RECT.get_center(), SPAWN_POSITION, DOOR_POSITION)
	# The direct line must pass within the obstacle's half-diagonal of its
	# center — i.e. it actually clips the rectangle, not just runs near it.
	var half_diagonal: float = (OBSTACLE_RECT.size / 2.0).length()
	return OBSTACLE_RECT.get_center().distance_to(closest_point) < half_diagonal

## A route that only ever goes around the RIGHT side of the obstacle
## (x > obstacle's right edge the whole time) must never come close enough
## to activate the Plate — otherwise both routes would "work" and the
## level wouldn't teach anything.
func test_right_detour_never_comes_near_the_plate() -> bool:
	var right_edge: float = OBSTACLE_RECT.end.x
	var reach: float = PLATE_RADIUS + PLAYER_RADIUS
	# Closest a right-side-only path could plausibly get to the Plate is
	# bounded by staying at/right of the obstacle's right edge.
	var min_possible_distance: float = right_edge - PLATE_POSITION.x
	return min_possible_distance > reach

## The left detour, by construction, actually reaches the Plate (sanity
## check that PLATE_POSITION is a real, activatable target, not stranded
## behind a wall of its own).
func test_left_detour_can_reach_the_plate() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level := L6_SCENE.instantiate()
	tree.root.add_child(level)
	await tree.physics_frame
	await tree.physics_frame

	var player: CharacterBody2D = level.get("_player")
	var plate: PressurePlate = level.get("_plate")
	var movement_input: Object = player.get_node("MovementInput")

	# Head left and down, around the obstacle's left side, toward the Plate.
	# Drive input isn't adaptive (constant direction for the held duration),
	# so stop close to arrival rather than cruising through and past the
	# Plate's radius — otherwise it activates mid-transit and deactivates
	# again before this checks it.
	var travel_distance: float = SPAWN_POSITION.distance_to(PLATE_POSITION)
	var frames_to_arrive: int = int(ceil((travel_distance / 420.0) * 60.0))
	var toward_plate: Vector2 = (PLATE_POSITION - SPAWN_POSITION).normalized() * 500.0
	await TouchInputSimulator.drive_through_real_input(tree, movement_input, toward_plate, frames_to_arrive)

	var reached: bool = player.global_position.distance_to(PLATE_POSITION) < PLATE_RADIUS + PLAYER_RADIUS + 20.0
	var plate_active: bool = plate.is_active

	level.queue_free()
	await tree.physics_frame
	return reached and plate_active
