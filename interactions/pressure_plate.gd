class_name PressurePlate
extends Area2D

## ANY-actor pressure plate: active while at least one compatible actor
## (Player or Echo) occupies it. Detects CharacterBody2D actors (Player) via
## body_entered/exited and Area2D actors (Echo) via area_entered/exited —
## no string/tag checks, just the PlayerBody/EchoSensor collision layers.
##
## A simple functional puzzle object, not an "energy reactor": inactive is
## a quiet outlined pad, active is a clean flat fill plus a small one-shot
## depress/scale response — no glow, no expanding energy ring.

signal activated
signal deactivated

@export var radius: float = 40.0

const INTERACTIVE_COLOR := Color(0.851, 0.557, 0.298) # DESIGN.md interactive accent #D98E4C.
const INACTIVE_RING_COLOR := Color(0.541, 0.506, 0.443) # muted text family.
const PRESS_DURATION := 0.12

var is_active: bool = false
var _occupant_count: int = 0
var _t: float = 0.0
var _press_scale: float = 1.0 # briefly dips below 1.0 on activation, like a physical depress.

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	area_entered.connect(_on_area_entered)
	area_exited.connect(_on_area_exited)

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _on_body_entered(_body: Node2D) -> void:
	_change_occupants(1)

func _on_body_exited(_body: Node2D) -> void:
	_change_occupants(-1)

func _on_area_entered(_area: Area2D) -> void:
	_change_occupants(1)

func _on_area_exited(_area: Area2D) -> void:
	_change_occupants(-1)

## Authoritative reset for loop boundaries: GAME.md's reset contract requires
## plates to "reset/recompute" at every loop start, not just react to
## whichever exit signal happens to arrive. Occupancy is re-established fresh
## as bodies/echoes re-enter during the new loop.
func force_reset() -> void:
	_occupant_count = 0
	if is_active:
		is_active = false
		_press_scale = 1.0
		queue_redraw()
		deactivated.emit()

func _change_occupants(delta: int) -> void:
	_occupant_count = maxi(_occupant_count + delta, 0)
	var should_be_active := _occupant_count > 0
	if should_be_active == is_active:
		return
	is_active = should_be_active
	queue_redraw()
	if is_active:
		_play_press_response()
		activated.emit()
	else:
		deactivated.emit()

func _play_press_response() -> void:
	if not is_inside_tree(): # guards direct/unit-test calls before the node ever entered a tree.
		return
	_press_scale = 0.85
	var tween := create_tween()
	tween.tween_property(self, "_press_scale", 1.0, PRESS_DURATION).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _draw() -> void:
	if is_active:
		draw_circle(Vector2.ZERO, radius * _press_scale, Color(INTERACTIVE_COLOR.r, INTERACTIVE_COLOR.g, INTERACTIVE_COLOR.b, 0.9))
		draw_arc(Vector2.ZERO, radius * _press_scale, 0.0, TAU, 32, Color(INTERACTIVE_COLOR.r, INTERACTIVE_COLOR.g, INTERACTIVE_COLOR.b, 1.0), 2.0)
	else:
		draw_circle(Vector2.ZERO, radius * 0.86, Color(INTERACTIVE_COLOR.r, INTERACTIVE_COLOR.g, INTERACTIVE_COLOR.b, 0.12))
		draw_arc(Vector2.ZERO, radius * 0.86, 0.0, TAU, 32, INACTIVE_RING_COLOR, 2.5)
