extends Node2D

## Same silhouette/color family as the Player, at reduced opacity, so Echoes
## are never mistaken for the Player (DESIGN.md hierarchy rule).

@export var radius: float = 32.0
@export var color: Color = Color(0.36, 0.88, 0.9, 0.32)

func _draw() -> void:
	draw_circle(Vector2.ZERO, radius, color)
