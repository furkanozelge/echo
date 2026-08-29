class_name BoardMesh
extends RefCounted

## Procedural architectural mesh builder — replaces the CSG approach for
## the hero board/walls.
##
## WHY NOT CSG: a CSGCombiner can only carry ONE material across the whole
## solid, so the board's top face, inner face and outer face all rendered
## as the same albedo. Measuring dev_tools/reference/approved_target.png
## directly shows those three surfaces are NOT one lit material — they sit
## at genuinely different values (outer lip ~#E2D8CD, top face ~#787470,
## inner face ~#37383A). No single-albedo lighting setup reproduces that
## spread at a near-top-down camera, because the inner face is nearly
## edge-on to both the camera and the key light. So the surfaces are built
## as separate meshes with separate materials, which is also what removes
## the CSG triangulation/normal artifacts.
##
## NORMALS ARE SET EXPLICITLY, NEVER DERIVED FROM WINDING. Deriving them
## from triangle order meant the visible/invisible outcome depended on
## whether Geo3DUtils' rounded-rect happened to come out clockwise (it is,
## for a nonzero corner radius — but degenerates to counter-clockwise at
## radius 0) and on whatever order Geometry2D.triangulate_polygon chose.
## That silently rendered half the board inside-out. Every surface here
## knows its own normal analytically, and the materials are double-sided,
## so orientation bugs cannot come back.

## Flat horizontal ring between two nested rings at the same height (the
## wall's top face). Point i of each ring must correspond angularly.
static func flat_ring(poly_outer: PackedVector2Array, poly_inner: PackedVector2Array, y: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = poly_outer.size()
	for i in n:
		var j: int = (i + 1) % n
		var o0 := Vector3(poly_outer[i].x, y, poly_outer[i].y)
		var o1 := Vector3(poly_outer[j].x, y, poly_outer[j].y)
		var i0 := Vector3(poly_inner[i].x, y, poly_inner[i].y)
		var i1 := Vector3(poly_inner[j].x, y, poly_inner[j].y)
		_quad(st, o0, i0, i1, o1, Vector3.UP)
	return st.commit()

## Vertical band swept along a ring, from y_top down to y_bottom.
## `outward` selects which way the lit face points.
static func ring_wall(poly: PackedVector2Array, y_top: float, y_bottom: float, outward: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = poly.size()
	var sign: float = 1.0 if outward else -1.0
	for i in n:
		var j: int = (i + 1) % n
		var p: Vector2 = poly[i]
		var q: Vector2 = poly[j]
		var d: Vector2 = q - p
		if d.length() < 0.00001:
			continue
		# Horizontal outward normal for a counter-clockwise ring in (x,z).
		var normal := Vector3(d.y, 0.0, -d.x).normalized() * sign
		_quad(st,
			Vector3(p.x, y_top, p.y), Vector3(p.x, y_bottom, p.y),
			Vector3(q.x, y_bottom, q.y), Vector3(q.x, y_top, q.y), normal)
	return st.commit()

## Sloped band between two DIFFERENT rings at two different heights — the
## board's inner chamfer.
##
## This surface is what gives the board its broad dark inner band. A
## purely vertical inner face only projects to a few pixels at a
## near-top-down camera (apparent height = wall_height * sin(tilt)), so
## reproducing the target's wide dark edge that way would need either an
## implausibly tall wall or an obvious 3D-game camera angle. A steep
## inward chamfer is visible from directly above regardless of tilt, takes
## the key light at a grazing angle so it reads genuinely dark, and is
## what a real molded part would have anyway.
static func sloped_ring(poly_top: PackedVector2Array, y_top: float, poly_bottom: PackedVector2Array, y_bottom: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = poly_top.size()
	for i in n:
		var j: int = (i + 1) % n
		var a0 := Vector3(poly_top[i].x, y_top, poly_top[i].y)
		var a1 := Vector3(poly_top[j].x, y_top, poly_top[j].y)
		var b0 := Vector3(poly_bottom[i].x, y_bottom, poly_bottom[i].y)
		var b1 := Vector3(poly_bottom[j].x, y_bottom, poly_bottom[j].y)
		var edge: Vector3 = a1 - a0
		var slope: Vector3 = b0 - a0
		if edge.length() < 0.00001 or slope.length() < 0.00001:
			continue
		var normal: Vector3 = edge.cross(slope).normalized()
		# Face inward-and-up (toward the recessed floor), not outward.
		var d: Vector2 = poly_top[j] - poly_top[i]
		var inward := Vector3(-d.y, 0.0, d.x).normalized()
		if normal.dot(inward + Vector3.UP) < 0.0:
			normal = -normal
		_quad(st, a0, a1, b1, b0, normal)
	return st.commit()

## Flat ring carrying a per-vertex alpha gradient from its outer edge to
## its inner edge. Used for the baked floor/wall contact shading: a
## uniformly-tinted ring reads as a hard-edged painted band, which is
## exactly what contact occlusion must not look like.
static func gradient_ring(poly_outer: PackedVector2Array, poly_inner: PackedVector2Array, y: float,
		colour_outer: Color, colour_inner: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = poly_outer.size()
	for i in n:
		var j: int = (i + 1) % n
		var o0 := Vector3(poly_outer[i].x, y, poly_outer[i].y)
		var o1 := Vector3(poly_outer[j].x, y, poly_outer[j].y)
		var i0 := Vector3(poly_inner[i].x, y, poly_inner[i].y)
		var i1 := Vector3(poly_inner[j].x, y, poly_inner[j].y)
		_tri_c(st, o0, i0, i1, Vector3.UP, colour_outer, colour_inner, colour_inner)
		_tri_c(st, o0, i1, o1, Vector3.UP, colour_outer, colour_inner, colour_outer)
	return st.commit()

## Public so sibling builders (soft shadows) can emit gradient fans.
static func _tri_c(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, normal: Vector3,
		ca: Color, cb: Color, cc: Color) -> void:
	var geometric: Vector3 = (b - a).cross(c - a)
	var v := [a, b, c]
	var col := [ca, cb, cc]
	if geometric.dot(normal) > 0.0:
		v = [a, c, b]
		col = [ca, cc, cb]
	for k in 3:
		st.set_normal(normal)
		st.set_color(col[k])
		st.add_vertex(v[k])

## Solid horizontal cap filling a polygon at a given height (floor,
## ground plane). Fan-triangulated from the centroid, which is valid for
## the convex/rounded-rect rings used here and avoids depending on
## Geometry2D.triangulate_polygon's output order.
static func cap(poly: PackedVector2Array, y: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = poly.size()
	var centroid := Vector2.ZERO
	for p in poly:
		centroid += p
	centroid /= float(n)
	var c := Vector3(centroid.x, y, centroid.y)
	for i in n:
		var j: int = (i + 1) % n
		_tri(st, c, Vector3(poly[i].x, y, poly[i].y), Vector3(poly[j].x, y, poly[j].y), Vector3.UP)
	return st.commit()

## Offsets a closed ring along each point's own outward direction. Keeps
## the point count identical so rings stay pairable by index.
static func offset_ring(poly: PackedVector2Array, amount: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n: int = poly.size()
	for i in n:
		var prev: Vector2 = poly[(i - 1 + n) % n]
		var next: Vector2 = poly[(i + 1) % n]
		var tangent: Vector2 = (next - prev).normalized()
		var normal := Vector2(tangent.y, -tangent.x)
		out.push_back(poly[i] + normal * amount)
	return out

## Interior wall built with the same profile as the board shell: a narrow
## flat top face, a broad chamfer sloping down to the footprint, and a
## short vertical base. Returns [top_face_mesh, chamfer_mesh, base_mesh]
## so each band can take its own material.
##
## `chamfer_inset` is a single absolute distance applied to the SHORTER of
## size.x/size.z (the wall's thickness) so its top face becomes a hairline;
## the LONGER axis (the wall's length) uses a much smaller fixed inset so
## its ends stay near-flat instead of tapering into a wedge — an absolute
## inset that reads as a hairline against a short thickness reads as an
## obvious diagonal cut against a long run.
static func chamfered_box(size: Vector3, chamfer_inset: float, chamfer_drop: float) -> Array:
	var hx: float = size.x * 0.5
	var hz: float = size.z * 0.5
	var y: float = size.y
	var end_inset: float = minf(chamfer_inset, 0.05)
	var inset_x: float = chamfer_inset if hx <= hz else end_inset
	var inset_z: float = chamfer_inset if hz <= hx else end_inset
	# Floor clamp kept low (0.05, not the earlier 0.15) — a hairline top
	# face needs the thickness-axis inset to actually reach down near the
	# wall's centre; a 0.15 floor put a hard ceiling on how narrow the top
	# could ever get regardless of how large an inset callers passed.
	var cx: float = maxf(hx - inset_x, hx * 0.05)
	var cz: float = maxf(hz - inset_z, hz * 0.05)
	var drop: float = minf(chamfer_drop, y * 0.9)

	var top_ring := PackedVector2Array([
		Vector2(-cx, -cz), Vector2(cx, -cz), Vector2(cx, cz), Vector2(-cx, cz)])
	var foot_ring := PackedVector2Array([
		Vector2(-hx, -hz), Vector2(hx, -hz), Vector2(hx, hz), Vector2(-hx, hz)])

	var top_st := SurfaceTool.new()
	top_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_quad(top_st, Vector3(-cx, y, -cz), Vector3(-cx, y, cz), Vector3(cx, y, cz), Vector3(cx, y, -cz), Vector3.UP)

	# Chamfer flares OUTWARD going down, so its normals point away from
	# the wall's centre (the opposite of the board shell's inward chamfer).
	var ch_st := SurfaceTool.new()
	ch_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		var j: int = (i + 1) % 4
		var a0 := Vector3(top_ring[i].x, y, top_ring[i].y)
		var a1 := Vector3(top_ring[j].x, y, top_ring[j].y)
		var b0 := Vector3(foot_ring[i].x, y - drop, foot_ring[i].y)
		var b1 := Vector3(foot_ring[j].x, y - drop, foot_ring[j].y)
		var d: Vector2 = top_ring[j] - top_ring[i]
		var outward := Vector3(d.y, 0.0, -d.x).normalized()
		var normal: Vector3 = (a1 - a0).cross(b0 - a0).normalized()
		if normal.dot(outward + Vector3.UP) < 0.0:
			normal = -normal
		_quad(ch_st, a0, a1, b1, b0, normal)

	return [top_st.commit(), ch_st.commit(), box_sides(Vector3(size.x, y - drop, size.z))]

## Axis-aligned box top face only (interior walls' up-facing plane).
static func box_top(size: Vector3) -> ArrayMesh:
	var hx: float = size.x * 0.5
	var hz: float = size.z * 0.5
	var y: float = size.y
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_quad(st, Vector3(-hx, y, -hz), Vector3(-hx, y, hz), Vector3(hx, y, hz), Vector3(hx, y, -hz), Vector3.UP)
	return st.commit()

## Axis-aligned box vertical faces only.
static func box_sides(size: Vector3) -> ArrayMesh:
	var hx: float = size.x * 0.5
	var hz: float = size.z * 0.5
	var y: float = size.y
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_quad(st, Vector3(-hx, 0, hz), Vector3(-hx, y, hz), Vector3(hx, y, hz), Vector3(hx, 0, hz), Vector3.BACK)
	_quad(st, Vector3(hx, 0, -hz), Vector3(hx, y, -hz), Vector3(-hx, y, -hz), Vector3(-hx, 0, -hz), Vector3.FORWARD)
	_quad(st, Vector3(hx, 0, hz), Vector3(hx, y, hz), Vector3(hx, y, -hz), Vector3(hx, 0, -hz), Vector3.RIGHT)
	_quad(st, Vector3(-hx, 0, -hz), Vector3(-hx, y, -hz), Vector3(-hx, y, hz), Vector3(-hx, 0, hz), Vector3.LEFT)
	return st.commit()

## Emits a triangle whose WINDING is forced to agree with `normal`.
##
## Supplying an explicit normal is not enough on its own: these materials
## render double-sided, and for a back-facing triangle the renderer flips
## the interpolated normal, so a correct-but-back-wound face ends up lit
## as if it pointed the opposite way (this is exactly why the board's top
## faces rendered black — lit only by ambient, from behind). Comparing the
## geometric normal against the intended one and reversing when they
## disagree makes every builder below independent of ring orientation.
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, normal: Vector3) -> void:
	# Godot's front faces are wound so that the right-hand-rule normal of
	# the emitted triangle points AWAY from the side being lit (verified
	# empirically against a surface known to render lit), hence the
	# deliberately inverted-looking comparison here.
	var geometric: Vector3 = (b - a).cross(c - a)
	var v0 := a
	var v1 := b
	var v2 := c
	if geometric.dot(normal) > 0.0:
		v1 = c
		v2 = b
	st.set_normal(normal)
	st.add_vertex(v0)
	st.set_normal(normal)
	st.add_vertex(v1)
	st.set_normal(normal)
	st.add_vertex(v2)

## Public so sibling builders (floor engravings) can emit strips through
## the same winding-correcting path.
static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3) -> void:
	_tri(st, a, b, c, normal)
	_tri(st, a, c, d, normal)

static func instance(mesh: ArrayMesh, material: StandardMaterial3D, cast_shadow: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = material
	if not cast_shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
