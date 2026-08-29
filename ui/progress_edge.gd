extends Control

## V6 pass 2 (reference-driven): the reference's HUD reads loop progress
## as a small connected row of dots, not a filling bar — reads as
## "a sequence of moments," which fits this game's actual subject
## (discrete loops) better than a continuous fill ever did. Replaces V4's
## full-width edge line. Same public contract (`progress: float`, 0..1,
## set by hud.gd each frame from GameSession.clock.progress()) so the
## caller needed no changes.

const DOT_COUNT := 5
const DOT_RADIUS := 5.5 # phone-scale pass: was 4.0, nearly invisible at real device size.
const LINE_Y := 6.0

var progress: float = 0.0 # 0..1, set by HUD each frame from GameSession.clock.progress().

func _draw() -> void:
	var w := size.x
	var spacing := w / float(DOT_COUNT - 1) if DOT_COUNT > 1 else 0.0
	var filled_exact := clampf(progress, 0.0, 1.0) * float(DOT_COUNT - 1)

	# Connecting line first, dots drawn on top.
	draw_line(Vector2(0, LINE_Y), Vector2(w, LINE_Y), Color(Palette.WALL.r, Palette.WALL.g, Palette.WALL.b, 0.14), 1.5)

	for i in DOT_COUNT:
		var x := spacing * i
		var filled := float(i) <= filled_exact
		var c := Color(Palette.PLAYER.r, Palette.PLAYER.g, Palette.PLAYER.b, 0.95) if filled \
			else Color(Palette.WALL.r, Palette.WALL.g, Palette.WALL.b, 0.32)
		draw_circle(Vector2(x, LINE_Y), DOT_RADIUS, c)
