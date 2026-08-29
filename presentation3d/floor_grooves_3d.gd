class_name FloorGrooves3D
extends RefCounted

## Machined floor engravings — the faint channel network the target shows
## sweeping through the lower chamber.
##
## Built as paired hairline RIBBONS rather than drawn lines: a real
## engraved channel reads because it has a recessed shadow edge next to a
## light-catching edge, and that pair is what makes it look cut into the
## stone instead of printed on it. Each ribbon is its own flat strip
## sitting a hair above the floor cap (never coplanar with it — coplanar
## geometry z-fights and produces exactly the shimmering the floor was
## just cleaned of).
##
## Geometry follows the target: from just below the Door the pair
## descends nearly parallel, diverges, sweeps broadly outward, then
## curves back inward around the Exit. Deliberately NOT the closed
## teardrop the legacy 2D version kept collapsing into.

const RIBBON_WIDTH := 2.3 # px, in level space.
const RIBBON_GAP := 3.2
const SEGMENTS := 44
## Sits above the floor by more than the floor's own offset from the wall
## strip, so the ribbons never end up coplanar with anything.
const LIFT := 0.006

static func build(arena: Rect2, divider_y: float, gap_center_x: float, exit_pos: Vector2, arena_center: Vector2) -> Node3D:
	var root := Node3D.new()
	root.name = "FloorGrooves3D"

	var cx: float = gap_center_x
	var w: float = arena.size.x
	var top_y: float = divider_y + w * 0.03
	# Run the pair all the way to the bottom wall and past the Exit on
	# either side. Ending them AT the Exit made the two curves meet there
	# and close the composition into a lens.
	var bottom_y: float = arena.position.y + arena.size.y
	# The target's pair uses the FULL width of the lower chamber before
	# turning back in; at 0.305 ours turned inward early and enclosed a
	# small central loop instead of the broad vase the reference draws.
	var spread: float = w * 0.435

	# The two main channels must stay OPEN at both ends. Starting them
	# almost on the centreline and ending them almost on the Exit made the
	# pair meet top and bottom, closing into a teardrop/heart — the exact
	# read the legacy 2D grooves kept collapsing into. Offsetting both
	# ends keeps them as two separate sweeping seams.
	for side in [-1.0, 1.0]:
		var p0 := Vector2(cx + side * w * 0.045, top_y)
		var p1 := Vector2(cx + side * spread, top_y + (bottom_y - top_y) * 0.34)
		var p2 := Vector2(cx + side * spread * 1.02, top_y + (bottom_y - top_y) * 0.78)
		var p3 := Vector2(exit_pos.x + side * w * 0.145, bottom_y)
		# Full-strength (1.0, the default) read as bright drawn lines
		# against the target's barely-there sweeps — a real machined
		# seam is felt more than seen. Muted toward the floor tone.
		_add_channel(root, _bezier(p0, p1, p2, p3), arena_center, 0.55)

	# Short branch channels peeling toward each side wall, so the lower
	# chamber reads as a network of seams rather than one enclosing shape.
	var branch_y: float = top_y + (bottom_y - top_y) * 0.30
	for side in [-1.0, 1.0]:
		var b0 := Vector2(cx + side * spread * 0.62, branch_y)
		var b1 := Vector2(cx + side * spread * 1.02, branch_y + w * 0.05)
		var b2 := Vector2(arena.position.x + (w * 0.055 if side < 0.0 else w * 0.945), branch_y + w * 0.15)
		_add_channel(root, _bezier(b0, b1, b1, b2), arena_center, 0.32)

	# Faint upper-chamber panel seams. The target's are short quarter-turns
	# tucked into the top corners — a single long arc spanning the whole
	# chamber (the earlier version) read as a drawn line across the floor
	# instead of a panel join.
	var corner_r: float = w * 0.26
	var up_y: float = arena.position.y + arena.size.y * 0.055
	for side in [-1.0, 1.0]:
		var c0 := Vector2(cx + side * w * 0.44, up_y + corner_r * 1.15)
		var c1 := Vector2(cx + side * w * 0.44, up_y)
		var c2 := Vector2(cx + side * (w * 0.44 - corner_r), up_y)
		_add_channel(root, _bezier(c0, c1, c1, c2), arena_center, 0.15)

	return root

static func _bezier(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in (SEGMENTS + 1):
		var t: float = float(i) / float(SEGMENTS)
		var u: float = 1.0 - t
		var p: Vector2 = p0 * (u * u * u) + p1 * (3.0 * u * u * t) + p2 * (3.0 * u * t * t) + p3 * (t * t * t)
		pts.push_back(p)
	return pts

## `strength` fades a channel toward the floor tone. The upper panel
## seams use it: in the target those joins are almost subliminal, while
## the lower chamber's machining is meant to be findable.
static func _add_channel(root: Node3D, path: PackedVector2Array, arena_center: Vector2,
		strength: float = 1.0) -> void:
	var floor_tone := Color(0.752, 0.726, 0.676)
	var dark := Materials3D.groove_dark()
	var light := Materials3D.groove_light()
	dark.albedo_color = floor_tone.lerp(dark.albedo_color, strength)
	light.albedo_color = floor_tone.lerp(light.albedo_color, strength)
	root.add_child(BoardMesh.instance(
		_ribbon(path, arena_center, -RIBBON_GAP * 0.5, RIBBON_WIDTH, LIFT), dark, false))
	root.add_child(BoardMesh.instance(
		_ribbon(path, arena_center, RIBBON_GAP * 0.5, RIBBON_WIDTH, LIFT * 1.4), light, false))

static func _ribbon(path: PackedVector2Array, arena_center: Vector2, offset_px: float, width_px: float, lift: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var y: float = Board3D.floor_top_y + lift
	var n: int = path.size()
	for i in range(n - 1):
		var a: Vector2 = path[i]
		var b: Vector2 = path[i + 1]
		var dir: Vector2 = (b - a).normalized()
		if dir.length() < 0.5:
			continue
		var nrm := Vector2(-dir.y, dir.x)
		var a_in: Vector2 = a + nrm * (offset_px - width_px * 0.5) - arena_center
		var a_out: Vector2 = a + nrm * (offset_px + width_px * 0.5) - arena_center
		var b_in: Vector2 = b + nrm * (offset_px - width_px * 0.5) - arena_center
		var b_out: Vector2 = b + nrm * (offset_px + width_px * 0.5) - arena_center
		BoardMesh._quad(st,
			Geo3DUtils.point_to_3d(a_in, y), Geo3DUtils.point_to_3d(a_out, y),
			Geo3DUtils.point_to_3d(b_out, y), Geo3DUtils.point_to_3d(b_in, y), Vector3.UP)
	return st.commit()
