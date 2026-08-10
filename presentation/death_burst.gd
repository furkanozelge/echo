class_name DeathBurst
extends Node2D

## Compact, one-shot death feedback per DESIGN.md ("compact burst... retry
## immediately"): a ring that expands and fades over a fixed short
## duration, then frees itself. Pure presentation — spawned after the
## fact at the Player's death position; never delays or gates the actual
## reset, which has already happened by the time this finishes drawing.

const DURATION := 0.25
const MAX_RADIUS := 56.0
const COLOR := Color(1.0, 0.302, 0.427) # Hazard red/magenta family (#FF4D6D).

var _progress: float = 0.0

func _ready() -> void:
	var tween := create_tween()
	tween.tween_property(self, "_progress", 1.0, DURATION)
	tween.tween_callback(queue_free)

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	var radius := MAX_RADIUS * _progress
	var alpha := 0.9 * (1.0 - _progress)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, Color(COLOR.r, COLOR.g, COLOR.b, alpha), 6.0)
