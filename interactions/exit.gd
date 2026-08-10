class_name Exit
extends Area2D

## Only the current Player completes a level — collision_mask is scoped to
## the PlayerBody layer alone, so Echoes (EchoSensor layer) can never
## trigger it even if one passes through the same space.

signal player_reached

const EXIT_COLOR := Color(0.663, 1.0, 0.561, 0.9) # lime/white success family

@export var radius: float = 44.0

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(_body: Node2D) -> void:
	player_reached.emit()

func _draw() -> void:
	draw_circle(Vector2.ZERO, radius, EXIT_COLOR)
	draw_arc(Vector2.ZERO, radius + 8.0, 0.0, TAU, 32, EXIT_COLOR, 3.0)
