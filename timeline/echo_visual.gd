extends Node2D

## Same silhouette/color family as the Player (DESIGN.md: never a rainbow
## of distinct Echo colors), clearly secondary: weaker core, lower
## opacity, no halo, and a slow subtle alpha pulse standing in for
## "temporal distortion" — the Player's brighter halo/trail/solid core
## keep it unmistakably dominant even with several Echoes on screen.

@export var radius: float = 32.0
@export var color: Color = Color(0.384, 0.965, 1.0, 0.32) # #62F6FF at reduced opacity.
@export var core_color: Color = Color(0.953, 0.996, 1.0, 0.18)
@export var core_radius: float = 9.0

var _t: float = 0.0

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	var pulse := 0.82 + 0.18 * sin(_t * 2.2)
	draw_circle(Vector2.ZERO, radius, Color(color.r, color.g, color.b, color.a * pulse))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, Color(color.r, color.g, color.b, color.a * 1.4 * pulse), 1.5)
	draw_circle(Vector2.ZERO, core_radius, Color(core_color.r, core_color.g, core_color.b, core_color.a * pulse))
