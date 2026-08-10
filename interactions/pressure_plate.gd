class_name PressurePlate
extends Area2D

## ANY-actor pressure plate: active while at least one compatible actor
## (Player or Echo) occupies it. Detects CharacterBody2D actors (Player) via
## body_entered/exited and Area2D actors (Echo) via area_entered/exited —
## no string/tag checks, just the PlayerBody/EchoSensor collision layers.
##
## Inactive state stays genuinely visible (a dim energy fill, not just a
## thin outline that disappears against a dark background) so it never
## fails DESIGN.md's screenshot test. Activation reads as "energized", not
## a recolor: a bright pulsing fill plus a one-shot expanding energy ring.

signal activated
signal deactivated

@export var radius: float = 40.0

const INTERACTIVE_COLOR := Color(1.0, 0.784, 0.341) # DESIGN.md interactive amber #FFC857.
const INACTIVE_RING_COLOR := Color(0.529, 0.588, 0.678) # muted text family.

var is_active: bool = false
var _occupant_count: int = 0
var _t: float = 0.0
var _energize_ring: float = -1.0 # -1 = idle; 0..1 progress while animating.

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
		_play_energize_ring()
		activated.emit()
	else:
		deactivated.emit()

func _play_energize_ring() -> void:
	if not is_inside_tree(): # guards direct/unit-test calls before the node ever entered a tree.
		return
	_energize_ring = 0.0
	var tween := create_tween()
	tween.tween_property(self, "_energize_ring", 1.0, 0.3).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void: _energize_ring = -1.0)

func _draw() -> void:
	if is_active:
		var pulse := 0.85 + 0.15 * sin(_t * 5.0)
		draw_circle(Vector2.ZERO, radius, Color(INTERACTIVE_COLOR.r, INTERACTIVE_COLOR.g, INTERACTIVE_COLOR.b, 0.75 * pulse))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, INTERACTIVE_COLOR, 3.0)
		if _energize_ring >= 0.0:
			var ring_r := radius * (1.0 + _energize_ring * 0.9)
			var ring_a := 0.8 * (1.0 - _energize_ring)
			draw_arc(Vector2.ZERO, ring_r, 0.0, TAU, 32, Color(INTERACTIVE_COLOR.r, INTERACTIVE_COLOR.g, INTERACTIVE_COLOR.b, ring_a), 3.0)
	else:
		draw_circle(Vector2.ZERO, radius, Color(INTERACTIVE_COLOR.r, INTERACTIVE_COLOR.g, INTERACTIVE_COLOR.b, 0.1))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, INACTIVE_RING_COLOR, 4.0)
