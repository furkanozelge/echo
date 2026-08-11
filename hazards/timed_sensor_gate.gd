class_name TimedSensorGate
extends Node2D

## SENSOR (event-time primitive): crossing the sensor schedules the gate to
## open `delay_ticks` after the crossing tick, stay open for `open_ticks`,
## then auto-close — regardless of whether anyone is still near it. New
## temporal decision: EVENT TIME. Unlike PressurePlate (occupancy) or
## ToggleSwitch (persistent state on contact), the gate's own reaction is
## detached in time from the trigger — a past self must cross EARLY ENOUGH
## that the delayed window lines up with when the live Player actually
## needs it open. Unlike TimedWindowGate (window starts immediately on
## touch), the delay is the whole point here.
##
## Entirely tick-driven, same pattern as TimedWindowGate/TimedLaser: state
## is a pure function of the tick the sensor fired on plus delay/open
## ticks, never wall-clock, so replay from a committed recording stays
## exact. One-shot per loop, like ToggleSwitch — re-crossing before the
## window opens does not reschedule it earlier or later.

signal triggered(tick: int)
signal gate_opened
signal gate_closed

enum ActorFilter { ANY, PLAYER_ONLY, ECHO_ONLY }

@export var sensor_offset: Vector2 = Vector2(-160, 0)
@export var sensor_radius: float = 26.0
@export var gate_size: Vector2 = Vector2(200, 40)
@export var delay_ticks: int = 120 # 2s @ 60 ticks/s — long enough to plan around, not frame-perfect.
@export var open_ticks: int = 180 # 3s — generous arrival window.
@export var actor_filter: ActorFilter = ActorFilter.ANY

const SENSOR_COLOR := Color(0.196, 0.42, 0.63) # cobalt — same "event" family as Toggle/Window.
const SENSOR_INACTIVE_COLOR := Color(0.541, 0.506, 0.443)
const GATE_CLOSED_COLOR := Color(0.612, 0.494, 0.325)
const GATE_EDGE_COLOR := Color(0.851, 0.557, 0.298)
const SLIDE_DURATION := 0.2
const PULSE_DURATION := 0.5 # one-shot expanding ring on crossing — event feedback, not steady glow.

@onready var _sensor: Area2D = $Sensor
@onready var _gate_collision: CollisionShape2D = $GateBody/CollisionShape2D

var _current_tick: int = 0
var _trigger_tick: int = -1 # -1 = not crossed yet this loop.
var is_open: bool = false
var _open_amount: float = 0.0
var _pulse_t: float = -1.0 # -1 idle; counts up from 0 on a fresh crossing.
var _rejection_t: float = -1.0 # -1 idle; counts up from 0 on a wrong-actor crossing (V5 Phase 7).
const REJECTION_DURATION := 0.2

func _ready() -> void:
	_sensor.position = sensor_offset
	var shape := CircleShape2D.new()
	shape.radius = sensor_radius
	_sensor.get_node("CollisionShape2D").shape = shape
	var gate_shape := RectangleShape2D.new()
	gate_shape.size = gate_size
	_gate_collision.shape = gate_shape
	_sensor.body_entered.connect(_on_crossed)
	_sensor.area_entered.connect(_on_crossed)

func _process(delta: float) -> void:
	if _pulse_t >= 0.0:
		_pulse_t += delta
		if _pulse_t > PULSE_DURATION:
			_pulse_t = -1.0
	if _rejection_t >= 0.0:
		_rejection_t += delta
		if _rejection_t > REJECTION_DURATION:
			_rejection_t = -1.0
	queue_redraw()

## V5 Phase 7: same "not the right actor" language as PressurePlate — a
## quiet blocked sound, no crossing registered, no haptic (source is
## whichever actor was refused, so the rejection itself still respects
## the Echo-never-haptics rule via GameHaptics, though this event has no
## haptic tier defined at all — a crossing miss is even lower-stakes than
## a plate press).
func _play_rejection(source: StringName) -> void:
	_rejection_t = 0.0
	GameAudio.play(&"blocked", source)

func _on_crossed(who: Node) -> void:
	if actor_filter == ActorFilter.PLAYER_ONLY and not (who is CharacterBody2D):
		_play_rejection(&"echo")
		return
	if actor_filter == ActorFilter.ECHO_ONLY and who is CharacterBody2D:
		_play_rejection(&"player")
		return
	if _trigger_tick >= 0:
		return # one-shot per loop.
	_trigger_tick = _current_tick
	_pulse_t = 0.0
	var source: StringName = &"player" if who is CharacterBody2D else &"echo"
	GameAudio.play(&"sensor_triggered", source)
	triggered.emit(_trigger_tick)

## Driven once per physics tick by LevelRunner, exactly like TimedWindowGate.
func set_tick(tick: int) -> void:
	_current_tick = tick
	var should_be_open := false
	if _trigger_tick >= 0:
		var open_start := _trigger_tick + delay_ticks
		var open_end := open_start + open_ticks
		should_be_open = tick >= open_start and tick < open_end
	if should_be_open != is_open:
		_apply_open_state(should_be_open)

## Authoritative loop-boundary reset: no crossing has happened yet this loop.
func force_reset() -> void:
	_trigger_tick = -1
	_pulse_t = -1.0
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
	if open:
		gate_opened.emit()
	else:
		gate_closed.emit()

func _draw() -> void:
	_draw_gate()
	_draw_sensor()

func _draw_gate() -> void:
	var half := gate_size / 2.0
	var panel_w := half.x
	var slide := _open_amount * (panel_w + 16.0)
	_draw_panel(Vector2(-half.x - slide, -half.y), Vector2(panel_w, gate_size.y))
	_draw_panel(Vector2(slide, -half.y), Vector2(panel_w, gate_size.y))

func _draw_panel(top_left: Vector2, panel_size: Vector2) -> void:
	if panel_size.x <= 0.5:
		return
	draw_rect(Rect2(top_left, panel_size), GATE_CLOSED_COLOR)
	var leading_x := top_left.x if top_left.x < 0.0 else top_left.x + panel_size.x
	draw_line(Vector2(leading_x, top_left.y), Vector2(leading_x, top_left.y + panel_size.y), GATE_EDGE_COLOR, 2.0)

## V5.1 Part 5: redesigned from an X-in-a-circle (too close to Plate's own
## "occupancy pad" family at a glance) to a THRESHOLD — two posts with a
## floor crossing line, the "cross this line" verb rather than "stand
## here"/"press this." Idle reads as an open passable gap; a crossing
## collapses the line into a short pulse, then (Part 6) a charge indicator
## shows the scheduled delay before the gated output actually fires — a
## crossing that visibly "did nothing" for 2 real seconds otherwise reads
## as broken, not delayed.
func _draw_sensor() -> void:
	var p := sensor_offset
	var color := SENSOR_COLOR if _trigger_tick >= 0 else SENSOR_INACTIVE_COLOR
	var half_gap := sensor_radius
	var post_h := sensor_radius * 0.9
	# Two posts framing the crossing line — a threshold, not a pad.
	draw_line(p + Vector2(-half_gap, -post_h), p + Vector2(-half_gap, post_h), color, 3.0)
	draw_line(p + Vector2(half_gap, -post_h), p + Vector2(half_gap, post_h), color, 3.0)
	# Floor line: full when idle (passable), collapses toward center on a
	# fresh crossing pulse, then restores — the crossing event as motion.
	var line_gap := 1.0
	if _pulse_t >= 0.0:
		line_gap = 1.0 - 0.7 * sin((_pulse_t / PULSE_DURATION) * PI) # dips then returns.
	draw_line(p + Vector2(-half_gap * line_gap, 0), p + Vector2(half_gap * line_gap, 0), Color(color.r, color.g, color.b, 0.65), 2.0)
	if _pulse_t >= 0.0:
		var progress := _pulse_t / PULSE_DURATION
		var pulse_r := lerpf(sensor_radius * 0.6, sensor_radius * 2.0, progress)
		draw_arc(p, pulse_r, 0.0, TAU, 24, Color(SENSOR_COLOR.r, SENSOR_COLOR.g, SENSOR_COLOR.b, 0.55 * (1.0 - progress)), 2.0)
	# V5 Phase 7: rejection reads as the OPPOSITE motion from a valid
	# crossing — contracting inward instead of expanding outward — so
	# "wrong actor" is never confusable with "event accepted."
	if _rejection_t >= 0.0:
		var reject_progress := _rejection_t / REJECTION_DURATION
		var reject_r := lerpf(sensor_radius * 1.3, sensor_radius * 0.7, reject_progress)
		draw_arc(p, reject_r, 0.0, TAU, 20, Color(SENSOR_INACTIVE_COLOR.r, SENSOR_INACTIVE_COLOR.g, SENSOR_INACTIVE_COLOR.b, 0.5 * (1.0 - reject_progress)), 2.0)
	_draw_delay_charge(p)
	if actor_filter != ActorFilter.ANY:
		ActorMark.draw(self, ActorMark.kind_from_filter_ordinal(actor_filter), p + Vector2(0, post_h + 14.0), sensor_radius * 0.4)

## V5.1 Part 6: the gap between "I crossed it" and "the gate opened" can
## otherwise read as broken. A small arc above the threshold fills as the
## scheduled delay elapses — pure function of _current_tick/_trigger_tick/
## delay_ticks, same authoritative-tick-driven pattern as everything else
## here, never a wall-clock/Timer estimate.
func _draw_delay_charge(p: Vector2) -> void:
	if _trigger_tick < 0 or is_open:
		return
	var open_start := _trigger_tick + delay_ticks
	if _current_tick >= open_start:
		return
	var charge := clampf(float(_current_tick - _trigger_tick) / float(maxi(delay_ticks, 1)), 0.0, 1.0)
	var charge_center := p + Vector2(0, -sensor_radius * 1.6)
	draw_arc(charge_center, 8.0, -PI / 2.0, -PI / 2.0 + TAU * charge, 16, SENSOR_COLOR, 2.5)
	draw_arc(charge_center, 8.0, 0.0, TAU, 20, Color(SENSOR_INACTIVE_COLOR.r, SENSOR_INACTIVE_COLOR.g, SENSOR_INACTIVE_COLOR.b, 0.3), 1.0)
