class_name PressurePlate
extends Area2D

## ANY-actor pressure plate: active while at least one compatible actor
## (Player or Echo) occupies it. Detects CharacterBody2D actors (Player) via
## body_entered/exited and Area2D actors (Echo) via area_entered/exited —
## no string/tag checks, just the PlayerBody/EchoSensor collision layers.

signal activated
signal deactivated

@export var radius: float = 40.0

const INACTIVE_COLOR := Color(0.529, 0.588, 0.678) # muted text family, ring only
const ACTIVE_COLOR := Color(1.0, 0.784, 0.341, 0.85) # interactive amber

var is_active: bool = false
var _occupant_count: int = 0

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	area_entered.connect(_on_area_entered)
	area_exited.connect(_on_area_exited)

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
		activated.emit()
	else:
		deactivated.emit()

func _draw() -> void:
	if is_active:
		draw_circle(Vector2.ZERO, radius, ACTIVE_COLOR)
	else:
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, INACTIVE_COLOR, 4.0)
