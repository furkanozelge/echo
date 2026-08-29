class_name SoftTokenMeshFactory
extends RefCounted

## Reusable procedural mesh builder for every cosmetic Player/Echo shape.
##
## V2 (cosmetic rebuild pass): builds from an EXPLICIT hand-placed
## footprint (PlayerShapeDef.footprint) run through Chaikin corner-cutting
## for true rounding, instead of a single uniform-angle N-gon -- see
## PlayerShapeDef's header for why that was the root cause of "22 shapes
## reading as one polygon family."

## Chaikin corner-cutting: each edge (p, q) is replaced by two points
## partway along it (ratio/1-ratio), iteratively -- a small, well-known
## algorithm that turns a sharp hand-placed polygon into a genuinely
## rounded silhouette without arcs/Bezier/external tooling. `roundness`
## controls the cut ratio (how deep the corner is shaved per pass);
## `iterations` controls how many passes (more = smoother, closer to a
## true curve) — both are per-shape so a Badge can stay crisper than a
## Pebble.
static func _round_footprint(points: Array, roundness: float, iterations: int) -> Array:
	if roundness <= 0.001 or iterations <= 0:
		return points.duplicate()
	var ratio: float = clampf(0.12 + 0.33 * roundness, 0.05, 0.45)
	var pts: Array = points.duplicate()
	for _pass in iterations:
		var next: Array = []
		var n := pts.size()
		for i in n:
			var p: Vector2 = pts[i]
			var q: Vector2 = pts[(i + 1) % n]
			next.append(p.lerp(q, ratio))
			next.append(p.lerp(q, 1.0 - ratio))
		pts = next
	return pts

## Public: the actual rounded base-ring points (as Vector3, y=0) used for
## both the fill mesh AND Echo's wireframe, so they always trace the same
## silhouette.
static func base_footprint(shape: PlayerShapeDef) -> Array:
	var rounded: Array = _round_footprint(shape.footprint, shape.roundness, shape.round_iterations)
	var result: Array = []
	for p in rounded:
		result.append(Vector3(p.x, 0.0, p.y))
	return result

## Character rebuild pass: this triangle winding produced a normal facing
## INTO the body -- confirmed by a real capture of the whole catalog
## rendering every shape as a flat, near-black silhouette with no visible
## facet shading, receiving essentially only ambient light. player_3d.gd's
## own build_mesh() (the "legacy_broad_crown" mesh) had the identical bug,
## fixed the same way there.
static func _add_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var normal: Vector3 = -(b - a).cross(c - a).normalized()
	st.set_normal(normal)
	st.add_vertex(a)
	st.set_normal(normal)
	st.add_vertex(b)
	st.set_normal(normal)
	st.add_vertex(c)

## V3: crown notches and petal valleys need genuinely CONCAVE footprints
## (a fan from a single vertex is only valid for convex/star-shaped
## polygons and silently produces crossed/inverted triangles the moment a
## notch dips past that vertex's line of sight). Standard ear-clipping
## triangulation, run once on the base 2D footprint and reused by index
## for the top cap -- both caps share vertex order/count, and the modest
## lobe/petal modulation on top does not change which diagonals are valid
## in practice.
static func _polygon_signed_area(pts: Array) -> float:
	var area := 0.0
	var n := pts.size()
	for i in n:
		var p: Vector2 = pts[i]
		var q: Vector2 = pts[(i + 1) % n]
		area += p.x * q.y - q.x * p.y
	return area * 0.5

static func _point_in_triangle(p: Vector2, a: Vector2, b: Vector2, c: Vector2) -> bool:
	var d1: float = (p - b).cross(a - b)
	var d2: float = (p - c).cross(b - c)
	var d3: float = (p - a).cross(c - a)
	var has_neg: bool = d1 < 0.0 or d2 < 0.0 or d3 < 0.0
	var has_pos: bool = d1 > 0.0 or d2 > 0.0 or d3 > 0.0
	return not (has_neg and has_pos)

## Ear-clipping over a simple (non-self-intersecting) polygon, convex or
## concave. Returns index triples into `points_2d`. Falls back to
## whatever triangles it already found if it ever can't locate another
## ear (degenerate/near-zero-area input) rather than looping forever or
## crashing -- a slightly imperfect cap is far better than an unstable
## build.
static func _triangulate_2d(points_2d: Array) -> Array:
	var n := points_2d.size()
	if n < 3:
		return []
	var indices: Array = range(n)
	var ccw: bool = _polygon_signed_area(points_2d) > 0.0
	var triangles: Array = []
	var guard := 0
	while indices.size() > 3 and guard < n * n:
		guard += 1
		var ear_found := false
		for ii in indices.size():
			var i0: int = indices[(ii + indices.size() - 1) % indices.size()]
			var i1: int = indices[ii]
			var i2: int = indices[(ii + 1) % indices.size()]
			var a: Vector2 = points_2d[i0]
			var b: Vector2 = points_2d[i1]
			var c: Vector2 = points_2d[i2]
			var cross: float = (b - a).cross(c - a)
			var is_convex: bool = (cross > 0.0) == ccw
			if not is_convex:
				continue
			var contains_other := false
			for jj in indices:
				if jj == i0 or jj == i1 or jj == i2:
					continue
				if _point_in_triangle(points_2d[jj], a, b, c):
					contains_other = true
					break
			if contains_other:
				continue
			triangles.append([i0, i1, i2])
			indices.remove_at(ii)
			ear_found = true
			break
		if not ear_found:
			break
	if indices.size() == 3:
		triangles.append([indices[0], indices[1], indices[2]])
	return triangles

static func build_mesh(shape: PlayerShapeDef) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var base: Array = base_footprint(shape)
	var n := base.size()

	var mid: Array = []
	for p in base:
		mid.append(Vector3(p.x * shape.mid_scale, shape.mid_height, p.z * shape.mid_scale))

	var top: Array = []
	for i in n:
		var p: Vector3 = base[i]
		var angle: float = atan2(p.x, -p.z)
		var lobe_mult := 1.0
		if shape.lobes > 0:
			lobe_mult = 1.0 + shape.lobe_depth * sin(float(shape.lobes) * angle)
		var x: float = p.x * shape.top_scale * lobe_mult + shape.top_offset_x
		var z: float = p.z * shape.top_scale * lobe_mult + shape.top_offset_z
		top.append(Vector3(x, shape.height, z))

	# Base + top caps: ear-clipped from the base footprint's 2D shape so
	# genuinely concave silhouettes (crown notches, petal valleys) build
	# valid, non-self-intersecting caps instead of a naive single-vertex
	# fan (which only works for convex/star-shaped polygons).
	var base_2d: Array = []
	for p in base:
		base_2d.append(Vector2(p.x, p.z))
	var cap_tris: Array = _triangulate_2d(base_2d)
	for tri in cap_tris:
		var i0: int = tri[0]
		var i1: int = tri[1]
		var i2: int = tri[2]
		# Rounding points near a tight concave notch can land almost
		# collinear, producing a near-zero-area sliver -- it contributes no
		# visible surface, so skip it rather than emit degenerate geometry
		# (brief section 58: no z-fighting/self-intersection). Checked
		# independently per cap since base/top can differ slightly once
		# lobe modulation is applied to the top ring.
		var base_area: float = (base[i2] - base[i0]).cross(base[i1] - base[i0]).length()
		if base_area >= 0.0001:
			_add_tri(st, base[i0], base[i2], base[i1]) # base faces downward.
		var top_area: float = (top[i1] - top[i0]).cross(top[i2] - top[i0]).length()
		if top_area >= 0.0001:
			_add_tri(st, top[i0], top[i1], top[i2])
	for i in n:
		var ni: int = (i + 1) % n
		_add_tri(st, base[i], base[ni], mid[ni])
		_add_tri(st, base[i], mid[ni], mid[i])
	for i in n:
		var ni: int = (i + 1) % n
		_add_tri(st, mid[i], mid[ni], top[ni])
		_add_tri(st, mid[i], top[ni], top[i])

	return st.commit()

## Generic accent-diamond placement -- normalized envelope (fixed size
## regardless of shape, same rule as shadow/trail), positioned toward the
## shape's own nose/top for a consistent front-facing accent.
const ACCENT_ENVELOPE := 0.225

static func build_diamond(shape: PlayerShapeDef, material: StandardMaterial3D = null) -> MeshInstance3D:
	var base: Array = base_footprint(shape)
	var apex := Vector3(shape.top_offset_x, shape.height, shape.top_offset_z)
	var nose: Vector3 = base[0]
	var back: Vector3 = base[base.size() / 2]
	var w_apex := 0.60
	var w_nose := 0.24
	var w_back := 1.0 - w_apex - w_nose
	var pos: Vector3 = apex * w_apex + nose * w_nose + back * w_back
	pos.x *= 1.35
	pos.z -= 0.006

	var mi := MeshInstance3D.new()
	mi.name = "Diamond"
	var box := BoxMesh.new()
	var d: float = ACCENT_ENVELOPE * 0.24
	box.size = Vector3(d, d, d * 0.3)
	mi.mesh = box
	mi.position = pos
	mi.rotation_degrees = Vector3(-32, 0, 45)
	if material != null:
		mi.material_override = material
	else:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.60, 0.63, 0.70)
		mat.roughness = 0.45
		mat.metallic = 0.1
		mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
