extends Node2D

## V6 systemic reconstruction: replaces the old flat single-color
## Polygon2D wall fill. The collision StaticBody2D this is attached
## alongside is completely untouched — this node ONLY draws. Every wall
## segment now casts a shadow and carries a lit top/left edge, using the
## SAME shared VisualMetrics.LIGHT_DIRECTION every other object in the
## game now derives its depth from (Phase 26 "lighting consistency") —
## walls stop being "thick black bars" and start reading as one
## consistent family of architectural masses.

@export var rect_size: Vector2 = Vector2(28, 28)

const EDGE_WIDTH := 3.0
const SHADOW_REACH := 6.0

func _draw() -> void:
	var half := rect_size / 2.0
	# Cast shadow: offset toward the light's opposite direction (down-right),
	# drawn first so the body/edges render on top of it.
	var shadow_dir := -VisualMetrics.LIGHT_DIRECTION
	var shadow_offset := shadow_dir * SHADOW_REACH
	draw_rect(Rect2(-half + shadow_offset, rect_size), Color(0, 0, 0, VisualMetrics.ELEVATION_STRUCTURE_SHADOW_ALPHA * 0.6), true)

	draw_rect(Rect2(-half, rect_size), Palette.WALL, true)

	# Lit edge: a thin highlight strip on the two faces toward the light
	# (top + left), never on the faces away from it — this alone is what
	# makes flat rectangles start reading as a physical mass rather than
	# a silhouette.
	var hl := Color(1.0, 1.0, 1.0, VisualMetrics.ELEVATION_STRUCTURE_HIGHLIGHT_ALPHA)
	draw_rect(Rect2(-half, Vector2(rect_size.x, EDGE_WIDTH)), hl)
	draw_rect(Rect2(-half, Vector2(EDGE_WIDTH, rect_size.y)), hl)
