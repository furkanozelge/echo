extends Control

## V6 (visual rebuild): replaces Level Select's old numbered rounded-rect
## buttons with colored borders — a real audit of this pass's BEFORE
## screenshots showed that grid reading as a settings/app dashboard, not
## part of the game (the single worst offender found). This draws the
## SAME token silhouette the Player/Echo/Exit family already uses, so
## level state is communicated by the game's own visual language instead
## of by button chrome: LOCKED is a faint hollow outline (not yet
## materialized), AVAILABLE is a solid Player-indigo token, COMPLETED is
## a solid resolved-green token (same hue Exit uses for "done").

enum State { LOCKED, AVAILABLE, COMPLETED }

@export var state: State = State.LOCKED:
	set(value):
		state = value
		queue_redraw()

func _draw() -> void:
	var r := minf(size.x, size.y) * 0.5
	var c := size / 2.0
	var pts := PackedVector2Array([
		Vector2(r * 0.95, r * 0.28),
		Vector2(r * 0.95, -r * 0.28),
		Vector2(r * 0.25, -r * 0.78),
		Vector2(-r * 0.55, -r * 0.6),
		Vector2(-r * 0.22, 0.0),
		Vector2(-r * 0.55, r * 0.6),
		Vector2(r * 0.15, r * 0.68),
	])
	for i in pts.size():
		pts[i] = c + pts[i].rotated(deg_to_rad(-90.0))
	match state:
		State.LOCKED:
			var closed := pts.duplicate()
			closed.append(pts[0])
			draw_polyline(closed, Color(Palette.WALL.r, Palette.WALL.g, Palette.WALL.b, 0.22), 2.0, true)
		State.AVAILABLE:
			draw_colored_polygon(pts, Palette.PLAYER)
		State.COMPLETED:
			draw_colored_polygon(pts, Palette.SUCCESS)
