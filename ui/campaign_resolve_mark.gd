extends Control

## V11: Campaign Complete previously had zero visual identity of its own —
## just text and a plain button, none of the game's own language (spec:
## "use Player, Echo, Exit, resolution as visual language, no trophy, no
## generic modal"). A small static resolved badge — same hex-housing +
## filled glyph construction as interactions/exit.gd, at rest in its
## fully-resolved state — gives this screen the same signature the Exit
## moment already has, without duplicating that script wholesale.

func _draw() -> void:
	var r := minf(size.x, size.y) * 0.42
	var c := size / 2.0
	var hex := _hex_points(r)
	var offset_hex := PackedVector2Array()
	for p in hex:
		offset_hex.append(c + p)
	draw_colored_polygon(offset_hex, Palette.WALL_SIDE_FACE)
	var inner := PackedVector2Array()
	for p in _hex_points(r * 0.88):
		inner.append(c + p)
	draw_colored_polygon(inner, Palette.EXIT_MINT.lightened(0.1))
	var closed := inner.duplicate()
	closed.append(inner[0])
	draw_polyline(closed, Palette.SUCCESS, 2.0, true)
	_draw_glyph(c, r * 0.34)

func _hex_points(r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 6:
		var angle := deg_to_rad(-90.0 + 60.0 * i)
		pts.append(r * Vector2(cos(angle), sin(angle)))
	return pts

func _draw_glyph(center: Vector2, scale: float) -> void:
	for i in 3:
		var base_angle := deg_to_rad(-90.0 + 120.0 * i)
		var tip := center + Vector2(cos(base_angle), sin(base_angle)) * scale
		var perp := (tip - center).orthogonal().normalized() * scale * 0.32
		var mid := center + (tip - center) * 0.5
		var pts := PackedVector2Array([center, mid + perp, tip, mid - perp])
		draw_colored_polygon(pts, Color(Palette.SUCCESS.r, Palette.SUCCESS.g, Palette.SUCCESS.b, 0.85))
