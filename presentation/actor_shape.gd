class_name ActorShape
extends RefCounted

## ONE shared Player/Echo silhouette + shading. Edit here, never per-file.
##
## V12: the previous version fan-triangulated from the nose and shaded each
## triangle by its own edge normal. On a SMOOTH silhouette every adjacent
## normal is nearly identical, so the result was a continuous gradient —
## i.e. a soft blob, exactly what the reference is not. A cut/faceted token
## does not have N slightly-different shades; it has TWO large planes
## meeting at a ridge, plus a small bright facet catching the light. That
## is what this draws now: a lit half, a shadow half, a ridge seam between
## them, and one crisp gem facet near the nose.

## Unit silhouette, nose toward +X, ordered nose -> +Y side -> back -> -Y
## side. Convex by construction (draw_colored_polygon is only reliable for
## convex fills), with explicit y=0 vertices at BOTH ends (index 0 nose,
## index 4 back-center) so the ridge split is a clean index slice instead
## of a polygon-clipping pass.
##
## V16: V15's first attempt spent ~70% of the body's length on one long
## straight taper to the nose — compared directly against the target that
## reads as a spike/arrowhead, not a sculptural token. Reworked so the
## widest point is reached QUICKLY (a short nose segment) and most of the
## length is a wide, near-parallel BODY — mass first, point second. Still
## few vertices / sharp angle changes (no rounded curves), just proportioned
## toward "compact token with a small point" instead of "long needle."
## V17: length:width was ~2.8:1 (0.74 wide / 2.1 long) — read as a blade/
## crystal shard, not the target's compact sculptural token (spec calls
## for 1.8-2.1:1). Pulled the nose/back in and pushed the shoulders out
## so the body reaches full width fast and stays wide, instead of tapering
## along most of its own length.
## V17 (direct target-image comparison): a symmetric point at the back
## (mirroring the nose) made the silhouette read as a hexagonal gem/
## crystal — pointed at BOTH ends — which is exactly the forbidden look.
## The reference tapers to a narrow but essentially FLAT/rounded base, not
## a second apex. Back corners (3/5) and back centre (4) are now close in
## x, so the base reads as a shallow flat edge instead of a mirrored point.
## V18 (direct target-image comparison): perfectly mirrored top/bottom
## still read as "mathematically generated," not "designed" — the +Y
## (shadow) side is now very slightly fuller than the -Y (lit) side, a
## small controlled asymmetry rather than a mirror image of itself.
const _UNIT_POINTS := [
	Vector2(0.85, 0.0),    # 0 nose (on axis) — short point, reached fast.
	Vector2(0.52, 0.48),   # 1 shoulder — the widest point, close to the nose.
	Vector2(-0.30, 0.44),  # 2 flank — near-parallel body run.
	Vector2(-0.60, 0.29),  # 3 back corner — narrow base corner, not a wide mirror of the shoulder.
	Vector2(-0.68, 0.0),   # 4 back centre — barely past the corners: a flat base, not a second apex, nudged slightly off the exact mirror point.
	Vector2(-0.58, -0.26), # 5
	Vector2(-0.29, -0.40), # 6
	Vector2(0.52, -0.44),  # 7
]

const _NOSE_INDEX := 0
const _BACK_INDEX := 4

static func body_points(r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for p in _UNIT_POINTS:
		pts.append(p * r)
	return pts

## Two large planes meeting at a ridge down the long axis. Which half is
## lit is decided ONCE from the shared light direction expressed in the
## shape's own local frame, so Player and Echo are always consistent with
## each other and with every wall bevel in the scene.
static func draw_faceted(node: CanvasItem, points: PackedVector2Array, base_color: Color) -> void:
	if points.size() < _UNIT_POINTS.size():
		return
	# -Y is "up" in local space; the shared light comes from upper-left, so
	# the -Y half is the lit plane and the +Y half is the shadow plane.
	# V18 (direct target-image comparison): reduced facet contrast — the
	# object should read as ONE navy solid first, faceted only secondarily.
	var lit := base_color.lerp(Color(1, 1, 1), 0.11)
	var shadow := base_color.lerp(Color(0, 0, 0), 0.13)

	var shadow_half := PackedVector2Array()
	for i in range(_NOSE_INDEX, _BACK_INDEX + 1):
		shadow_half.append(points[i])
	node.draw_colored_polygon(shadow_half, shadow)

	var lit_half := PackedVector2Array()
	for i in range(_BACK_INDEX, points.size()):
		lit_half.append(points[i])
	lit_half.append(points[_NOSE_INDEX])
	node.draw_colored_polygon(lit_half, lit)

	# The ridge itself — a hairline where the two planes meet. Without it
	# the two fills just abut and read as a flat two-tone sticker.
	node.draw_line(points[_NOSE_INDEX], points[_BACK_INDEX], base_color.lerp(Color(1, 1, 1), 0.30), 1.5, true)

	# V18 (direct target-image comparison): a 2.0px hard-dark contour PLUS a
	# separate white lit-edge stroke was two outlines doing the job value
	# alone should do — the reference defines the silhouette through the
	# fill's own material contrast against the floor, not a drawn line.
	# Kept only a hairline, low-contrast contour so the shape doesn't
	# antialias away at gameplay scale; the separate lit-edge stroke is gone.
	var outline := points.duplicate()
	outline.append(points[_NOSE_INDEX])
	node.draw_polyline(outline, base_color.darkened(0.22), 1.0, true)

## V16: a small dedicated APEX plane right at the nose — a real object cut
## to a point has one more small facet catching the light exactly at its
## tip, distinct from the two large body planes. Without this the nose is
## just where the two big planes meet, which is part of why the silhouette
## alone read as "arrowhead": no plane told the eye "this tip is its own
## small crafted surface."
static func draw_apex_facet(node: CanvasItem, points: PackedVector2Array, base_color: Color) -> void:
	if points.size() < _UNIT_POINTS.size():
		return
	var nose := points[_NOSE_INDEX]
	var shoulder_lit := points[points.size() - 1] # last point before nose on the lit (-Y) side.
	var shoulder_shadow := points[_NOSE_INDEX + 1] # first point after nose on the shadow (+Y) side.
	var mid := (shoulder_lit + shoulder_shadow) * 0.5
	var cut := nose.lerp(mid, 0.55)
	var pts := PackedVector2Array([nose, shoulder_lit.lerp(nose, 0.55), cut, shoulder_shadow.lerp(nose, 0.55)])
	node.draw_colored_polygon(pts, base_color.lerp(Color(1, 1, 1), 0.34))

## V17: a small manufactured inset mark, not a gem facet — the previous
## version (0.17/0.26 radii, pure-white 0.30/0.45 alpha) read as a bright
## jewel highlight, exactly the "crystal/gem" look the token must avoid.
## Halved in size and pulled back in contrast so it reads as a tiny
## engraved detail discovered on inspection, not the shape's dominant
## feature.
static func draw_facet_mark(node: CanvasItem, body_radius: float, color: Color) -> void:
	var c := Vector2(body_radius * 0.16, -body_radius * 0.14)
	var w := body_radius * 0.07
	var h := body_radius * 0.11
	var pts := PackedVector2Array([
		c + Vector2(0, -h), c + Vector2(w, 0), c + Vector2(0, h), c + Vector2(-w, 0),
	])
	node.draw_colored_polygon(pts, Color(color.r, color.g, color.b, 0.10))
	var closed := pts.duplicate()
	closed.append(pts[0])
	node.draw_polyline(closed, Color(color.r, color.g, color.b, 0.16), 1.0, true)
