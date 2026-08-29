class_name Wall3D
extends RefCounted

## Interior wall segments (dividers, extra_walls, plate-bay walls) — same
## construction language as the board shell: a mid-value up-facing top
## plane over dark near-vertical side faces, so they read as architecture
## carved from the same block rather than as bars laid on the floor.

## Visual-only thickness multiplier. Gameplay collision stays at the real
## WALL_THICKNESS; at a near-top-down camera a true-to-collision wall's
## side faces have almost no screen area, so nothing can sell their
## height. Measured against the target: its interior walls occupy roughly
## 1.5x the footprint the raw collision rect would give.
## Measured against the target: its divider reads ~12.4% of the interior
## floor's width. At 2.8 ours came in near 8.7% and the interior walls
## looked like rails next to the target's masses.
## Major redesign pass: reduced from 3.2 — internal walls read as
## "giant black industrial girders" dominating mechanisms/Player at that
## mass. Still thicker than raw collision (a true-to-collision wall's
## side faces have almost no screen area at this camera angle, per the
## original reasoning below), just no longer heavier than the perimeter
## itself.
static var VISUAL_THICKNESS_MULT := 2.3

## Bay legs are visibly THINNER than the structural divider in the
## target (~0.072 of the interior width against ~0.124), so callers can
## override the default mass rather than every wall being one weight.
##
## `light_top`: the Plate bay's legs measure a distinctly BRIGHTER, WIDER
## top face than the main divider in the target (~20% of the leg's width,
## ~0.42 rendered value, against the divider's near-hairline ~6%/~0.28) —
## the bay reads as a more delicate fitting, the divider as structural
## mass. Everything below the top face (chamfer/base) already matches the
## target closely at the default dark values, so only the top band swaps.
static func build(rect_size_px: Vector2, center_px: Vector2, thickness_mult: float = -1.0,
		light_top: bool = false) -> Node3D:
	var root := Node3D.new()
	root.name = "Wall"

	var mult: float = VISUAL_THICKNESS_MULT if thickness_mult < 0.0 else thickness_mult
	var size3: Vector2 = Geo3DUtils.size_to_3d(rect_size_px)
	if size3.x <= size3.y:
		size3.x *= mult
	else:
		size3.y *= mult

	var height: float = Board3D.WALL_HEIGHT - Board3D.floor_y
	var size := Vector3(size3.x, height, size3.y)

	# Same narrow-top / broad-chamfer / short-base profile as the board
	# shell, so a divider reads as part of the same moulded object rather
	# than a box set down on the floor.
	var thin: float = minf(size3.x, size3.y)
	# HAIRLINE top, everything else dark mass. The earlier 0.13 inset left
	# the flat top face occupying ~74% of the wall's width — a broad lit
	# plane that read as an extruded beam. The target's divider shows only
	# a thin light-catching line along the outward edge; the wall's width
	# is almost entirely the dark chamfer/base. 0.47 (against the 0.05
	# floor clamp in chamfered_box) leaves the top face at roughly 6% of
	# the wall's width — still visible as an edge break, not a plane.
	# light_top keeps the SAME hairline inset ratio (only the material
	# brightens) rather than widening it — a wider top face on the legs
	# alone geometrically mismatched the back wall's hairline where they
	# meet (a visible notch poking out of the leg's silhouette at the
	# T-junction). Every Wall3D piece sharing one chamfer proportion is
	# what lets them all butt together seamlessly regardless of material.
	# Re-measured against a fresh render: the target's divider top-lit
	# band actually covers roughly a fifth of its visible height before
	# the value drops into the dark mass — the 0.47 hairline gave it
	# almost none, so nearly the whole wall read as one flat dark slab
	# with no relief ("crushed black" against the target's controlled
	# graphite). 0.40 roughly doubles the top's width without going back
	# to the old wide-plane/beveled-beam look.
	var bands: Array = BoardMesh.chamfered_box(size, thin * 0.40, height * 0.42)
	var top_mat: StandardMaterial3D = Materials3D.wall_top_bay() if light_top else Materials3D.wall_top_interior()
	root.add_child(BoardMesh.instance(bands[0], top_mat))
	root.add_child(BoardMesh.instance(bands[1], Materials3D.wall_chamfer_interior()))
	root.add_child(BoardMesh.instance(bands[2], Materials3D.wall_inner()))
	# Margin capped along the LENGTH axis only — a divider's two segments
	# each reaching thin*0.9 toward their shared Door gap overlapped into
	# a solid dark rectangle under the Door instead of two soft, separate
	# falloffs (confirmed on a real render). The thickness axis keeps the
	# full reach; only the length-wise (whichever axis is actually
	# longer — same test chamfered_box uses) needed shrinking.
	var thickness_margin: float = thin * 0.9
	var length_margin: float = minf(thickness_margin, thin * 0.5)
	var ao_margin_x: float = thickness_margin if size3.x <= size3.y else length_margin
	var ao_margin_z: float = thickness_margin if size3.y <= size3.x else length_margin
	root.add_child(_floor_ao(size3, ao_margin_z, ao_margin_x))

	root.position = Geo3DUtils.point_to_3d(center_px, Board3D.floor_y)
	return root

## Soft contact darkening hugging the wall's own footprint, fading into
## the open floor — every interior Wall3D (divider, extra walls, bay
## legs/back) previously had NONE of this at all, so it read as pasted
## flat onto the floor with a hard silhouette edge instead of standing in
## contact with it (confirmed against a real render: the target's
## divider has a visible soft halo at its base, ours had none).
static func _floor_ao(size3: Vector2, margin_z: float, margin_x: float) -> Node3D:
	var hx: float = size3.x * 0.5
	var hz: float = size3.y * 0.5
	var outer := PackedVector2Array([
		Vector2(-hx - margin_x, -hz - margin_z), Vector2(hx + margin_x, -hz - margin_z),
		Vector2(hx + margin_x, hz + margin_z), Vector2(-hx - margin_x, hz + margin_z),
	])
	var inner := PackedVector2Array([
		Vector2(-hx, -hz), Vector2(hx, -hz), Vector2(hx, hz), Vector2(-hx, hz),
	])
	var ao := BoardMesh.instance(
		BoardMesh.gradient_ring(outer, inner, Board3D.floor_top_y + 0.001,
			Color(0.24, 0.23, 0.21, 0.0), Color(0.24, 0.23, 0.21, 0.55)),
		Materials3D.floor_contact_ao(), false)
	ao.name = "WallFloorAO"
	return ao
