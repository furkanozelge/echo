extends Control

## Shared tiny vector glyph drawer for compact HUD icon-buttons (Phase 12/
## 13/15 of the V4.1 brief): End Loop, Undo Echo, Pause. Deliberately not
## text — "End Loop" as a plain text button read as a developer control;
## a small drawn glyph inside a circular button reads as a real mobile
## game control. Purely decorative — sits as a mouse_filter=IGNORE child
## of a Button, which owns the actual hit target/state.

@export var glyph: StringName = &"loop" # "loop" | "undo" | "pause" | "gold"
@export var glyph_color: Color = Color(0.988, 0.980, 0.965)

func _draw() -> void:
	var c := size / 2.0
	var r := minf(size.x, size.y) * 0.28
	match glyph:
		&"loop":
			_draw_loop_arrow(c, r)
		&"undo":
			_draw_undo_arrow(c, r)
		&"pause":
			_draw_pause_bars(c, r)
		&"gold":
			_draw_gold_token(c, r)

func _draw_loop_arrow(c: Vector2, r: float) -> void:
	var points := PackedVector2Array()
	var start_angle := deg_to_rad(-40.0)
	var end_angle := deg_to_rad(250.0)
	var steps := 24
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		var angle: float = lerp(start_angle, end_angle, t)
		points.append(c + r * Vector2(cos(angle), sin(angle)))
	draw_polyline(points, glyph_color, 4.0, true)
	var tip := points[points.size() - 1]
	var tangent: Vector2 = (points[points.size() - 1] - points[points.size() - 2]).normalized()
	var normal := tangent.orthogonal()
	var arrow_size := r * 0.55
	draw_polygon(PackedVector2Array([
		tip + tangent * arrow_size,
		tip - normal * arrow_size * 0.6,
		tip + normal * arrow_size * 0.6,
	]), PackedColorArray([glyph_color]))

func _draw_undo_arrow(c: Vector2, r: float) -> void:
	var points := PackedVector2Array()
	var start_angle := deg_to_rad(220.0)
	var end_angle := deg_to_rad(-20.0)
	var steps := 20
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		var angle: float = lerp(start_angle, end_angle, t)
		points.append(c + r * Vector2(cos(angle), sin(angle)))
	draw_polyline(points, glyph_color, 4.0, true)
	var tail := points[0]
	var tangent: Vector2 = (points[0] - points[1]).normalized()
	var normal := tangent.orthogonal()
	var arrow_size := r * 0.55
	draw_polygon(PackedVector2Array([
		tail + tangent * arrow_size,
		tail - normal * arrow_size * 0.6,
		tail + normal * arrow_size * 0.6,
	]), PackedColorArray([glyph_color]))

## Gold economy (Player Customization Market brief, section 60): a small
## warm-bronze/gold round token with a tiny inset diamond facet -- not a
## dollar sign, not a giant realistic coin.
func _draw_gold_token(c: Vector2, r: float) -> void:
	draw_circle(c, r, glyph_color)
	var facet_r := r * 0.34
	var pts := PackedVector2Array([
		c + Vector2(0, -facet_r), c + Vector2(facet_r, 0),
		c + Vector2(0, facet_r), c + Vector2(-facet_r, 0),
	])
	draw_polygon(pts, PackedColorArray([Color(glyph_color, glyph_color.a * 0.55)]))

func _draw_pause_bars(c: Vector2, r: float) -> void:
	# V18 (direct target-image comparison): thinner, taller strokes —
	# the reference's pause mark is two narrow vertical lines, not two
	# blocky bars.
	var bar_w := r * 0.3
	var bar_h := r * 1.9
	var gap := r * 0.6
	draw_rect(Rect2(c - Vector2(gap / 2.0 + bar_w, bar_h / 2.0), Vector2(bar_w, bar_h)), glyph_color)
	draw_rect(Rect2(c + Vector2(gap / 2.0, -bar_h / 2.0), Vector2(bar_w, bar_h)), glyph_color)
