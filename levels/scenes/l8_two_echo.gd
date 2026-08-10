extends LevelRunner

## L8 — First 2-Echo Concept. The new idea: "I can build a plan across
## multiple loops. One past self does job A, another does job B, while my
## current self uses the result."
##
## Design reasoning (GAME.md):
## 1. New temporal idea: for the first time, a single committed Echo is
##    structurally not enough — two separately-committed Echoes must be
##    concurrently active, each doing a job the current Player cannot do
##    at the same time as the other or as traversal.
## 2. What a failure teaches: with zero or one Echo, the Player can watch
##    the Door and see that at most one Plate is ever lit at once — a
##    direct, visible "I'm missing a second helper" signal, not a hidden
##    rule.
## 3. Simplest version: two Plates, spatially separated from each other
##    AND from the Door, gating one Door with an AND condition (same small
##    level-local glue as L7 — two bools + _update_door()). No new
##    mechanic, no artificial loop_index lock: the requirement falls out
##    of geometry alone (see shortcut analysis below).
##
## Intended solution:
##   Loop 1: spawn -> Plate A, hold for the rest of the loop.
##   Loop 2: Echo 1 replays (holds Plate A). Player: spawn -> Plate B, hold.
##   Loop 3: Echo 1 holds Plate A, Echo 2 holds Plate B (both committed
##           recordings replay the same "walk there, then hold" shape, so
##           they settle into position at the same relative tick and stay).
##           Player walks spawn -> Door directly and crosses to Exit.
##
## Shortcut analysis (why a single Echo, or zero, cannot substitute):
## 1. Zero Echoes: the live Player is one body. Door needs BOTH Plates
##    active simultaneously; a lone body can occupy only one location at a
##    time, and neither Plate overlaps the Door itself (unlike L7's
##    Plate2), so standing on either Plate never opens a path anywhere.
##    Impossible by construction.
## 2. One Echo + Player: the Echo holds (at most) one Plate. For the Door
##    to open, the Player would have to occupy the OTHER Plate — but then
##    they are not at the Door, and leaving that Plate to walk to the
##    Door immediately drops the AND condition (deferred one physics
##    step) before they can travel the real distance from either Plate to
##    the Door (~70 ticks at normal speed) to reach it. Insufficient.
## 3. Can one Echo's single trajectory satisfy both Plates "at the
##    necessary moment"? No: a trajectory is one position per tick. Plate
##    A and Plate B are ~680px apart (each Plate's 40px radius, huge
##    margin) — no single tick can overlap both. Structurally impossible,
##    not just discouraged.
## 4. Can the Player leave a Plate and still cross before the Door
##    closes? Both Plate->Door distances (~488px, ~70 ticks) exceed the
##    Door's ~1-physics-step reaction to deactivation — no.
## 5. Reset/collision timing shortcut? Uses the exact same
##    register_resettable + deferred-toggle pattern already proven safe
##    in L4/L5/L7 — no new timing surface introduced.
## 6. Is the 3-loop solution legible once understood? Both Plates give the
##    same active/inactive feedback used everywhere else; the Door's
##    open/closed state is the same causal readout. Discoverability itself
##    is a human-comprehension question (M4's pending gate covers that
##    class of question), not something this pass claims to prove.

const PLATE_SCENE: PackedScene = preload("res://interactions/pressure_plate.tscn")
const DOOR_SCENE: PackedScene = preload("res://interactions/door.tscn")
const EXIT_SCENE: PackedScene = preload("res://interactions/exit.tscn")

const ARENA_RECT := Rect2(90, 300, 900, 1500)
const DIVIDER_Y := 1050.0
const DOOR_GAP_WIDTH := 220.0

const SPAWN_POSITION := Vector2(540, 450)
const PLATE_A_POSITION := Vector2(200, 700) # left; far from the Door and from Plate B.
const PLATE_B_POSITION := Vector2(880, 700) # right; symmetric with Plate A.
const EXIT_POSITION := Vector2(540, 1500)

var _door: Door
var _plate_a_active: bool = false
var _plate_b_active: bool = false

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

	var plate_a: PressurePlate = PLATE_SCENE.instantiate()
	plate_a.position = PLATE_A_POSITION
	plate_a.activated.connect(func() -> void: _plate_a_active = true; _update_door())
	plate_a.deactivated.connect(func() -> void: _plate_a_active = false; _update_door())
	add_child(plate_a)
	register_resettable(plate_a.force_reset)
	register_resettable(func() -> void: _plate_a_active = false)

	var plate_b: PressurePlate = PLATE_SCENE.instantiate()
	plate_b.position = PLATE_B_POSITION
	plate_b.activated.connect(func() -> void: _plate_b_active = true; _update_door())
	plate_b.deactivated.connect(func() -> void: _plate_b_active = false; _update_door())
	add_child(plate_b)
	register_resettable(plate_b.force_reset)
	register_resettable(func() -> void: _plate_b_active = false)

	var exit_node: Exit = EXIT_SCENE.instantiate()
	exit_node.position = EXIT_POSITION
	exit_node.player_reached.connect(_session.complete_level)
	add_child(exit_node)

func _update_door() -> void:
	_door.set_open(_plate_a_active and _plate_b_active)
