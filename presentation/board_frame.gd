extends Node2D

## V15 HARD RESET: replaces the 2-flat-layer chamfer (dark rim + one
## lighter inset) with Bevel's concentric-band technique — see
## presentation/bevel.gd. The old approach was still fundamentally "a dark
## rounded rectangle with a lighter rounded rectangle inside it," which
## reads as UI nesting no matter how the two colors are tuned. This draws
## the shell as ~14 thin onion-ring bands sweeping shadow -> lit crown ->
## inner wall face, so the corner in particular reads as a MOLDED edge
## with real cross-section instead of a border-radius.

@export var inner_rect: Rect2
@export var thickness: float = 28.0
@export var corner_radius: int = VisualMetrics.BOARD_CORNER_RADIUS

func _draw() -> void:
	var visual_thickness := thickness + VisualMetrics.BOARD_FRAME_VISUAL_GROW
	var outer := inner_rect.grow(visual_thickness)

	# V18 (direct target-image comparison): the shell still read as a stack
	# of discrete striped rings — shadow / dark / gradient / light / lip /
	# floor / AO-border / seam-border, EIGHT distinct edges an eye could
	# trace. The reference reads as one continuous physical shell with only
	# three real transitions: shadow, material, floor. Softened the contact
	# shadow (wider, lower alpha — studio light, not a UI card) and, below,
	# the wall's own gradient now ends AT the lip color directly instead of
	# stopping at a separate flat WALL_TOP_FACE band that a second lip rect
	# then re-covers — one continuous sweep from graphite to pale threshold.
	var contact := StyleBoxFlat.new()
	contact.bg_color = Color(0, 0, 0, 0)
	contact.set_corner_radius_all(corner_radius)
	contact.shadow_color = Color(0.15, 0.13, 0.1, 0.1)
	contact.shadow_size = 42
	contact.shadow_offset = -VisualMetrics.LIGHT_DIRECTION * 6.0 + Vector2(0, 5)
	contact.anti_aliasing = true
	draw_style_box(contact, outer)

	# V19: light MUST be a genuinely distinct mid-value (WALL_TOP_FACE), not
	# FLOOR_LIP — a direct render comparison showed the V18 version had NO
	# visible highlight anywhere on the shell: the outer 58% is flat dark
	# with zero gradient, and the inner sweep landed on FLOOR_LIP, a tone
	# close enough to the floor itself that the "lit crown" the whole Bevel
	# technique exists to produce was invisible, leaving a plain near-black
	# band. Bevel.draw_rect_plane's own trailing flat fill (returned as
	# `flat_face`, sized slightly larger than inner_rect) now carries that
	# real WALL_TOP_FACE tone; a thin FLOOR_LIP ring drawn just inside it
	# below is the actual threshold-to-floor transition.
	var dark := Palette.WALL_SIDE_FACE
	var light := Palette.WALL_TOP_FACE
	Bevel.draw_rect_plane(self, outer, float(corner_radius), visual_thickness * 0.58, visual_thickness * 0.22, dark, light, 8)

	# V10: a thin light-catching stroke along the true outer top/left edge
	# only — the bevel band's own gradient starts AT the edge already, but
	# a crisp 1px catch-light right on the silhouette sells "manufactured
	# edge" at a glance before the eye reads the gradient at all.
	var edge_inset := float(corner_radius) * 0.5
	draw_rect(Rect2(outer.position + Vector2(edge_inset, 0), Vector2(outer.size.x - edge_inset * 2.0, 1.5)), Color(1, 1, 1, 0.16))
	draw_rect(Rect2(outer.position + Vector2(0, edge_inset), Vector2(1.5, outer.size.y - edge_inset * 2.0)), Color(1, 1, 1, 0.16))

	# V17: the two straight highlights above stopped dead at the corner,
	# leaving the curve itself with no catch-light — that's what made the
	# corner read as flat concentric rings instead of a lit surface turning
	# around a physical edge. An arc connects them across the actual turn,
	# strongest at the true top-left (closest to LIGHT_DIRECTION) and
	# fading out toward the top-right, where the surface turns away from
	# the light.
	var arc_r := float(corner_radius) - edge_inset
	var tl_center := outer.position + Vector2(corner_radius, corner_radius)
	draw_arc(tl_center, arc_r, PI, PI * 1.5, 16, Color(1, 1, 1, 0.20), 1.5, true)
	var tr_center := outer.position + Vector2(outer.size.x - corner_radius, corner_radius)
	draw_arc(tr_center, arc_r, PI * 1.5, TAU, 16, Color(1, 1, 1, 0.09), 1.5, true)
	var bl_center := outer.position + Vector2(corner_radius, outer.size.y - corner_radius)
	draw_arc(bl_center, arc_r, PI * 0.5, PI, 16, Color(1, 1, 1, 0.09), 1.5, true)

	var inner_radius := maxi(corner_radius - int(visual_thickness * 0.55), 12)

	# V19: a thin pale FLOOR_LIP ring right at the true threshold, between
	# the wall's now-visible WALL_TOP_FACE crown and the recessed floor
	# cutout below — the actual "wall material ends, floor begins" seam.
	var lip_width := visual_thickness * 0.14
	var lip_box := StyleBoxFlat.new()
	lip_box.bg_color = Palette.FLOOR_LIP
	lip_box.set_corner_radius_all(int(inner_radius + lip_width))
	lip_box.anti_aliasing = true
	draw_style_box(lip_box, inner_rect.grow(lip_width))

	# Recessed floor — drawn over the lip ring above, leaving only its outer
	# edge showing as the visible threshold band.
	var cutout := StyleBoxFlat.new()
	cutout.bg_color = Palette.SURFACE
	cutout.set_corner_radius_all(inner_radius)
	cutout.anti_aliasing = true
	draw_style_box(cutout, inner_rect)

	# One quiet contact seam where floor meets wall — a single soft line
	# telling the eye "floor is below wall," not a doubled band.
	var seam := StyleBoxFlat.new()
	seam.bg_color = Color(0, 0, 0, 0)
	seam.set_corner_radius_all(inner_radius)
	seam.set_border_width_all(2)
	seam.border_color = Color(0, 0, 0, 0.09)
	seam.anti_aliasing = true
	draw_style_box(seam, inner_rect)

	# V18 (direct target-image comparison): the floor was one flat tone —
	# the reference has extremely soft shaping, slightly brighter toward
	# the open center and slightly darker near the wall/floor junction. A
	# single large low-alpha circle (brighten) plus a soft inset border
	# (AO) approximate this without a visible gradient edge.
	var center_glow_r := minf(inner_rect.size.x, inner_rect.size.y) * 0.42
	draw_circle(inner_rect.get_center(), center_glow_r, Color(1, 1, 1, 0.05))
	var floor_ao := StyleBoxFlat.new()
	floor_ao.bg_color = Color(0, 0, 0, 0)
	floor_ao.set_corner_radius_all(inner_radius)
	floor_ao.set_border_width_all(14)
	floor_ao.border_color = Color(0, 0, 0, 0.025)
	floor_ao.anti_aliasing = true
	draw_style_box(floor_ao, inner_rect.grow(-2.0))
