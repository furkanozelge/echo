extends LevelRunner

## L7 — Simultaneous Intentions. The new idea: "I need to plan what my past
## self will be doing while I am doing something else."
##
## Design reasoning (GAME.md):
## 1. New temporal idea: the Door now needs TWO conditions true AT ONCE —
##    Plate1 (the Echo's job: reached only via a side detour, like L5/L6)
##    AND Plate2 (the current Player's own job: a wide plate covering the
##    approach to the Door, satisfied automatically by walking toward it).
##    Neither alone opens the Door. The Player must plan their past self's
##    schedule (when the Echo holds Plate1) to overlap with their own
##    present moment (arriving at the Door, which is when Plate2 is
##    naturally satisfied) — genuinely simultaneous, not sequential.
## 2. What a failure teaches: both Plates are visible with the same
##    active/inactive feedback used everywhere else. If the Door stays
##    shut, the Player can see which Plate (or both) wasn't lit at that
##    moment — no hidden AND rule, just two readable indicators.
## 3. Simplest version: reuse Door + PressurePlate exactly as-is; the AND
##    condition is a few lines of level-local glue (track two bools,
##    update Door on either Plate's activated/deactivated), not a new
##    interactable type. One Echo only — Plate1's requirement is
##    satisfiable by a single committed loop, same as L4/L5.

const PLATE_SCENE: PackedScene = preload("res://interactions/pressure_plate.tscn")
const DOOR_SCENE: PackedScene = preload("res://interactions/door.tscn")
const EXIT_SCENE: PackedScene = preload("res://interactions/exit.tscn")

const ARENA_RECT := Rect2(90, 300, 900, 1500)
const DIVIDER_Y := 1050.0
const DOOR_GAP_WIDTH := 220.0

const SPAWN_POSITION := Vector2(300, 500)
const PLATE1_POSITION := Vector2(700, 500) # off the direct spawn->Door line; the Echo's job.
const PLATE2_POSITION := Vector2(540, 1000) # covers the Door approach; the live Player's own job.
const PLATE2_RADIUS := 100.0
const EXIT_POSITION := Vector2(540, 1500)

var _door: Door
var _plate1_active: bool = false
var _plate2_active: bool = false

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

	var plate1: PressurePlate = PLATE_SCENE.instantiate()
	plate1.position = PLATE1_POSITION
	plate1.activated.connect(func() -> void: _plate1_active = true; _update_door())
	plate1.deactivated.connect(func() -> void: _plate1_active = false; _update_door())
	add_child(plate1)
	register_resettable(plate1.force_reset)
	register_resettable(func() -> void: _plate1_active = false)

	var plate2: PressurePlate = PLATE_SCENE.instantiate()
	plate2.position = PLATE2_POSITION
	plate2.radius = PLATE2_RADIUS # visual only; collision shape set explicitly below.
	var plate2_shape := CircleShape2D.new() # fresh, independent shape — do not mutate the shared .tscn one.
	plate2_shape.radius = PLATE2_RADIUS
	plate2.get_node("CollisionShape2D").shape = plate2_shape
	plate2.activated.connect(func() -> void: _plate2_active = true; _update_door())
	plate2.deactivated.connect(func() -> void: _plate2_active = false; _update_door())
	add_child(plate2)
	register_resettable(plate2.force_reset)
	register_resettable(func() -> void: _plate2_active = false)

	var exit_node: Exit = EXIT_SCENE.instantiate()
	exit_node.position = EXIT_POSITION
	exit_node.player_reached.connect(_session.complete_level)
	add_child(exit_node)

func _update_door() -> void:
	_door.set_open(_plate1_active and _plate2_active)
