class_name Board3D
extends RefCounted

## The physical board shell, built from BoardMesh bands rather than CSG so
## each architectural surface carries its own material — the value
## relationship measured off dev_tools/reference/approved_target.png that
## a single-material CSG solid could not reproduce.
##
## Cross-section, outside -> inside:
##
##   background / ground plane
##     |  soft contact shadow
##   [ outer lip     ]  light warm, vertical
##   [ top face      ]  mid graphite, up-facing, narrow
##   [ inner chamfer ]  dark graphite, steeply sloped, BROAD
##   [ inner face    ]  darkest, vertical, short
##   [ floor         ]  warm ivory, physically lower
##
## The chamfer carries the depth read (see BoardMesh.sloped_ring for why
## it exists rather than a taller vertical face).

## Deep, not shallow. Measured on the target: its TOP wall band is 63px
## while its LEFT wall band is 34px. Both walls share a top face, so the
## ~29px difference is the top wall's inner face revealed by the camera's
## slight tilt — and at the target's own ~16 degree tilt that implies a
## wall standing well over a unit above the floor. A shallow tray simply
## cannot produce that band.
## Perimeter reconstruction (campaign/visual-identity continuation brief):
## lowered from 1.45 as part of "reduce dark mass through the correct
## COMBINATION of plan thickness, wall height, top face, exterior shell
## exposure, inner bevel" — the previous pass fixed material stepping but
## left the geometry itself producing too much vertical dark mass at a
## near-top-down camera. Combined with the thinner BOARD_WALL_THICKNESS
## (visual_world_3d.gd, 40->30) and the wider flare/lip below, this cuts
## the apparent dark band without collapsing the depth cue entirely.
static var WALL_HEIGHT := 1.18
static var FLOOR_RECESS := 0.95
const CORNER_RADIUS_PX := 128.0
## Corner arc resolution. Low counts left visible facets on the board's
## curves, which is exactly where the target looks most machined.
const CORNER_SEGMENTS := 18

## Share of the wall's thickness given to the flat top face; the rest
## becomes the sloped inner chamfer. Perimeter reconstruction (campaign
## rebuild brief, reopening this decision): measured directly off the
## target's own top wall band — a real ~10px light-catching strip
## (value ~0.42) sitting clearly above a continuously darkening chamfer
## (0.42 down through 0.26 to 0.18), not the near-invisible hairline the
## old 0.035 share produced. At 0.035 the strip anti-aliased away to
## nothing at production render resolution, confirmed by direct pixel
## sampling: production's whole wall band came out flat at a single
## value (43,42,40) top to bottom with no step and no gradient at all,
## against the target's real gradient. Raised so the top face survives
## as an actual visible band.
const TOP_FACE_SHARE := 0.16
## Share of the recess depth the chamfer descends through before the
## short vertical inner face takes over.
const CHAMFER_DEPTH_SHARE := 0.80

static var floor_y: float = WALL_HEIGHT - FLOOR_RECESS
static var top_y: float = WALL_HEIGHT
static var floor_top_y: float = floor_y + 0.004

static func recompute() -> void:
	floor_y = WALL_HEIGHT - FLOOR_RECESS
	top_y = WALL_HEIGHT
	floor_top_y = floor_y + 0.004

static func build(arena_size_px: Vector2, wall_thickness_px: float) -> Node3D:
	var root := Node3D.new()
	root.name = "Board3D"

	# The arena rect IS the playable interior — LevelRunner builds its room
	# walls OUTSIDE it. So the board's shell has to grow outward from the
	# arena rather than being inset into it; insetting made the recessed
	# floor smaller than the area the Player can actually walk on, which
	# put mechanisms near an edge visually underneath the wall.
	var wall_t: float = wall_thickness_px * Geo3DUtils.UNITS_PER_PX
	var inner_size: Vector2 = Geo3DUtils.size_to_3d(arena_size_px)
	var outer_size: Vector2 = inner_size + Vector2(wall_t, wall_t) * 2.0
	var outer_radius: float = CORNER_RADIUS_PX * Geo3DUtils.UNITS_PER_PX + wall_t

	var top_w: float = wall_t * TOP_FACE_SHARE
	var mid_size: Vector2 = outer_size - Vector2(top_w, top_w) * 2.0

	var outer_ring := Geo3DUtils.rounded_rect_polygon(outer_size, outer_radius, CORNER_SEGMENTS)
	var mid_ring := Geo3DUtils.rounded_rect_polygon(mid_size, maxf(outer_radius - top_w, 0.03), CORNER_SEGMENTS)
	var inner_ring := Geo3DUtils.rounded_rect_polygon(inner_size, maxf(outer_radius - wall_t, 0.03), CORNER_SEGMENTS)

	# A small outward flare beyond the outer wall proper — the target
	# shows a thin warm line tracing the OUTSIDE of the dark wall, all the
	# way around including the curve. A purely vertical outer face (the
	# old OuterLip alone) can't sell that at a near-top-down camera; the
	# same reasoning as the inner chamfer (see class docstring) applies
	# outward instead of inward here.
	# Perimeter reconstruction: widened from 0.34 — "too little visible
	# light exterior shell" was a named critique against the target. The
	# old value produced a hairline outer edge; this gives the pale shell
	# an actually visible width of its own, not just an outline stroke.
	var flare_amt: float = wall_t * 0.85
	var flare_radius: float = outer_radius + flare_amt
	var flare_size: Vector2 = outer_size + Vector2(flare_amt, flare_amt) * 2.0
	var flare_ring := Geo3DUtils.rounded_rect_polygon(flare_size, flare_radius, CORNER_SEGMENTS)
	var flare_bottom_y: float = WALL_HEIGHT - 0.07

	var chamfer_bottom_y: float = WALL_HEIGHT - FLOOR_RECESS * CHAMFER_DEPTH_SHARE

	# Ground plane — without geometry outside the board there is nothing
	# for the board's own shadow to land on, so it reads pasted flat onto
	# the Environment clear color instead of resting on a surface.
	# The ground is a RING around the board, not a plane under it, and it
	# sits high on the shell rather than at its base. A full plane at the
	# base meant the whole 1.45-unit shell stood proud of it and threw an
	# exterior shadow several times longer than the target's soft halo;
	# raising the surrounding surface leaves only a shallow lip exposed
	# while the interior stays deeply recessed. A ring can do this because
	# it never passes over the recessed floor. Sized to the flare now, not
	# the plain outer ring, so there's no gap between them.
	var ground_size := Vector2(flare_size.x * 3.0, flare_size.y * 3.0)
	var ground_ring := Geo3DUtils.rounded_rect_polygon(ground_size, flare_radius, CORNER_SEGMENTS)
	var ground_y: float = WALL_HEIGHT - 0.42
	var ground := BoardMesh.instance(
		BoardMesh.flat_ring(ground_ring, flare_ring, ground_y),
		Materials3D.ground_ivory(), false)
	ground.name = "Ground"
	root.add_child(ground)

	# Authored grounding shadow — the board's own realtime cast shadow
	# never reached this ground ring (it sits well below the flare, out
	# of easy shadow-map range), so the board read as pasted flat onto
	# the background with no contact at all (confirmed against a real
	# render: the target has a soft halo tracing the WHOLE outer
	# silhouette, ours had none). Same broad-gradient technique as the
	# interior contact AO, applied outward instead of inward.
	var halo_amt: float = wall_t * 2.8
	var halo_radius: float = flare_radius + halo_amt
	var halo_size: Vector2 = flare_size + Vector2(halo_amt, halo_amt) * 2.0
	var halo_ring := Geo3DUtils.rounded_rect_polygon(halo_size, halo_radius, CORNER_SEGMENTS)
	var shadow_halo := BoardMesh.instance(
		BoardMesh.gradient_ring(halo_ring, flare_ring, ground_y + 0.002,
			Color(0.35, 0.33, 0.30, 0.0), Color(0.35, 0.33, 0.30, 0.20)),
		Materials3D.floor_contact_ao(), false)
	shadow_halo.name = "GroundShadowHalo"
	root.add_child(shadow_halo)

	var lip_cap := BoardMesh.instance(
		BoardMesh.sloped_ring(flare_ring, WALL_HEIGHT, outer_ring, flare_bottom_y),
		Materials3D.wall_outer())
	lip_cap.name = "OuterLipCap"
	root.add_child(lip_cap)

	var lip := BoardMesh.instance(
		BoardMesh.ring_wall(outer_ring, flare_bottom_y, 0.0, true),
		Materials3D.wall_outer())
	lip.name = "OuterLip"
	root.add_child(lip)

	var top := BoardMesh.instance(
		BoardMesh.flat_ring(outer_ring, mid_ring, WALL_HEIGHT),
		Materials3D.wall_top())
	top.name = "TopFace"
	root.add_child(top)

	# ONE steep inner fall, not two stacked slopes. The two-stage
	# shoulder+chamfer read as an extra visible facet/step — exactly the
	# "trapezoidal 3D beam" the target never shows — and diverged from
	# Wall3D's single-slope divider profile, so the perimeter and interior
	# walls read as two different construction systems. A single steep
	# slope, kept close in value to the vertical face below it (see
	# Materials3D.wall_chamfer/wall_inner), gives the same depth read with
	# one continuous dark mass instead of a visible extra step.
	var chamfer := BoardMesh.instance(
		BoardMesh.sloped_ring(mid_ring, WALL_HEIGHT, inner_ring, chamfer_bottom_y),
		Materials3D.wall_chamfer())
	chamfer.name = "InnerChamfer"
	root.add_child(chamfer)

	var inner := BoardMesh.instance(
		BoardMesh.ring_wall(inner_ring, chamfer_bottom_y, floor_y - 0.02, false),
		Materials3D.wall_inner())
	inner.name = "InnerFace"
	root.add_child(inner)

	var floor_cap := BoardMesh.instance(
		BoardMesh.cap(inner_ring, floor_y), Materials3D.floor_ivory(), false)
	floor_cap.name = "Floor"
	root.add_child(floor_cap)

	# Baked contact darkening where the floor meets the wall. A single
	# directional key can only shade the two edges it happens to face —
	# the target shows the floor darkening against ALL four walls, which
	# in a real render comes from ambient occlusion. The mobile renderer
	# has no SSAO, so this approximates it with a soft transparent ring
	# hugging the inner wall: cheap, stable, and free of the dithering a
	# screen-space effect would add.
	var ao_inset: float = wall_t * 4.6
	var ao_ring := Geo3DUtils.rounded_rect_polygon(
		inner_size - Vector2(ao_inset, ao_inset) * 2.0,
		maxf(outer_radius - wall_t - ao_inset, 0.03), CORNER_SEGMENTS)
	var ao := BoardMesh.instance(
		BoardMesh.gradient_ring(inner_ring, ao_ring, floor_y + 0.002,
			Color(0.24, 0.23, 0.21, 1.0), Color(0.24, 0.23, 0.21, 0.0)),
		Materials3D.floor_contact_ao(), false)
	ao.name = "FloorContactAO"
	root.add_child(ao)

	return root
