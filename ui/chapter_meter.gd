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

## Bar and count share one baseline: stacking the count above the bar made the
## column read as two ragged rows rather than one readout.
const LABEL_SIZE := 11
const LABEL_GAP := 6.0

func _draw() -> void:
	var fraction: float = 0.0 if total <= 0 else clampf(float(completed) / float(total), 0.0, 1.0)
	var alpha: float = 1.0 if available else 0.4
	var font := ThemeDB.fallback_font
	var label := "%d/%d" % [completed, total]
	var text_size := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, LABEL_SIZE)
	# A FIXED label column, sized to the widest count this meter can ever show,
	# so every bar in the list is the same length. Sizing the column to each
	# row's own text made "20/20" rows start further left than "0/20" rows.
	var label_column: float = font.get_string_size("00/00", HORIZONTAL_ALIGNMENT_LEFT,
		-1.0, LABEL_SIZE).x

	var bar_width: float = maxf(size.x - label_column - LABEL_GAP, 8.0)
	var centre_y: float = size.y / 2.0
	var track := Rect2(0.0, centre_y - TRACK_HEIGHT / 2.0, bar_width, TRACK_HEIGHT)
	draw_rect(track, Color(HOUSING.r, HOUSING.g, HOUSING.b, alpha))
	draw_rect(track, Color(RECESS.r, RECESS.g, RECESS.b, alpha * 0.9), false, 1.0)
	if fraction > 0.0:
		draw_rect(Rect2(track.position, Vector2(bar_width * fraction, TRACK_HEIGHT)),
			Color(Palette.SUCCESS.r, Palette.SUCCESS.g, Palette.SUCCESS.b, alpha))

	draw_string(font, Vector2(size.x - text_size.x, centre_y + text_size.y * 0.32), label,
		HORIZONTAL_ALIGNMENT_LEFT, -1.0, LABEL_SIZE,
		Color(Palette.TEXT_MUTED.r, Palette.TEXT_MUTED.g, Palette.TEXT_MUTED.b, alpha))
