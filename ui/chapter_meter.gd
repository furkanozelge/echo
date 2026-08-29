extends Control

## V7: the small "how much of this chapter is done" readout on a chapter card.
##
## A count of twenty pips would read as a spreadsheet at phone size, so this is
## one recessed track with a filled span and the fraction spelled out beside it
## — the same pale-recess/dark-seam material every housing in the game uses,
## and the same SUCCESS green a completed level token already means.

@export var completed: int = 0
@export var total: int = 20
@export var available: bool = true

const TRACK_HEIGHT := 6.0
const RECESS := Color(0.788, 0.757, 0.706)
const HOUSING := Color(0.902, 0.882, 0.827)

func _ready() -> void:
	queue_redraw()

func _draw() -> void:
	var fraction: float = 0.0 if total <= 0 else clampf(float(completed) / float(total), 0.0, 1.0)
	var alpha: float = 1.0 if available else 0.4

	var track := Rect2(0.0, (size.y - TRACK_HEIGHT) / 2.0 + 6.0, size.x, TRACK_HEIGHT)
	draw_rect(track, Color(HOUSING.r, HOUSING.g, HOUSING.b, alpha))
	draw_rect(track, Color(RECESS.r, RECESS.g, RECESS.b, alpha * 0.9), false, 1.0)
	if fraction > 0.0:
		var filled := Rect2(track.position, Vector2(track.size.x * fraction, track.size.y))
		draw_rect(filled, Color(Palette.SUCCESS.r, Palette.SUCCESS.g, Palette.SUCCESS.b, alpha))

	var label := "%d/%d" % [completed, total]
	var font := ThemeDB.fallback_font
	var text_size := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11)
	draw_string(font, Vector2(size.x - text_size.x, track.position.y - 4.0), label,
		HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11,
		Color(Palette.TEXT_MUTED.r, Palette.TEXT_MUTED.g, Palette.TEXT_MUTED.b, alpha))
