extends Node2D

## V6 pass 2 (reference-driven): the board previously read as four sharp-
## cornered flat rectangles — "simple black rectangles on a flat white
## field," per the reference brief's own diagnosis. This draws ONE unified
## rounded frame with a soft drop shadow and a faint inner highlight over
## the top of those same rectangles (added last, purely additive — the
## underlying collision walls are completely untouched), using Godot's
## native StyleBoxFlat shadow/corner-radius support rather than hand-
## rolled blur. Gives the board the "crafted architectural object" read
## the reference image has, instead of a debug room.

@export var inner_rect: Rect2
@export var thickness: float = 28.0
@export var corner_radius: int = 26

func _draw() -> void:
	var outer := inner_rect.grow(thickness)

	var frame := StyleBoxFlat.new()
	frame.bg_color = Palette.WALL
	frame.set_corner_radius_all(corner_radius)
	frame.shadow_color = Color(0.0, 0.0, 0.0, 0.16)
	frame.shadow_size = 16
	frame.shadow_offset = Vector2(0, 7)
	frame.anti_aliasing = true
	draw_style_box(frame, outer)

	var inner_radius := maxi(corner_radius - int(thickness * 0.6), 6)

	var cutout := StyleBoxFlat.new()
	cutout.bg_color = Palette.SURFACE
	cutout.set_corner_radius_all(inner_radius)
	cutout.anti_aliasing = true
	draw_style_box(cutout, inner_rect)

	# Faint inner highlight — a beveled top edge, not a full glow ring.
	var highlight := StyleBoxFlat.new()
	highlight.bg_color = Color(0, 0, 0, 0)
	highlight.set_corner_radius_all(inner_radius)
	highlight.set_border_width_all(2)
	highlight.border_color = Color(1.0, 1.0, 1.0, 0.10)
	highlight.anti_aliasing = true
	draw_style_box(highlight, inner_rect.grow(-2.0))
