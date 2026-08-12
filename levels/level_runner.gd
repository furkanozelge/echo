class_name LevelRunner
extends Node2D

## Generic per-level runtime: owns GameSession, Player spawn/reset, Echo
## spawn/tick-driving, HUD instancing/binding, and dev retry/restart keys.
## Concrete levels extend this and override _build_level() to construct
## their own geometry/interactables — nothing in here is level-specific.
##
## This is the smallest structure that lets several small M5 levels run
## without four unrelated codebases. It is NOT the M7 level pipeline (no
## typed level Resources, stable IDs, or editor tooling) — do not grow it
## into one prematurely.
##
## Temporary dev-only input (until hazards exist to trigger retry for real):
##   R = current-loop retry, F = full restart.

signal level_finished
signal exit_requested ## Player asked to return to level select without completing — never gameplay logic.
signal pause_requested ## V4.1: HUD's Pause icon — main.gd owns actual pause state/overlay, this is just intent.

const PLAYER_SCENE: PackedScene = preload("res://player/player.tscn")
const ECHO_SCENE: PackedScene = preload("res://timeline/echo_playback.tscn")
const UI_ROOT_SCENE: PackedScene = preload("res://ui/ui_root.tscn")

const WALL_THICKNESS := 28.0
const WALL_COLOR := Color(0.157, 0.137, 0.114) # DESIGN.md V3 boundary — bold ink, not muted stone.
const ROOM_FILL_COLOR := Color(0.988, 0.980, 0.965) # DESIGN.md V3 surface — near-white, strong contrast against ink walls.

## Set inside _build_level() overrides before this reads it.
@export var loop_duration_ticks: int = 480 # 8s @ 60 ticks/s; override per level.

var spawn_position: Vector2 = Vector2.ZERO
var echo_par: int = -1 # -1 = no par authored; set by subclasses/_build_level() before _ready() binds the HUD.
var level_id: StringName = &"" # empty = no stable id (e.g. Mechanic Lab) -> personal bests skipped.
var challenge_max_echoes: int = -1
var challenge_no_death: bool = false

var _session: GameSession
var _player: CharacterBody2D
var _echoes: Array[EchoPlayback] = []
var _hazards: Array[Node] = [] # anything tick-driven via set_tick(): TimedLaser, TimedWindowGate.
var _resettables: Array[Callable] = []
var _hud: Control

## V4.2 Phase 14: End Loop is meaningless on a level with no cooperation —
## committing an Echo that gates nothing just teaches the wrong lesson.
## Defaults true (no behavior change for any existing level); only the
## movement tutorial (l1) sets this false via LevelDefinition. See
## DataLevelRunner._build_level().
var loop_control_relevant: bool = true

func _ready() -> void:
	_session = GameSession.new()

	_build_level() # subclass hook: geometry, interactables, spawn_position, loop_duration_ticks.

	_session.loop_duration_ticks = loop_duration_ticks
	add_child(_session)
	_spawn_player()

	_session.loop_committed.connect(_on_loop_committed)
	_session.player_died.connect(_on_player_died)
	_session.loop_reset.connect(_on_loop_reset)
	_session.full_restarted.connect(_on_full_restarted)
	_session.level_completed.connect(_on_level_completed)
	_session.echo_undone.connect(_on_echo_undone)
	_session.start_level()

	var ui_root := UI_ROOT_SCENE.instantiate()
	add_child(ui_root)
	_hud = ui_root.get_node("SafeAreaRoot/HUD")
	_hud.bind_session(_session)
	_hud.set_echo_par(echo_par)
	_hud.set_challenge(challenge_max_echoes, challenge_no_death)
	_hud.set_loop_control_relevant(loop_control_relevant)
	_hud.pause_requested.connect(func() -> void: pause_requested.emit())

func _physics_process(_delta: float) -> void:
	_session.advance_tick(_player.global_position)
	for echo in _echoes:
		echo.set_tick(_session.clock.current_tick)
	for hazard in _hazards:
		hazard.set_tick(_session.clock.current_tick)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R:
			_session.retry_current_loop()
		elif event.keycode == KEY_F:
			_session.full_restart()

## Override in subclasses: build walls/interactables and set spawn_position
## (and loop_duration_ticks, if not the 8s default). _session already
## exists at this point, so interactables may connect to it directly.
func _build_level() -> void:
	pass

## Interactables that need to return to baseline at every loop boundary
## (Doors, Plates, …) register a zero-arg reset Callable here instead of
## GameSession or LevelRunner knowing about their specific types.
func register_resettable(callable: Callable) -> void:
	_resettables.append(callable)

## Hazards (and tick-driven gates like TimedWindowGate) need the same
## per-tick driving Echoes already get (their state is a pure function of
## the authoritative tick) — this is that same mechanism, generalized one
## step, not a new capability. Duck-typed: anything registered here must
## expose set_tick(tick: int).
func register_hazard(hazard: Node) -> void:
	_hazards.append(hazard)

## Read-only accessors for dev tooling (debug_timeline_inspector.gd) — kept
## intentionally narrow rather than exposing _hazards/_session directly.
func get_hazards() -> Array[Node]:
	return _hazards

func get_hazard_count() -> int:
	return _hazards.size()

func get_session() -> GameSession:
	return _session

func _on_loop_committed(_loop_index: int, recording: PackedVector2Array, was_manual: bool = false) -> void:
	_reset_world_baseline()
	var echo: EchoPlayback = ECHO_SCENE.instantiate()
	add_child(echo)
	echo.set_recording(recording, was_manual)
	_echoes.append(echo)
	_refresh_echo_age_hierarchy()
	GameAudio.play(&"loop_commit")
	GameHaptics.pulse(&"loop_commit")

## V4.3 Phase 16: newest Echo (last in _echoes) reads strongest; older
## Echoes fade toward EchoVisual.AGE_ALPHA_FLOOR, never to invisible.
## Recomputed on every add/remove since ranks shift, not just on append.
func _refresh_echo_age_hierarchy() -> void:
	var count := _echoes.size()
	if count == 0:
		return
	for i in count:
		var rank_scale: float = 1.0 if count == 1 else float(i) / float(count - 1)
		_echoes[i].set_age_alpha_scale(rank_scale)

## Fires before the Player is teleported back to baseline — this is the
## last moment _player.global_position is still the actual death spot.
func _on_player_died() -> void:
	var burst := DeathBurst.new()
	burst.global_position = _player.global_position
	add_child(burst)
	GameAudio.play(&"hazard_death")
	GameHaptics.pulse(&"hazard_death")

func _on_loop_reset() -> void:
	_reset_world_baseline()

## PHASE 5 — undo last Echo: mirrors _on_full_restarted's node cleanup but
## only frees the single most-recently-committed EchoPlayback, since
## GameSession already popped just that one recording. Remaining Echoes
## (and their nodes) are untouched.
func _on_echo_undone(_removed_loop_index: int) -> void:
	_reset_world_baseline()
	if not _echoes.is_empty():
		var last: EchoPlayback = _echoes.pop_back()
		last.queue_free()
	_refresh_echo_age_hierarchy()

func _on_full_restarted() -> void:
	_reset_world_baseline()
	for echo in _echoes:
		echo.queue_free()
	_echoes.clear()

func _on_level_completed() -> void:
	_player.set_input_enabled(false)
	var visual: Node = _player.get_node_or_null("PlayerVisual")
	if visual and visual.has_method("settle"):
		visual.settle()
	GameAudio.play(&"level_complete")
	GameHaptics.pulse(&"level_complete")
	if level_id != &"":
		var bests := PersonalBests.load_or_default()
		var echo_count := _session.committed_recordings.size()
		var previous_best := bests.get_best(level_id)
		var is_new_best := bests.record_attempt(level_id, echo_count)
		_hud.show_personal_best(previous_best, is_new_best)
	level_finished.emit()

func _reset_world_baseline() -> void:
	_player.global_position = spawn_position
	_player.velocity = Vector2.ZERO
	for r in _resettables:
		r.call()

func _spawn_player() -> void:
	_player = PLAYER_SCENE.instantiate()
	_player.global_position = spawn_position
	add_child(_player)

## V6 systemic reconstruction (Phase 15/16 "world occupancy" and
## "negative space composed, not accidental"): previously there was no
## camera at all — the board rendered at native 1:1 scale regardless of
## how small it was relative to the viewport, which is the root cause of
## "tiny objects floating in a giant blank rectangle." This computes a
## CONTAIN fit (zoom to the tightest ratio that still shows the whole
## `bounds` rect with `margin` px of breathing room) and centers on it.
## Pure camera/framing — no topology, no collision, no level geometry
## changes; explicitly permitted by this pass's own brief.
## `top_margin` reserves extra space for the fixed HUD bar (loop label +
## pause icon) at real screen scale — a uniform margin left tall levels'
## top wall crowding directly under the HUD text once actually verified
## against a real screenshot (a v3_l12-scale board), not just the
## smaller canonical scene.
func _frame_camera(bounds: Rect2, margin: float = 56.0, top_margin: float = 130.0) -> void:
	var viewport_size := get_viewport_rect().size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return
	var target_size := bounds.size + Vector2(margin * 2.0, top_margin + margin)
	var zoom_ratio := maxf(target_size.x / viewport_size.x, target_size.y / viewport_size.y)
	zoom_ratio = maxf(zoom_ratio, 0.001)
	# Bias the camera center downward by half the extra top margin (in
	# WORLD units, i.e. scaled by zoom) so that margin actually lands at
	# the top of the frame instead of splitting evenly top/bottom.
	var extra_top_world := (top_margin - margin) * 0.5 * zoom_ratio
	var camera := Camera2D.new()
	camera.zoom = Vector2.ONE * zoom_ratio
	camera.position = bounds.get_center() + Vector2(0, extra_top_world)
	camera.enabled = true
	add_child(camera)
	camera.make_current()

func _add_wall(rect: Rect2) -> StaticBody2D:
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

	# V6 systemic reconstruction: presentation no longer just fills the
	# collision rect flat — see presentation/wall_visual.gd. The
	# collision shape above is completely untouched by this.
	var visual := Node2D.new()
	visual.set_script(preload("res://presentation/wall_visual.gd"))
	visual.rect_size = rect.size
	body.add_child(visual)
	return body

## Fills the room's interior with the secondary-background tone so the
## playable area reads as a defined room rather than blending into the
## void beyond the walls — pure presentation, added before the walls/
## interactables that follow so it always renders behind them.
func _add_room_fill(room_rect: Rect2) -> void:
	var fill := Polygon2D.new()
	fill.color = ROOM_FILL_COLOR
	fill.polygon = PackedVector2Array([
		room_rect.position,
		Vector2(room_rect.end.x, room_rect.position.y),
		room_rect.end,
		Vector2(room_rect.position.x, room_rect.end.y),
	])
	add_child(fill)

## Convenience for simple single-room levels (L1-L3): interior fill + four
## perimeter walls.
func _add_room_walls(room_rect: Rect2) -> void:
	_add_room_fill(room_rect)
	var r := room_rect
	_add_wall(Rect2(r.position.x - WALL_THICKNESS, r.position.y - WALL_THICKNESS, r.size.x + WALL_THICKNESS * 2.0, WALL_THICKNESS)) # top
	_add_wall(Rect2(r.position.x - WALL_THICKNESS, r.end.y, r.size.x + WALL_THICKNESS * 2.0, WALL_THICKNESS)) # bottom
	_add_wall(Rect2(r.position.x - WALL_THICKNESS, r.position.y, WALL_THICKNESS, r.size.y)) # left
	_add_wall(Rect2(r.end.x, r.position.y, WALL_THICKNESS, r.size.y)) # right
	_add_board_frame(r)

## V6 pass 2: a single rounded, soft-shadowed frame drawn on top of the
## four flat wall rectangles above — purely visual (no collision, no
## effect on the physics rects those were built from), see
## presentation/board_frame.gd. Added last so it draws over their sharp
## corners.
func _add_board_frame(room_rect: Rect2) -> void:
	var frame := Node2D.new()
	frame.set_script(preload("res://presentation/board_frame.gd"))
	frame.inner_rect = room_rect
	frame.thickness = WALL_THICKNESS
	add_child(frame)
