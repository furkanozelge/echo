class_name TimedWindowGate
extends Node2D

## PULSE SWITCH (Campaign v2's second new primitive): touching the pad
## opens the gate for a fixed deterministic number of ticks, then it
## auto-closes regardless of occupancy. New temporal decision:
## OPPORTUNITY WINDOW — an Echo creates a window the live Player must
## arrive within, generously (a few seconds), never frame-perfect.
##
## Entirely tick-driven, same pattern as TimedLaser: state is a pure
## function of the authoritative tick the trigger fired on plus
## `window_ticks`, never wall-clock — so replay from a committed
## recording stays exact. Driven by LevelRunner's existing
## register_hazard()/set_tick() mechanism (it needs the same per-tick
## driving Echoes and TimedLaser already get).

signal window_opened
signal window_closed

@export var pad_position: Vector2 = Vector2(-160, 0)
@export var pad_radius: float = 26.0
@export var gate_size: Vector2 = Vector2(200, 40)
@export var window_ticks: int = 240 # 4s @ 60 ticks/s — generous, not frame-perfect.

const PAD_COLOR := Color(0.196, 0.42, 0.63) # same cobalt family as ToggleSwitch — same "flip-family" verb.
const PAD_INACTIVE_COLOR := Color(0.541, 0.506, 0.443)
const GATE_CLOSED_COLOR := Color(0.612, 0.494, 0.325)
const GATE_EDGE_COLOR := Color(0.851, 0.557, 0.298)
const SLIDE_DURATION := 0.2

@onready var _pad: Area2D = $Pad
@onready var _gate_collision: CollisionShape2D = $GateBody/CollisionShape2D

var _current_tick: int = 0
var _window_end_tick: int = -1 # -1 = never triggered yet this loop.
var is_open: bool = false
var _open_amount: float = 0.0 # 0 closed .. 1 fully retracted, mirrors Door's presentation.

func _ready() -> void:
	var shape := RectangleShape2D.new()
	shape.size = gate_size
	_gate_collision.shape = shape
	_pad.position = pad_position
	var pad_shape := CircleShape2D.new()
	pad_shape.radius = pad_radius
	_pad.get_node("CollisionShape2D").shape = pad_shape
	_pad.body_entered.connect(_on_pad_triggered)
	_pad.area_entered.connect(_on_pad_triggered)

func _process(_delta: float) -> void:
	queue_redraw()

func _on_pad_triggered(_who: Node) -> void:
	_window_end_tick = _current_tick + window_ticks
	_apply_open_state(true)

## Driven once per physics tick by LevelRunner, exactly like TimedLaser —
## the window's open/closed state is a pure function of this.
func set_tick(tick: int) -> void:
	_current_tick = tick
	var should_be_open := _window_end_tick >= 0 and tick < _window_end_tick
	if should_be_open != is_open:
		_apply_open_state(should_be_open)

## Authoritative loop-boundary reset: no trigger has fired yet this loop.
func force_reset() -> void:
	_window_end_tick = -1
	_apply_open_state(false)

func _apply_open_state(open: bool) -> void:
	is_open = open
	_gate_collision.set_deferred("disabled", is_open)
	if is_inside_tree():
		var tween := create_tween()
		tween.tween_property(self, "_open_amount", 1.0 if is_open else 0.0, SLIDE_DURATION) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		_open_amount = 1.0 if is_open else 0.0
	GameAudio.play(&"window_open" if open else &"window_close")
	if open:
		window_opened.emit()
	else:
		window_closed.emit()

func _draw() -> void:
	_draw_gate()
	_draw_pad()

func _draw_gate() -> void:
	var half := gate_size / 2.0
	var panel_w := half.x
	var slide := _open_amount * (panel_w + 16.0)
	_draw_panel(Vector2(-half.x - slide, -half.y), Vector2(panel_w, gate_size.y))
	_draw_panel(Vector2(slide, -half.y), Vector2(panel_w, gate_size.y))
	if is_open:
		_draw_countdown_segments(half)

## V5 Part K: the remaining-time cue previously lived only on the distant
## pad — the Player crossing the actual passage had no state cue AT the
## passage itself. Four segments above the gate collapse left-to-right as
## the window expires; no numeric timer, pure geometry, readable at a
## glance from where it actually matters.
func _draw_countdown_segments(half: Vector2) -> void:
	var remaining := clampf(float(_window_end_tick - _current_tick) / float(maxi(window_ticks, 1)), 0.0, 1.0)
	var segments := 4
	var lit := int(ceil(remaining * segments))
	var seg_w := 14.0
	var gap := 6.0
	var total_w := segments * seg_w + (segments - 1) * gap
	var start_x := -total_w / 2.0
	var y := -half.y - 12.0
	for i in segments:
		var x := start_x + i * (seg_w + gap)
		var lit_this := i < lit
		var c := Color(PAD_COLOR.r, PAD_COLOR.g, PAD_COLOR.b, 0.85) if lit_this \
			else Color(PAD_INACTIVE_COLOR.r, PAD_INACTIVE_COLOR.g, PAD_INACTIVE_COLOR.b, 0.3)
		draw_rect(Rect2(Vector2(x, y - 2.5), Vector2(seg_w, 5.0)), c)

func _draw_panel(top_left: Vector2, panel_size: Vector2) -> void:
	if panel_size.x <= 0.5:
		return
	draw_rect(Rect2(top_left, panel_size), GATE_CLOSED_COLOR)
	var leading_x := top_left.x if top_left.x < 0.0 else top_left.x + panel_size.x
	draw_line(Vector2(leading_x, top_left.y), Vector2(leading_x, top_left.y + panel_size.y), GATE_EDGE_COLOR, 2.0)

func _draw_pad() -> void:
	var color := PAD_COLOR if is_open else PAD_INACTIVE_COLOR
	var p := pad_position
	# Diamond silhouette — visually distinct from Plate's circle and
	# Toggle's bar, its own "pulse" identity in the same accent family.
	var r := pad_radius
	var pts := PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)])
	if is_open:
		draw_colored_polygon(pts, Color(color.r, color.g, color.b, 0.85))
		# Charge/expire indicator: remaining-window arc, CHARGE -> OPEN -> EXPIRE made visible.
		var remaining := clampf(float(_window_end_tick - _current_tick) / float(maxi(window_ticks, 1)), 0.0, 1.0)
		draw_arc(p, r + 10.0, 0.0, TAU * remaining, 24, color, 3.0)
	else:
		draw_polyline(pts + PackedVector2Array([pts[0]]), color, 2.5, true)
