extends Node2D

## Minimal placeholder visual. Player must stay visually dominant over
## Echoes/VFX per product invariants — kept bright/simple on purpose.
## Colors are DESIGN.md's exact Player palette: #62F6FF base, #F3FEFF core.

@export var radius: float = 32.0
@export var color: Color = Color(0.384, 0.965, 1.0) # #62F6FF
@export var core_color: Color = Color(0.953, 0.996, 1.0) # #F3FEFF
@export var core_radius: float = 12.0

func _draw() -> void:
	draw_circle(Vector2.ZERO, radius, color)
	draw_circle(Vector2.ZERO, core_radius, core_color)
