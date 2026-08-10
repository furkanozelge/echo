extends Node2D

## M1-M4 feel-testing scaffolding only: a two-room arena split by a
## Plate-gated Door, spawned Player, GameSession, and EchoPlayback nodes.
## Not a real level — will be replaced by data-driven levels in M7.
##
## Puzzle: the Player's Loop 1 route to the Plate becomes an Echo that can
## hold the Plate down in Loop 2, opening the Door long enough to reach Exit.
## The Plate sits immediately next to the Door on purpose — the causal link
## (stand here, that opens) should be readable from proximity alone.
##
## Temporary dev-only input (no hazards exist yet to trigger retry for real):
##   R = current-loop retry, F = full restart.

const PLAYER_SCENE: PackedScene = preload("res://player/player.tscn")
const ECHO_SCENE: PackedScene = preload("res://timeline/echo_playback.tscn")
const PLATE_SCENE: PackedScene = preload("res://interactions/pressure_plate.tscn")
const DOOR_SCENE: PackedScene = preload("res://interactions/door.tscn")
const EXIT_SCENE: PackedScene = preload("res://interactions/exit.tscn")

const ARENA_RECT := Rect2(90, 300, 900, 1500)
const WALL_THICKNESS := 40.0
const WALL_COLOR := Color(0.149, 0.196, 0.282)

const DIVIDER_Y := 1050.0
const DOOR_GAP_WIDTH := 220.0

const SPAWN_POSITION := Vector2(300, 650)
# Plate sits to the SIDE of the door's approach line (x=540), not on it.
# A Plate directly on the travel path caused the live Player's own body to
# activate it, walk off it, and slam the Door shut while still inside the
# Door's collision shape — the physics server then treats the newly
# re-enabled shape as fresh penetration and shoves the Player back out,
# producing an infinite open/shove-back stutter at the threshold. Keeping
# the Plate off the direct route means only a deliberate visit
# (Player in Loop 1, Echo in Loop 2+) ever triggers it.
const PLATE_POSITION := Vector2(760, 700)
const EXIT_POSITION := Vector2(540, 1500)

var _session: GameSession
var _player: CharacterBody2D
var _echoes: Array[EchoPlayback] = []
var _door: Door
var _plate: PressurePlate

func _ready() -> void:
	_session = GameSession.new()
	# Shorter than the 12s default: less idle-wander time between tagging the
	# Plate and the loop ending, so the Echo is more likely to still be near
	# the Plate/Door when the current Player arrives next loop. Still within
	# GAME.md's 5-12s range — a tuning value, not a new mechanic.
	_session.loop_duration_ticks = 480 # 8s @ 60 ticks/s.
	add_child(_session)

	_build_arena_walls()
	_build_puzzle()
	_spawn_player()

	_session.loop_committed.connect(_on_loop_committed)
	_session.loop_reset.connect(_on_loop_reset)
	_session.full_restarted.connect(_on_full_restarted)
	_session.level_completed.connect(_on_level_completed)
	_session.start_level()

	$UIRoot/SafeAreaRoot/HUD.bind_session(_session)

func _physics_process(_delta: float) -> void:
	_session.advance_tick(_player.global_position)
	for echo in _echoes:
		echo.set_tick(_session.clock.current_tick)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R:
			_session.retry_current_loop()
		elif event.keycode == KEY_F:
			_session.full_restart()

func _on_loop_committed(_loop_index: int, recording: PackedVector2Array) -> void:
	_reset_world_baseline()
	var echo: EchoPlayback = ECHO_SCENE.instantiate()
	add_child(echo)
	echo.set_recording(recording)
	_echoes.append(echo)

func _on_loop_reset() -> void:
	_reset_world_baseline()

func _on_full_restarted() -> void:
	_reset_world_baseline()
	for echo in _echoes:
		echo.queue_free()
	_echoes.clear()

func _on_level_completed() -> void:
	_player.set_input_enabled(false)

## GAME.md reset contract: "At loop start: Player resets; plates
## reset/recompute; doors reset/recompute..." — every loop boundary
## (commit, retry, or full restart) re-baselines the whole world, not just
## the Player. Explicit here rather than relying on exit signals landing at
## the right moment (e.g. a freed Echo not reliably firing area_exited).
func _reset_world_baseline() -> void:
	_player.global_position = SPAWN_POSITION
	_player.velocity = Vector2.ZERO
	_door.set_open(false)
	_plate.force_reset()

func _spawn_player() -> void:
	_player = PLAYER_SCENE.instantiate()
	_player.global_position = SPAWN_POSITION
	add_child(_player)

func _build_puzzle() -> void:
	var gap_left := ARENA_RECT.get_center().x - DOOR_GAP_WIDTH / 2.0
	var gap_right := ARENA_RECT.get_center().x + DOOR_GAP_WIDTH / 2.0
	var divider_top := DIVIDER_Y - WALL_THICKNESS / 2.0

	_add_wall(Rect2(ARENA_RECT.position.x, divider_top, gap_left - ARENA_RECT.position.x, WALL_THICKNESS))
	_add_wall(Rect2(gap_right, divider_top, ARENA_RECT.end.x - gap_right, WALL_THICKNESS))

	_door = DOOR_SCENE.instantiate()
	_door.size = Vector2(DOOR_GAP_WIDTH, WALL_THICKNESS)
	_door.position = Vector2(ARENA_RECT.get_center().x, DIVIDER_Y)
	add_child(_door)

	_plate = PLATE_SCENE.instantiate()
	_plate.position = PLATE_POSITION
	_plate.activated.connect(func() -> void: _door.set_open(true))
	_plate.deactivated.connect(func() -> void: _door.set_open(false))
	add_child(_plate)

	var exit_node: Exit = EXIT_SCENE.instantiate()
	exit_node.position = EXIT_POSITION
	exit_node.player_reached.connect(_session.complete_level)
	add_child(exit_node)

func _build_arena_walls() -> void:
	var r := ARENA_RECT
	_add_wall(Rect2(r.position.x - WALL_THICKNESS, r.position.y - WALL_THICKNESS, r.size.x + WALL_THICKNESS * 2.0, WALL_THICKNESS)) # top
	_add_wall(Rect2(r.position.x - WALL_THICKNESS, r.end.y, r.size.x + WALL_THICKNESS * 2.0, WALL_THICKNESS)) # bottom
	_add_wall(Rect2(r.position.x - WALL_THICKNESS, r.position.y, WALL_THICKNESS, r.size.y)) # left
	_add_wall(Rect2(r.end.x, r.position.y, WALL_THICKNESS, r.size.y)) # right

func _add_wall(rect: Rect2) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1 # World
	body.collision_mask = 0
	body.position = rect.get_center()
	add_child(body)

	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var collision := CollisionShape2D.new()
	collision.shape = shape
	body.add_child(collision)

	var visual := Polygon2D.new()
	visual.color = WALL_COLOR
	var half := rect.size / 2.0
	visual.polygon = PackedVector2Array([
		Vector2(-half.x, -half.y),
		Vector2(half.x, -half.y),
		Vector2(half.x, half.y),
		Vector2(-half.x, half.y),
	])
	body.add_child(visual)
