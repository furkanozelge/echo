extends LevelRunner

## L5 — Plate Duration/Timing. The new idea: "my past route isn't enough by
## itself — my Echo needs to occupy the Plate at the right time, and for
## long enough, while I use the opened route."
##
## Design reasoning (GAME.md):
## 1. New temporal idea: presence alone isn't the lesson anymore (that was
##    L4) — DURATION/timing is. A brief tag-and-leave visit to the Plate
##    is deliberately insufficient.
## 2. What a failure teaches: the Player can directly SEE their Echo reach
##    the Plate, then walk off it (ring goes dark) well before they
##    themselves reach the Door — a visible, understandable cause, not a
##    hidden rule.
## 3. Simplest version: no new mechanic at all. The existing Plate/Door
##    physics already produce this lesson on their own once the spawn->
##    Plate distance and spawn->Door distance are deliberately decoupled
##    (in L4 they happened to roughly coincide, which is why a quick tag
##    was often "close enough"). Here they don't: the Plate is close to
##    spawn (quick to reach) while the Door is considerably farther, so a
##    brief visit leaves the Echo idle long before the Player arrives —
##    only a deliberate wait bridges the gap. Pure geometry, zero new code
##    in Door/PressurePlate.

const PLATE_SCENE: PackedScene = preload("res://interactions/pressure_plate.tscn")
const DOOR_SCENE: PackedScene = preload("res://interactions/door.tscn")
const EXIT_SCENE: PackedScene = preload("res://interactions/exit.tscn")

const ARENA_RECT := Rect2(90, 300, 900, 1500)
const DIVIDER_Y := 1050.0
const DOOR_GAP_WIDTH := 220.0

const SPAWN_POSITION := Vector2(300, 500)
const PLATE_POSITION := Vector2(650, 500) # close/quick detour from spawn, off the direct spawn->Door line.
const EXIT_POSITION := Vector2(540, 1500)

var _door: Door
var _plate: PressurePlate

func _build_level() -> void:
	loop_duration_ticks = 480 # 8s
	spawn_position = SPAWN_POSITION

	_add_room_walls(ARENA_RECT)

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
