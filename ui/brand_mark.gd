extends Control

## V6 (visual rebuild): a tiny drawn instance of the Player's own token
## shape, used as the game's brand mark on Home. Reusing the actual
## gameplay silhouette (not inventing a separate logomark) is Phase 115's
## "design signature" applied literally — the first thing you see should
## already be the thing you'll spend the whole game controlling.

@export var color: Color = Palette.PLAYER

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
		pts[i] = c + pts[i].rotated(deg_to_rad(-90.0)) # nose pointing up.
	draw_colored_polygon(pts, color)
