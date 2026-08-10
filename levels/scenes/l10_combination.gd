extends LevelRunner

## L10 — Combination. The new idea: "I prepare the right past action, then
## execute the current route at the right time." Not a new mechanic — a
## synthesis of L4 (Plate/Door cooperation) and L9 (deterministic hazard)
## back to back in one level.
##
## Design reasoning (GAME.md):
## 1. New temporal idea: the two lessons don't just coexist, they chain —
##    the Echo's job (holding the Plate) has to be done BEFORE the
##    Player's own job (reading the laser and crossing it), and getting
##    the first one wrong means never even reaching the second test.
## 2. What a failure teaches: the two failure modes are spatially
##    distinguishable, not just logically distinguishable. Stuck at the
##    (still closed) Door in Room A means "my Echo isn't holding the
##    Plate" — the Player never even sees the laser. Retried in Room B
##    near the laser means "I crossed it at the wrong time" — the Door
##    problem is already solved by definition, since they're past it.
## 3. Simplest version: reuse L4's exact Plate/Door geometry (already
##    proven to avoid the M4 self-triggering oscillation bug) for Room A,
##    and L9's exact laser behavior for Room B, joined by the same
##    divider+gap pattern already used four times. No new geometry ideas,
##    only composition.
##
## One Echo only: the Plate is the only thing requiring a past self: the
## laser is timed against the live Player's own present-tick arrival, not
## against anything an Echo needs to do.
##
## Shortcut check: with zero Echoes the Door never opens (Plate never
## held) and Room B — laser included — is unreachable, so nothing about
## the laser can be shortcut around; the Plate/Door requirement is
## structurally identical to L4's already-proven one.

const PLATE_SCENE: PackedScene = preload("res://interactions/pressure_plate.tscn")
const DOOR_SCENE: PackedScene = preload("res://interactions/door.tscn")
const LASER_SCENE: PackedScene = preload("res://hazards/timed_laser.tscn")
const EXIT_SCENE: PackedScene = preload("res://interactions/exit.tscn")

const ARENA_RECT := Rect2(90, 300, 900, 1500)
const DIVIDER_Y := 1050.0
const DOOR_GAP_WIDTH := 220.0

const SPAWN_POSITION := Vector2(300, 650) # Room A — same as L4.
const PLATE_POSITION := Vector2(760, 700) # Room A — off the direct spawn->Door line, same as L4.
const LASER_POSITION := Vector2(540, 1400) # Room B — spans the full width, same pattern as L9.
const EXIT_POSITION := Vector2(540, 1700) # Room B, beyond the laser.

var _door: Door
var _plate: PressurePlate

func _build_level() -> void:
	loop_duration_ticks = 600 # 10s — two full 5s laser cycles per loop, comfortable planning room.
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

	var laser: TimedLaser = LASER_SCENE.instantiate()
	laser.position = LASER_POSITION
	laser.beam_length = ARENA_RECT.size.x
	laser.player_killed.connect(_session.retry_current_loop)
	add_child(laser)
	register_hazard(laser)
	# No register_resettable() for the laser: stateless, derives phase
	# fresh from tick 0 every reset (see hazards/timed_laser.gd).

	var exit_node: Exit = EXIT_SCENE.instantiate()
	exit_node.position = EXIT_POSITION
	exit_node.player_reached.connect(_session.complete_level)
	add_child(exit_node)
