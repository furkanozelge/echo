extends Control

## V11: the recessed architectural housing a LevelToken sits inside on
## Level Select — same pale-recess/dark-seam material family as Plate/
## Toggle/Window's own housings, so a level "cell" reads as a small
## socket built into the product rather than a bare shape floating on
## the page background. `highlighted` draws a thin bronze ring for the
## current campaign frontier level — the one "you are here" cue.

@export var highlighted: bool = false:
	set(value):
		highlighted = value
		queue_redraw()

func _draw() -> void:
	var r := minf(size.x, size.y) * 0.5
	var c := size / 2.0
	draw_circle(c, r, Palette.SURFACE.darkened(0.04))
	draw_arc(c, r, 0.0, TAU, 28, Color(0, 0, 0, 0.1), 1.5)
	if highlighted:
		draw_arc(c, r + 3.0, 0.0, TAU, 28, Color(Palette.INTERACTIVE.r, Palette.INTERACTIVE.g, Palette.INTERACTIVE.b, 0.7), 1.5)
