extends Node2D

## Same silhouette/color family as the Player, at reduced opacity, so Echoes
## are never mistaken for the Player (DESIGN.md hierarchy rule). Same base
## hex as Player (#62F6FF), just dimmer — same family, not a rainbow of
## distinct Echo colors.

@export var radius: float = 32.0
@export var color: Color = Color(0.384, 0.965, 1.0, 0.32) # #62F6FF at reduced opacity.

func _draw() -> void:
	draw_circle(Vector2.ZERO, radius, color)
