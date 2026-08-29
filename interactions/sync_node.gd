class_name SyncNode
extends Area2D

## V5.1 NEW MECHANIC (mandatory this pass — was accepted on paper, then
## deferred once already; now implemented in full): requires the CURRENT
## Player and an Echo to arrive within a forgiving deterministic tick
## window of each other. New temporal decision: WE HAVE TO ARRIVE
## TOGETHER — synchrony, not sequence.
##
## Deterministic by construction: arrival ticks are recorded from the
## authoritative tick driven via set_tick() (same register_hazard()
## mechanism as TimedLaser/Sensor/Window), never wall-clock. Actor
## distinctness is structural, not a runtime check: Player arrives via
## body_entered (PlayerBody layer, CharacterBody2D), Echo via
## area_entered (EchoSensor layer, Area2D) — the same two-signal split
## every other actor-aware trigger already uses, so the same actor kind
## can never accidentally satisfy both halves.
##
## Once resolved (is_active), it is Toggle-like — persists until the
## loop-boundary force_reset(), not an occupancy state that can flicker
## off. If one side arrives and the window expires before the other,
## that side softly releases and must arrive again.

signal activated
signal deactivated

@export var radius: float = 44.0
@export var tolerance_ticks: int = 90 # 1.5s @ 60 ticks/s — forgiving, never frame-perfect.

const RESOLVE_COLOR := Palette.SUCCESS # a resolved composition, same language as Exit.
const HALO_COLOR := Color(0.541, 0.506, 0.443)
const RESOLVE_DURATION := 0.3
const RELEASE_DURATION := 0.25

var is_active: bool = false
var _current_tick: int = 0
var _player_arrived_tick: int = -1
var _echo_arrived_tick: int = -1
var _resolve_progress: float = 0.0 # 0 idle/waiting, 1 fully resolved.
var _player_wait_t: float = -1.0 # presentation-only elapsed-since-arrived, for the depleting ring.
var _echo_wait_t: float = -1.0

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)

func _process(delta: float) -> void:
	if _player_arrived_tick >= 0 and not is_active:
		_player_wait_t += delta
	if _echo_arrived_tick >= 0 and not is_active:
		_echo_wait_t += delta
	queue_redraw()

func _on_body_entered(_body: Node2D) -> void:
	_try_arrive(true)

func _on_area_entered(_area: Area2D) -> void:
	_try_arrive(false)

func _try_arrive(is_player: bool) -> void:
	if is_active:
		return
	if is_player:
		if _player_arrived_tick >= 0:
			return # already waiting as Player; re-entering doesn't refresh the window.
		if _echo_arrived_tick >= 0 and (_current_tick - _echo_arrived_tick) <= tolerance_ticks:
			_resolve()
			return
		_player_arrived_tick = _current_tick
		_player_wait_t = 0.0
		GameAudio.play(&"sync_partial", &"player")
	else:
		if _echo_arrived_tick >= 0:
			return
		if _player_arrived_tick >= 0 and (_current_tick - _player_arrived_tick) <= tolerance_ticks:
			_resolve()
			return
		_echo_arrived_tick = _current_tick
		_echo_wait_t = 0.0
		GameAudio.play(&"sync_partial", &"echo")
	queue_redraw()

func _resolve() -> void:
	is_active = true
	if is_inside_tree() and not AppSettings.settings.reduced_motion:
		var tween := create_tween()
		tween.tween_property(self, "_resolve_progress", 1.0, RESOLVE_DURATION) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		_resolve_progress = 1.0
	GameAudio.play(&"sync_success", &"player")
	GameHaptics.pulse(&"sync_success", &"player")
	activated.emit()

## Driven once per physics tick by LevelRunner, exactly like TimedLaser/
## Sensor/Window — expiry is a pure function of tick, never a Timer.
func set_tick(tick: int) -> void:
	_current_tick = tick
	if is_active:
		return
	if _player_arrived_tick >= 0 and (tick - _player_arrived_tick) > tolerance_ticks:
		_player_arrived_tick = -1
		_player_wait_t = -1.0
		GameAudio.play(&"sync_release")
	if _echo_arrived_tick >= 0 and (tick - _echo_arrived_tick) > tolerance_ticks:
		_echo_arrived_tick = -1
		_echo_wait_t = -1.0
		GameAudio.play(&"sync_release")

## Authoritative loop-boundary reset — same contract as ToggleSwitch.force_reset().
func force_reset() -> void:
	var was_active := is_active
	is_active = false
	_player_arrived_tick = -1
	_echo_arrived_tick = -1
	_player_wait_t = -1.0
	_echo_wait_t = -1.0
	_resolve_progress = 0.0
	queue_redraw()
	if was_active:
		deactivated.emit()

func _draw() -> void:
	draw_circle(Vector2.ZERO, radius * 0.95, Palette.SURFACE.darkened(0.05))
	draw_arc(Vector2.ZERO, radius * 0.95, 0.0, TAU, 28, Color(0, 0, 0, 0.1), 1.5)
	if _resolve_progress > 0.001:
		_draw_resolved()
	_draw_half(Vector2(-radius * 0.5, 0), true, _player_arrived_tick >= 0, _player_wait_t)
	_draw_half(Vector2(radius * 0.5, 0), false, _echo_arrived_tick >= 0, _echo_wait_t)

## Two complementary receiving halves — Player's filled motif on the
## left, Echo's double-contour motif on the right (V5.1 Part 2: reuses
## the same ActorMark language the rest of the mechanic set now uses).
## Waiting shows a depleting ring counting down the tolerance window.
func _draw_half(center: Vector2, is_player_half: bool, arrived: bool, wait_t: float) -> void:
	var fade := 1.0 - _resolve_progress
	if fade <= 0.001:
		return
	var kind: ActorMark.Kind = ActorMark.Kind.PLAYER_ONLY if is_player_half else ActorMark.Kind.ECHO_ONLY
	var scale := radius * 0.32
	var emphasis: float = (1.0 if arrived else 0.4) * fade
	ActorMark.draw(self, kind, center, scale, emphasis)
	if arrived and wait_t >= 0.0:
		var remaining := clampf(1.0 - (wait_t / (float(tolerance_ticks) / 60.0)), 0.0, 1.0)
		draw_arc(center, scale * 1.6, -PI / 2.0, -PI / 2.0 + TAU * remaining, 16, Color(HALO_COLOR.r, HALO_COLOR.g, HALO_COLOR.b, 0.7 * fade), 2.0)
	else:
		draw_arc(center, scale * 1.6, 0.0, TAU, 20, Color(HALO_COLOR.r, HALO_COLOR.g, HALO_COLOR.b, 0.25 * fade), 1.5)

## Resolved: both halves snap together into one composed mark — same
## "resolved composition" language as Exit, not an energy burst.
func _draw_resolved() -> void:
	var r := radius * 0.4 * _resolve_progress
	draw_circle(Vector2.ZERO, r, Color(RESOLVE_COLOR.r, RESOLVE_COLOR.g, RESOLVE_COLOR.b, _resolve_progress))
	draw_arc(Vector2.ZERO, r + 4.0, 0.0, TAU, 24, Color(RESOLVE_COLOR.r, RESOLVE_COLOR.g, RESOLVE_COLOR.b, _resolve_progress), 2.0)
