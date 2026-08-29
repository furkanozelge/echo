class_name Bevel
extends RefCounted

## V16: replaces V15's full-depth onion-ring gradient (which, compared
## directly against the target, read as a visible stack of concentric
## bands on straight runs — a tube, not architecture) with a PLANE +
## SOFT SEAM model: a flat dark side/shadow face, a flat light top face,
## and only a SMALL soft transition band between them (a handful of steps
## across a few px, not the whole shell depth). This is what the
## reference actually shows — distinct flat planes meeting at a softly
## rounded edge, not continuous curvature end to end.

## Draws a rect "plane" shell: flat dark outer face, a small soft
## transition, then a flat light inner face. Returns the flat inner
## Rect2 for the caller to fill with a floor/recess/etc.
static func draw_rect_plane(node: CanvasItem, outer: Rect2, corner_radius: float, side_width: float, softness: float, dark: Color, light: Color, steps: int = 5) -> Rect2:
	var side_box := StyleBoxFlat.new()
	side_box.bg_color = dark
	side_box.set_corner_radius_all(int(corner_radius))
	side_box.anti_aliasing = true
	node.draw_style_box(side_box, outer)

	var top_rect := outer.grow(-side_width)
	var top_radius := maxf(corner_radius - side_width, 2.0)
	if top_rect.size.x <= 1.0 or top_rect.size.y <= 1.0:
		return top_rect

	for i in steps:
		var t := float(i) / float(steps - 1)
		var inset := softness * t
		var r := top_rect.grow(-inset)
		if r.size.x <= 1.0 or r.size.y <= 1.0:
			break
		var rad := maxf(top_radius - inset, 1.0)
		var box := StyleBoxFlat.new()
		box.bg_color = dark.lerp(light, ease_out(t))
		box.set_corner_radius_all(int(rad))
		box.anti_aliasing = true
		node.draw_style_box(box, r)

	var flat := top_rect.grow(-softness)
	if flat.size.x > 1.0 and flat.size.y > 1.0:
		var flat_box := StyleBoxFlat.new()
		flat_box.bg_color = light
		flat_box.set_corner_radius_all(maxi(int(top_radius - softness), 1))
		flat_box.anti_aliasing = true
		node.draw_style_box(flat_box, flat)
		return flat
	return top_rect

## Same plane+seam model for an arbitrary convex polygon (Exit's hex).
## `shape_fn` maps a scale to local points, same contract as before.
static func draw_polygon_plane(node: CanvasItem, shape_fn: Callable, outer_scale: float, side_width: float, softness: float, dark: Color, light: Color, steps: int = 5) -> float:
	node.draw_colored_polygon(shape_fn.call(outer_scale), dark)
	var top_scale := outer_scale - side_width
	if top_scale <= 1.0:
		return top_scale
	for i in steps:
		var t := float(i) / float(steps - 1)
		var scale: float = top_scale - softness * t
		if scale <= 1.0:
			break
		var c := dark.lerp(light, ease_out(t))
		node.draw_colored_polygon(shape_fn.call(scale), c)
	var flat_scale := top_scale - softness
	if flat_scale > 1.0:
		node.draw_colored_polygon(shape_fn.call(flat_scale), light)
		return flat_scale
	return top_scale

## Per-corner variant for flush wall stubs — a flush side keeps the dark
## side face pinned to the true edge (no side_width/softness inset there)
## so a wall fuses cleanly into whatever it butts against, matching
## wall_visual.gd's flush-joint contract.
static func draw_rect_plane_asym(node: CanvasItem, outer: Rect2, radius: float, side_width: float, softness: float, dark: Color, light: Color, flush_left: bool, flush_right: bool, corners: Array, steps: int = 4) -> void:
	var side_box := StyleBoxFlat.new()
	side_box.bg_color = dark
	_apply_corners(side_box, radius, flush_left, flush_right)
	side_box.anti_aliasing = true
	node.draw_style_box(side_box, outer)

	var left_sw := 0.0 if flush_left else side_width
	var right_sw := 0.0 if flush_right else side_width
	var top_pos := outer.position + Vector2(left_sw, side_width)
	var top_size := Vector2(outer.size.x - left_sw - right_sw, outer.size.y - side_width * 2.0)
	if top_size.x <= 1.0 or top_size.y <= 1.0:
		return
	var top_radius := maxf(radius - side_width, 1.0)

	for i in steps:
		var t := float(i) / float(steps - 1)
		var left_in := 0.0 if flush_left else softness * t
		var right_in := 0.0 if flush_right else softness * t
		var pos := top_pos + Vector2(left_in, softness * t)
		var size := Vector2(top_size.x - left_in - right_in, top_size.y - softness * t * 2.0)
		if size.x <= 1.0 or size.y <= 1.0:
			break
		var rad := maxf(top_radius - softness * t, 1.0)
		var box := StyleBoxFlat.new()
		box.bg_color = dark.lerp(light, ease_out(t))
		_apply_corners(box, rad, flush_left, flush_right)
		box.anti_aliasing = true
		node.draw_style_box(box, Rect2(pos, size))

	var flat_left := 0.0 if flush_left else softness
	var flat_right := 0.0 if flush_right else softness
	var flat_pos := top_pos + Vector2(flat_left, softness)
	var flat_size := Vector2(top_size.x - flat_left - flat_right, top_size.y - softness * 2.0)
	if flat_size.x > 1.0 and flat_size.y > 1.0:
		var flat_box := StyleBoxFlat.new()
		flat_box.bg_color = light
		_apply_corners(flat_box, maxf(top_radius - softness, 1.0), flush_left, flush_right)
		flat_box.anti_aliasing = true
		node.draw_style_box(flat_box, Rect2(flat_pos, flat_size))

static func _apply_corners(box: StyleBoxFlat, radius: float, flush_left: bool, flush_right: bool) -> void:
	var r := int(radius)
	box.corner_radius_top_left = 0 if flush_left else r
	box.corner_radius_bottom_left = 0 if flush_left else r
	box.corner_radius_top_right = 0 if flush_right else r
	box.corner_radius_bottom_right = 0 if flush_right else r

static func ease_out(t: float) -> float:
	var c := clampf(t, 0.0, 1.0)
	return 1.0 - (1.0 - c) * (1.0 - c)
