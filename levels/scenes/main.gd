extends Node2D

## M1/M2/M3 feel-testing scaffolding only: a bounded arena, spawned Player,
## a GameSession driving loop/retry/restart, and EchoPlayback nodes for
## committed recordings. Not a real level — will be replaced by data-driven
## levels in M7.
##
## Temporary dev-only input (no hazards exist yet to trigger retry for real):
##   R = current-loop retry, F = full restart.

const PLAYER_SCENE: PackedScene = preload("res://player/player.tscn")
const ECHO_SCENE: PackedScene = preload("res://timeline/echo_playback.tscn")

const ARENA_RECT := Rect2(90, 300, 900, 1500)
const WALL_THICKNESS := 40.0
const WALL_COLOR := Color(0.16, 0.18, 0.22)

var _session: GameSession
var _player: CharacterBody2D
var _echoes: Array[EchoPlayback] = []

func _ready() -> void:
	_build_arena_walls()
	_spawn_player()

	_session = GameSession.new()
	add_child(_session)
	_session.loop_committed.connect(_on_loop_committed)
	_session.loop_reset.connect(_reset_player_to_spawn)
	_session.full_restarted.connect(_on_full_restarted)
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
	_reset_player_to_spawn()
	var echo: EchoPlayback = ECHO_SCENE.instantiate()
	add_child(echo)
	echo.set_recording(recording)
	_echoes.append(echo)

func _on_full_restarted() -> void:
	_reset_player_to_spawn()
	for echo in _echoes:
		echo.queue_free()
	_echoes.clear()

func _reset_player_to_spawn() -> void:
	_player.global_position = ARENA_RECT.get_center()
	_player.velocity = Vector2.ZERO

func _spawn_player() -> void:
	_player = PLAYER_SCENE.instantiate()
	_player.global_position = ARENA_RECT.get_center()
	add_child(_player)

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
