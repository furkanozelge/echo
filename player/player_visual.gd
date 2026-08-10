extends Node2D

## Minimal placeholder visual. Player must stay visually dominant over
## Echoes/VFX per product invariants — kept bright/simple on purpose.

@export var radius: float = 32.0
@export var color: Color = Color(0.36, 0.88, 0.9)

func _draw() -> void:
	draw_circle(Vector2.ZERO, radius, color)
