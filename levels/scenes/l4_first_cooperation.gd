extends LevelRunner

## L4 — First Cooperation. The new idea: "my previous self can hold/do
## something while I go elsewhere." First true temporal-cooperation puzzle,
## reusing the existing Plate + Door + Exit mechanics as-is — no new
## mechanic. This is the same two-room puzzle validated in M4 (see the
## bug-fix history in git log for why the Plate sits off the direct
## spawn-to-Door line and why Door state is always toggled via
## set_deferred), now expressed as a LevelRunner subclass.

const PLATE_SCENE: PackedScene = preload("res://interactions/pressure_plate.tscn")
const DOOR_SCENE: PackedScene = preload("res://interactions/door.tscn")
const EXIT_SCENE: PackedScene = preload("res://interactions/exit.tscn")

const ARENA_RECT := Rect2(90, 300, 900, 1500)
const DIVIDER_Y := 1050.0
const DOOR_GAP_WIDTH := 220.0

const SPAWN_POSITION := Vector2(300, 650)
const PLATE_POSITION := Vector2(760, 700) # off the direct spawn->Door line, see M4 bug history.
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
