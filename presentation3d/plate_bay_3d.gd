class_name PlateBay3D
extends RefCounted

## The architectural pocket a Plate sits in.
##
## ONE implementation, used by both the hero scene and the production
## bridge — production previously grew its own ad-hoc version and ended up
## with long shelves instead of an alcove.
##
## Proportions come from a 1:1 crop of the target's bay: the pocket's
## clear opening is very nearly SQUARE (~0.24 of the interior floor's
## width across, ~0.105 of its height deep), the legs are noticeably
## thinner than the structural divider (~0.072 of interior width against
## ~0.124), and the back is closed by a real wall rather than left open.
##
## Presentation only — no collision, and the Plate's gameplay position is
## never moved.

const OPENING_W_RATIO := 0.24 # of interior width, across the mouth.
const POCKET_DEPTH_RATIO := 0.105 # of interior height, mouth to back.
## The two side legs, against Wall3D's default divider mass. Target's
## legs read distinctly more slender/delicate than the structural
## divider — thinner than the earlier 1.35 (which shared the BACK wall's
## thickness and made the whole pocket read as three equally-heavy wall
## blocks rather than a refined alcove around the Plate).
const LEG_THICKNESS_MULT := 0.68
## The back wall ONLY. Kept separate from LEG_THICKNESS_MULT and capped
## below the board shell's own visual thickness (VisualWorld3D.
## BOARD_WALL_THICKNESS) — a back wall thicker than the board wall it
## butts against pokes out past the board's outer silhouette instead of
## merging into it; the legs have no such constraint since they meet
## open floor, not the perimeter.
const BACK_THICKNESS_MULT := 1.35

enum Facing { LEFT, RIGHT, UP, DOWN }

## Picks the pocket's opening direction from the Plate's position: the
## back wall goes against whichever arena edge is nearest, so the alcove
## always reads as carved out of existing architecture.
static func facing_for(plate_pos: Vector2, arena: Rect2) -> Facing:
	var to_left: float = plate_pos.x - arena.position.x
	var to_right: float = arena.end.x - plate_pos.x
	var to_top: float = plate_pos.y - arena.position.y
	var to_bottom: float = arena.end.y - plate_pos.y
	var nearest: float = min(min(to_left, to_right), min(to_top, to_bottom))
	if nearest == to_right:
		return Facing.LEFT # back wall on the right, mouth opens left.
	if nearest == to_left:
		return Facing.RIGHT
	if nearest == to_bottom:
		return Facing.UP
	return Facing.DOWN

## Builds the pocket into `parent`. `centre_offset_px` is subtracted from
## every position so callers can work in their own level-space origin.
static func build(parent: Node3D, plate_pos: Vector2, arena: Rect2,
		facing: Facing, wall_thickness_px: float, centre_offset_px: Vector2) -> void:
	var half_w: float = arena.size.x * OPENING_W_RATIO * 0.5
	var half_d: float = arena.size.y * POCKET_DEPTH_RATIO * 0.5
	var t: float = wall_thickness_px
	# Legs overrun the back by one thickness so the corner closes solidly
	# instead of leaving a notch where the three walls meet.
	var leg_len: float = half_w * 2.0 + t # recomputed below once the back is known.

	var horizontal: bool = facing == Facing.LEFT or facing == Facing.RIGHT
	var back_sign: float = 1.0 if (facing == Facing.LEFT or facing == Facing.UP) else -1.0

	# The back wall SNAPS to the arena edge whenever it would otherwise
	# land near it. Without this the pocket floated: in the hero layout the
	# Plate happens to sit close enough that the back merged into the
	# board's own wall, while a production Plate further in left a visible
	# gap behind the alcove and the whole thing read as a free-standing C.
	# Clamping also keeps the wall from poking outside the silhouette when
	# the Plate hugs an edge.
	if horizontal:
		var edge_x: float = arena.end.x if back_sign > 0.0 else arena.position.x
		var back_x: float = plate_pos.x + back_sign * half_w
		if absf(edge_x - back_x) < half_w * 1.6:
			back_x = edge_x - back_sign * t * 0.5
		back_x = clampf(back_x, arena.position.x + t * 0.5, arena.end.x - t * 0.5)
		var mouth_x: float = plate_pos.x - back_sign * half_w
		# Butt the leg against the back wall's own near face — NOT into its
		# centre. A leg and the back wall are each an independently
		# chamfered box; overlapping into the back wall's sloped inner
		# chamfer let the leg's own (nearly-flat) end poke a visible
		# triangular point up through that slope (confirmed by zooming the
		# actual render). Stopping exactly at the back wall's face avoids
		# the two tapered profiles ever having to interpenetrate.
		var back_half_t: float = t * BACK_THICKNESS_MULT * 0.5
		var leg_end_x: float = back_x - back_sign * back_half_t
		leg_len = absf(leg_end_x - mouth_x)
		var leg_mid_x: float = (leg_end_x + mouth_x) * 0.5
		for side in [-1.0, 1.0]:
			_leg(parent, Vector2(leg_len, t),
				Vector2(leg_mid_x, plate_pos.y + side * half_d), centre_offset_px)
		_back(parent, Vector2(t, half_d * 2.0 + t),
			Vector2(back_x, plate_pos.y), centre_offset_px)
		_floor_ao(parent, Rect2(
			Vector2(minf(mouth_x, back_x), plate_pos.y - half_d),
			Vector2(absf(back_x - mouth_x), half_d * 2.0)), centre_offset_px)
	else:
		var edge_y: float = arena.end.y if back_sign > 0.0 else arena.position.y
		var back_y: float = plate_pos.y + back_sign * half_w
		if absf(edge_y - back_y) < half_w * 1.6:
			back_y = edge_y - back_sign * t * 0.5
		back_y = clampf(back_y, arena.position.y + t * 0.5, arena.end.y - t * 0.5)
		var mouth_y: float = plate_pos.y - back_sign * half_w
		var back_half_t_v: float = t * BACK_THICKNESS_MULT * 0.5
		var leg_end_y: float = back_y - back_sign * back_half_t_v
		leg_len = absf(leg_end_y - mouth_y)
		var leg_mid_y: float = (leg_end_y + mouth_y) * 0.5
		for side in [-1.0, 1.0]:
			_leg(parent, Vector2(t, leg_len),
				Vector2(plate_pos.x + side * half_d, leg_mid_y), centre_offset_px)
		_back(parent, Vector2(half_d * 2.0 + t, t),
			Vector2(plate_pos.x, back_y), centre_offset_px)
		_floor_ao(parent, Rect2(
			Vector2(plate_pos.x - half_d, minf(mouth_y, back_y)),
			Vector2(half_d * 2.0, absf(back_y - mouth_y))), centre_offset_px)

static func _leg(parent: Node3D, size_px: Vector2, centre_px: Vector2, offset: Vector2) -> void:
	parent.add_child(Wall3D.build(size_px, centre_px - offset, LEG_THICKNESS_MULT, true))

static func _back(parent: Node3D, size_px: Vector2, centre_px: Vector2, offset: Vector2) -> void:
	parent.add_child(Wall3D.build(size_px, centre_px - offset, BACK_THICKNESS_MULT))

## Soft contact darkening on the pocket's own floor, hugging its three
## walls and fading toward the open mouth — without it the alcove reads
## as three boxes standing on open floor rather than a pocket actually
## carved into the board (same reasoning as Board3D's own
## FloorContactAO, scoped to the bay's footprint).
static func _floor_ao(parent: Node3D, rect_px: Rect2, offset: Vector2) -> void:
	var inset: float = minf(rect_px.size.x, rect_px.size.y) * 0.4
	var inner_rect: Rect2 = rect_px.grow(-inset)
	if inner_rect.size.x <= 0.0 or inner_rect.size.y <= 0.0:
		return
	var outer_ring := _rect_ring(rect_px, offset)
	var inner_ring := _rect_ring(inner_rect, offset)
	var ao := BoardMesh.instance(
		BoardMesh.gradient_ring(outer_ring, inner_ring, Board3D.floor_top_y,
			Color(0.24, 0.23, 0.21, 0.55), Color(0.24, 0.23, 0.21, 0.0)),
		Materials3D.floor_contact_ao(), false)
	ao.name = "PocketFloorAO"
	parent.add_child(ao)

static func _rect_ring(rect_px: Rect2, offset: Vector2) -> PackedVector2Array:
	var p: Vector2 = (rect_px.position - offset) * Geo3DUtils.UNITS_PER_PX
	var s: Vector2 = rect_px.size * Geo3DUtils.UNITS_PER_PX
	return PackedVector2Array([
		p, Vector2(p.x + s.x, p.y), Vector2(p.x + s.x, p.y + s.y), Vector2(p.x, p.y + s.y),
	])
