extends Node2D

## V16: rebuilt on Bevel's PLANE+SEAM model instead of V15's full-depth
## onion-ring gradient — that first attempt made every wall/divider read
## as a rounded TUBE (visible curvature across the whole cross-section)
## once compared directly against the target, which shows flat-faced
## architectural mass with softness only at the edges. Now: a flat dark
## side/shadow face (thin), a small soft transition, then a flat light
## top plane that fills most of the mass's own width. The StaticBody2D/
## CollisionShape2D this is attached alongside is completely untouched —
## this node ONLY draws.

@export var rect_size: Vector2 = Vector2(28, 28)
## Divider stubs that butt into the outer frame square off the side(s)
## that touch other architecture; only the side(s) facing open floor/a
## passage stay rounded, so the joint reads fused rather than mitred.
@export var flush_left: bool = false
@export var flush_right: bool = false

const SHADOW_REACH := 6.0

func _draw() -> void:
	var visual_size := rect_size + Vector2.ONE * VisualMetrics.WALL_VISUAL_GROW * 2.0
	var half := visual_size / 2.0
	var radius := mini(int(VisualMetrics.WALL_VISUAL_RADIUS), int(minf(half.x, half.y)))
	var r_tl := 0 if flush_left else radius
	var r_bl := 0 if flush_left else radius
	var r_tr := 0 if flush_right else radius
	var r_br := 0 if flush_right else radius

	var shadow_dir := -VisualMetrics.LIGHT_DIRECTION
	var shadow_offset := shadow_dir * SHADOW_REACH

	var shadow_box := StyleBoxFlat.new()
	shadow_box.bg_color = Color(0, 0, 0, VisualMetrics.ELEVATION_STRUCTURE_SHADOW_ALPHA * 0.6)
	_set_corners(shadow_box, r_tl, r_tr, r_br, r_bl)
	shadow_box.anti_aliasing = true
	draw_style_box(shadow_box, Rect2(-half + shadow_offset, visual_size))

	# A THIN flat side/shadow face (not a deep gradient) and a small soft
	# transition into a flat top plane that fills most of the mass — this
	# is what keeps a thin divider reading as a flat architectural bar
	# instead of a cylinder.
	# V17: dark face dominant, matching board_frame.gd's corrected ratio —
	# see that file's comment. A thin wall must still show mostly-dark mass
	# with only a slim light edge, not a light bar with a dark rim.
	var short_half := minf(half.x, half.y)
	var side_width := clampf(short_half * 0.6, 4.0, 14.0)
	var softness := clampf(short_half * 0.12, 1.5, 4.0)
	var outer := Rect2(-half, visual_size)
	Bevel.draw_rect_plane_asym(self, outer, float(radius), side_width, softness, Palette.WALL_SIDE_FACE, Palette.WALL_TOP_FACE, flush_left, flush_right, [], 4)

	# Same outer top/left highlight stroke the board uses — every wall
	# mass shares the one directional light cue.
	var edge_inset := float(radius) * 0.5
	draw_rect(Rect2(-half + Vector2(edge_inset, 0), Vector2(visual_size.x - edge_inset * 2.0, 1.5)), Color(1, 1, 1, 0.12))
	draw_rect(Rect2(-half + Vector2(0, edge_inset), Vector2(1.5, visual_size.y - edge_inset * 2.0)), Color(1, 1, 1, 0.12))

func _set_corners(box: StyleBoxFlat, tl: int, tr: int, br: int, bl: int) -> void:
	box.corner_radius_top_left = tl
	box.corner_radius_top_right = tr
	box.corner_radius_bottom_right = br
	box.corner_radius_bottom_left = bl
