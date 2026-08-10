extends LevelRunner

## L6 — Route Variation. The new idea: "the route I record matters, not
## merely the destination."
##
## Design reasoning (GAME.md):
## 1. New temporal idea: two different Loop 1 routes can both reach the
##    same place, but only one of them produces a useful Echo. Which way
##    you went matters, not just that you got there.
## 2. What a failure teaches: the Player can see the Door still closed and
##    no Echo anywhere near the Plate — a legible "I went the wrong way"
##    signal, not a hidden rule. Retrying and consciously choosing the
##    other side of the obstacle is the fix.
## 3. Simplest version: one rectangular obstacle placed squarely on the
##    direct spawn->Door line, forcing a binary left/right detour choice
##    (not a maze). The Plate sits only behind the left side, so only a
##    left-detour route helps; the right side is a fully valid, "wasted"
##    path to the same Door. No new mechanic — this is pure geometry.

const PLATE_SCENE: PackedScene = preload("res://interactions/pressure_plate.tscn")
const DOOR_SCENE: PackedScene = preload("res://interactions/door.tscn")
const EXIT_SCENE: PackedScene = preload("res://interactions/exit.tscn")

const ARENA_RECT := Rect2(90, 300, 900, 1500)
const DIVIDER_Y := 1050.0
const DOOR_GAP_WIDTH := 220.0

const SPAWN_POSITION := Vector2(500, 450)
const OBSTACLE_RECT := Rect2(440, 550, 200, 300) # squarely blocks the direct spawn->Door line.
const PLATE_POSITION := Vector2(300, 700) # reachable only via the left detour around the obstacle.
const EXIT_POSITION := Vector2(540, 1500)

var _door: Door
var _plate: PressurePlate

func _build_level() -> void:
	loop_duration_ticks = 480 # 8s
	spawn_position = SPAWN_POSITION

	_add_room_walls(ARENA_RECT)
	_add_wall(OBSTACLE_RECT)

	var gap_left := ARENA_RECT.get_center().x - DOOR_GAP_WIDTH / 2.0
	var gap_right := ARENA_RECT.get_center().x + DOOR_GAP_WIDTH / 2.0
	var divider_top := DIVIDER_Y - WALL_THICKNESS / 2.0
	_add_wall(Rect2(ARENA_RECT.position.x, divider_top, gap_left - ARENA_RECT.position.x, WALL_THICKNESS))
	_add_wall(Rect2(gap_right, divider_top, ARENA_RECT.end.x - gap_right, WALL_THICKNESS))

	_door = DOOR_SCENE.instantiate()
	_door.size = Vector2(DOOR_GAP_WIDTH, WALL_THICKNESS)
	_door.position = Vector2(ARENA_RECT.get_center().x, DIVIDER_Y)
	add_child(_door)
	register_resettable(_door.set_open.bind(false))

	_plate = PLATE_SCENE.instantiate()
	_plate.position = PLATE_POSITION
	_plate.activated.connect(func() -> void: _door.set_open(true))
	_plate.deactivated.connect(func() -> void: _door.set_open(false))
	add_child(_plate)
	register_resettable(_plate.force_reset)

	var exit_node: Exit = EXIT_SCENE.instantiate()
	exit_node.position = EXIT_POSITION
	exit_node.player_reached.connect(_session.complete_level)
	add_child(exit_node)
