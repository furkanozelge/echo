class_name Player3D
extends RefCounted

## Authored low-poly Player: a faceted cone on an ELLIPTICAL base whose
## apex leans up-screen.
##
## WHY AN ELLIPSE. The target's Player silhouette is ~2.3x taller than
## wide with a clear point at the top. Under a near-top-down orthographic
## camera the apparent height of an upright cone is
## (base_diameter * cos(tilt) + height * sin(tilt)), so with a circular
## base the only ways to reach that silhouette are an implausibly tall
## spire (which then throws a shadow several times too long) or an
## obviously tilted camera. Measuring the target's own Plate coin settles
## the camera question: it projects at 55x53 px, i.e. almost perfectly
## circular, so the target's tilt is only ~16 degrees.
##
## Elongating the BASE along screen-Z instead produces the tall silhouette
## directly, at a modest real height, with a correctly-sized shadow — and
## it is a legitimate sculptural form rather than a rendering trick. The
## apex is offset up-screen so it projects clear of the base outline and
## reads as a genuine point rather than a rounded teardrop.
##
## Shared with Echo3D, which reuses build_mesh() under a different
## material so Present and Past are unmistakably the same body.

## Full product convergence pass (real-gameplay measurement): the real bug
## was never this constant -- it was level_bridge_3d.gd's _sync_player()
## silently discarding whatever scale was baked in here (see that file's
## _player_base_scale doc). Once that overwrite was fixed, 3.9 alone
## already put the Player at ~21% of the interior floor's width against
## approved_target.png's own measured ~19% (dev_tools/reference/
## approved_target.png, direct crop comparison) -- i.e. this constant was
## already correctly calibrated by a prior pass; the sync bug was just
## silently discarding it. An earlier attempt at this same pass bumped
## this to 8.0 *before* noticing the sync bug was the real cause, which
## overshot the target by >2x (~43% of interior width) once the sync fix
## made the constant actually apply -- reverted back down near the
## original value. Collision radius (VisualMetrics.PLAYER_RADIUS) is
## completely untouched, this only scales the mesh LevelBridge3D positions
## on top of the real 2D position.
static var VISUAL_SCALE := 3.9

## Explicit SHIELD footprint, not a swept ellipse — see _base_ring(). A
## smooth N-gon ellipse/teardrop always puts a vertex exactly on its own
## long axis at BOTH ends (one per side count), so however narrow the
## front taper was tuned, the BACK end was still a single point too: at
## a glance the body read as a symmetric bipyramid/gem, not a standing
## token with one sharp end and one planted end. Confirmed by zooming a
## real production render — this was not a lighting illusion.
## Measured directly off a real production render against the target,
## bounding-boxing both by their actual navy pixels and normalising by
## interior floor width (not raw px, since the two boards differ in
## size): target is 8.2% of interior width / 19.0% of interior width
## tall (aspect 2.33); production came in at 12.6% / 14.9% (aspect only
## 1.19 — nearly as wide as it was tall). Narrowed X by the measured
## 0.65x and lengthened the Z/Y dimensions by the measured 1.27x below.
## Major redesign (game redesign brief, "Player is not accepted" — the
## single-cone-to-a-point silhouette read as a cursor/spearhead/arrow
## regardless of tuning, confirmed across dozens of real production
## captures this project's own history shows). Restructured from ONE
## tapered cone into a TWO-TIER faceted token — a wide base skirt tapers
## to a mid ledge (MID_RING below), which tapers again to a smaller
## peak — "Variant A/D" from the brief's own concept list ("multiple
## planar facets... compact vertical profile... not needle-like").
## Base widened and shortened relative to the old single-cone
## proportions so the footprint itself reads as compact/broad rather
## than a long spike, independent of the tiering.
## Screen-space convergence pass ("F2 Broad Crown", candidate B): the prior
## F2 body tapers to a TOP_SCALE=0.30 plateau -- under this near-top-down
## camera the visible silhouette is dominated by whatever the TOP surface
## projects, and a small pointy top reads as a thin mark/sliver from EVERY
## heading, not just the previously-blamed side-facing ones (confirmed:
## GAME_FEEL_BEFORE_AFTER's AFTER turning frame was still a sliver even
## with the 16deg tilt / damped-yaw fix, because that fix only addressed
## which facet faces the camera, not how little top-down AREA the body
## actually has to show). Widened the crown substantially (TOP_SCALE
## 0.30->0.50) and eased the taper through the mid tier (MID_SCALE
## 0.74->0.82) so more of the body's own mass survives up to the visible
## top surface, at every yaw. Shortened nose/tail reach and widened
## shoulders slightly so the footprint itself is less elongated on one
## axis -- less for the yaw-collapse (footprint aspect was already close
## to square) and more so the broader crown has a proportionate base to
## sit on rather than overhanging a still-narrow body.
const NOSE_Z := 0.175 # nose facet depth, up-screen.
const NOSE_FACET := 0.045 # chamfer half-width — cuts the tip into a small
	# flat front edge instead of one sharp point (F-family final
	# refinement pass, campaign/visual-identity continuation brief: F1's
	# nose "remains very sharp... reads like a pointed gem" in every
	# comparison render). Confirmed by direct F1-F4 comparison
	# (dev_tools/player_variants_capture.gd,
	# dev_tools/captures/campaign_redesign/PLAYER_F_FINAL_VARIANTS.png,
	# both hero-scale AND actual phone-scale cam.size=23): F2's chamfered
	# nose was the only variant that both visibly blunted the tip AND
	# kept a clear directional silhouette at true in-level size — F3's
	# rounder hex hybrid read as a nearly non-directional blob once
	# shrunk to phone scale, and F4 barely differed from the unchamfered
	# F1 at either scale.
const BACK_X := 0.225 # shoulder width — the widest point of the footprint.
const BACK_Z := 0.195 # shoulder depth.
const TAIL_Z := 0.055 # extra reach from shoulder to the planted tail point.

## The mid ledge is a scaled-down copy of the SAME base kite, concentric
## on the vertical axis — this is what turns one smooth cone into a
## genuine faceted, tiered SILHOUETTE (a real shelf a light/shadow edge
## can land on), not just a taper-rate tweak.
const MID_HEIGHT := 0.30
const MID_SCALE := 0.82

## A flat TOP plateau instead of one sharp apex point — the single
## biggest remaining "cursor/spearhead/arrow" contributor: even a
## two-tier faceted body still projects a plain outline from this
## near-top-down camera if it still tapers to one point. Truncating the
## peak into its own small flat top (a third, even-smaller ring) changes
## the actual outer silhouette envelope, not just the shading. Broad Crown
## widened this substantially (0.30->0.50): the plateau IS the surface
## this near-top-down camera actually sees most of, at every heading.
const TOP_HEIGHT := 0.46
const TOP_SCALE := 0.50
const HEIGHT := TOP_HEIGHT # kept for the diamond-placement math below, which only needs a peak Y.
const APEX_LEAN_Z := -0.06
# A small sideways lean too — a perfectly mirror-symmetric body makes the
# front-left/front-right facets near-mirror images of each other, which
# under this key light's azimuth rendered as almost NO value split
# between them (confirmed on a real render — one flat uniform triangle,
# not the target's clear light/dark facet pair). Breaking the mirror
# symmetry is also literally the "slight asymmetry" the target shows.
const APEX_LEAN_X := 0.020
const SIDES := 5

## CHAMFERED KITE footprint — F2, the final selection (see NOSE_FACET
## above): two front points forming a short flat nose facet, a shoulder
## pair (the widest point), and a single planted tail point. Five points,
## no single sharp vertex anywhere on the plan. +Z is down-screen
## (Geo3DUtils), so negative Z is the up-screen nose.
static func _base_ring() -> Array:
	return [
		Vector3(-NOSE_FACET, 0.0, -NOSE_Z),
		Vector3(NOSE_FACET, 0.0, -NOSE_Z),
		Vector3(BACK_X, 0.0, BACK_Z * 0.55),
		Vector3(0.0, 0.0, BACK_Z + TAIL_Z),
		Vector3(-BACK_X, 0.0, BACK_Z * 0.55),
	]

static func _add_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var normal: Vector3 = -(b - a).cross(c - a).normalized() # see build_mesh() note on winding.
	st.set_normal(normal)
	st.add_vertex(a)
	st.set_normal(normal)
	st.add_vertex(b)
	st.set_normal(normal)
	st.add_vertex(c)

static func build_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var base: Array = _base_ring()
	# Mid ledge: same triangle, scaled down, concentric on the vertical
	# axis (no lean applied here — the lean belongs to the apex alone,
	# same as before) — this is the real faceted "shelf" the redesign
	# adds between the base skirt and the peak.
	var mid: Array = []
	for p in base:
		mid.append(Vector3(p.x * MID_SCALE, MID_HEIGHT, p.z * MID_SCALE))
	# Small flat top ring, leaned the same way the old single apex was —
	# concentric shrink like `mid`, but offset by the lean so the top
	# still reads as facing up-screen rather than sitting dead-centre.
	var top: Array = []
	for p in base:
		top.append(Vector3(p.x * TOP_SCALE + APEX_LEAN_X, TOP_HEIGHT, p.z * TOP_SCALE + APEX_LEAN_Z))

	# Base cap (floor-facing triangle, unchanged from the original).
	for i in range(1, SIDES - 1):
		_add_tri(st, base[0], base[i + 1], base[i])

	# Lower tier: base skirt -> mid ledge, one quad (two triangles) per
	# side — this is the new facet pair a light/shadow edge can land on.
	for i in SIDES:
		var ni: int = (i + 1) % SIDES
		_add_tri(st, base[i], base[ni], mid[ni])
		_add_tri(st, base[i], mid[ni], mid[i])

	# Upper tier: mid ledge -> top ring (was mid -> single apex point).
	for i in SIDES:
		var ni: int = (i + 1) % SIDES
		_add_tri(st, mid[i], mid[ni], top[ni])
		_add_tri(st, mid[i], top[ni], top[i])

	# Flat top cap — the actual truncation; without this the top ring
	# would be an open hole instead of a cut facet.
	for i in range(1, SIDES - 1):
		_add_tri(st, top[0], top[i], top[i + 1])

	return st.commit()

## Small inset diamond on the body's up-screen face — the detail the
## target carries just below the apex.
##
## NOT a lerp along the nose->apex edge (the earlier approach). Under
## this camera's shallow ~16deg tilt, screen-vertical position is
## v = y*sin(tilt) - z*cos(tilt) — dominated by z, only lightly nudged by
## y. The nose sits at the mesh's most extreme z (-NOSE_Z, more extreme
## than the apex's own -APEX_LEAN_Z), so nose and apex land at nearly
## IDENTICAL screen height regardless of how far along that edge a point
## sits: rising in y as you approach the apex is almost exactly cancelled
## by z becoming less extreme. Confirmed empirically — every point tried
## along that edge rendered in the same spot at the visual tip, including
## the base-level nose end. A barycentric blend that pulls in the BACK
## corner (whose z is on the opposite, positive side) breaks that
## cancellation and actually moves the point down the face.
## `material` override lets Echo3D reuse this exact placement with its
## own paler material instead of duplicating the geometry.
static func _build_diamond(material: StandardMaterial3D = null) -> MeshInstance3D:
	var apex := Vector3(APEX_LEAN_X, HEIGHT, APEX_LEAN_Z)
	var nose := Vector3(0.0, 0.0, -NOSE_Z)
	var back_right := Vector3(BACK_X, 0.0, BACK_Z * 0.55) # shoulder corner.
	# Mostly toward the apex, with the remainder split toward the nose
	# (front edge) and the back corner (pulls it down-screen, breaking
	# the near-cancellation above) so it lands visibly below the tip.
	var w_apex := 0.60
	var w_nose := 0.24
	var w_back := 1.0 - w_apex - w_nose
	var pos: Vector3 = apex * w_apex + nose * w_nose + back_right * w_back
	# Sit CLEARLY on the front-right facet, not straddling the nose->apex
	# ridge — a position too close to that seam let the box's own corners
	# poke past the ridge into the LEFT facet too, splitting it into two
	# disconnected slivers instead of reading as one diamond (confirmed
	# on a real render).
	pos.x *= 1.35
	pos.z -= 0.006 # nudge just proud of the surface, toward the camera.

	var mi := MeshInstance3D.new()
	mi.name = "Diamond"
	var box := BoxMesh.new()
	var d: float = BACK_X * 0.24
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

## Faint temporal trail — a short run of small flat dots receding behind
## the Player, fading out. The target shows this as a quiet dotted line,
## never a solid streak, so each dot is its own tiny disc with its own
## alpha rather than a tapered ribbon.
const TRAIL_DOTS := 6
const TRAIL_STEP := 0.115

static func _build_trail() -> Node3D:
	var trail := Node3D.new()
	trail.name = "Trail"
	for i in TRAIL_DOTS:
		var t: float = float(i) / float(TRAIL_DOTS - 1)
		var dot := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		var r: float = lerpf(0.020, 0.011, t)
		mesh.top_radius = r
		mesh.bottom_radius = r
		mesh.height = 0.003
		mesh.radial_segments = 10
		mesh.rings = 1
		dot.mesh = mesh
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.42, 0.46, 0.56, lerpf(0.5, 0.05, t))
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.roughness = 0.95
		dot.material_override = mat
		dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# +Z is down-screen, so the trail recedes below the Player's tail.
		dot.position = Vector3(0.0, 0.004, BACK_Z + TAIL_Z + TRAIL_STEP * (i + 1))
		trail.add_child(dot)
	return trail

## Player customization pass: dispatches to either the exact original
## hand-authored mesh (legacy_broad_crown -- byte-identical, zero risk to
## the extensively-tuned pre-Market body) or the data-driven
## SoftTokenMeshFactory for every other catalog shape. Shared by both
## Player3D.build() and Echo3D.build() so Present and Past always use the
## SAME mesh for a given shape_id.
static func mesh_for_shape(shape_id: StringName) -> ArrayMesh:
	if shape_id == PlayerShapeCatalog.LEGACY_SHAPE_ID:
		return build_mesh()
	return SoftTokenMeshFactory.build_mesh(PlayerShapeCatalog.get_shape(shape_id))

static func diamond_for_shape(shape_id: StringName, material: StandardMaterial3D) -> MeshInstance3D:
	if shape_id == PlayerShapeCatalog.LEGACY_SHAPE_ID:
		return _build_diamond(material)
	var shape := PlayerShapeCatalog.get_shape(shape_id)
	if shape.accent_mode == &"none":
		return null
	return SoftTokenMeshFactory.build_diamond(shape, material)

## Cosmetic rebuild pass (screen-space calibration): some silhouettes read
## as less visually massive than others even at an identical bounding
## radius (a low squat crown vs. a tall kite, for instance). Legacy always
## returns 1.0 -- it IS the approved reference this whole system is
## calibrated against.
static func display_scale_for_shape(shape_id: StringName) -> float:
	if shape_id == PlayerShapeCatalog.LEGACY_SHAPE_ID:
		return 1.0
	return PlayerShapeCatalog.get_shape(shape_id).display_scale

static func build(material: StandardMaterial3D, with_trail: bool = true, \
		shape_id: StringName = &"", diamond_material: StandardMaterial3D = null) -> Node3D:
	if shape_id == &"":
		shape_id = PlayerShapeCatalog.DEFAULT_SHAPE_ID
	var root := Node3D.new()
	root.name = "Player3D"

	# Authored shadow instead of the real-time one — see SoftShadow3D for
	# why. Added before the body so it never z-fights the trail dots.
	# TWO overlapping pools, not one ellipse: a small dark one pinned at
	# the contact point plus a larger, fainter one pushed down-light. A
	# single radial blob reads as a decal centred under the object; the
	# pair gives the narrow-dark-core / wide-diffuse-tail falloff a real
	# studio cast shadow has. Both pools are now noticeably ELONGATED
	# (length well past 2x radius, not ~1.2x) — the earlier near-circular
	# contact pool was what made the whole shadow read as a centred blob
	# rather than a directional cast shadow even though the fainter tail
	# pool behind it was already elongated.
	# Product design phase 2 (Player shadow, direct authored pass — not
	# global lighting, per the brief's own instruction not to keep
	# touching StudioLighting3D): the tail at 4.6x reach and 0.78 opacity
	# was consistently one of the strongest shapes in every capture,
	# competing with the actual mechanic/objective in frame. Both pools
	# shortened and the tail eased back — still a real directional cast
	# shadow (never a flat centred disc), just no longer board-dominating.
	var contact := SoftShadow3D.blob(
		BACK_Z * 0.95, BACK_Z * 1.6, 0.88)
	contact.position = Vector3(0, 0.0022, 0)
	root.add_child(contact)

	var tail := SoftShadow3D.blob(
		BACK_Z * 1.2, BACK_Z * 2.6, 0.42)
	tail.position += Vector3(0, 0.0018, 0)
	root.add_child(tail)

	# Body + diamond sit under a "Presentation" wrapper so the per-shape
	# display_scale calibration (section 6/7 of the cosmetic rebuild brief)
	# only affects the cosmetic mesh itself -- shadow/trail stay on the
	# shared normalized envelope regardless of which shape is equipped.
	var presentation := Node3D.new()
	presentation.name = "Presentation"
	presentation.scale = Vector3.ONE * display_scale_for_shape(shape_id)
	root.add_child(presentation)

	var mi := MeshInstance3D.new()
	mi.name = "Body"
	mi.mesh = mesh_for_shape(shape_id)
	mi.material_override = material
	# The body no longer casts into the shadow map: its PCF penumbra was
	# the one place the dithering was unavoidable, and the blob above
	# replaces it entirely.
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	presentation.add_child(mi)
	var diamond := diamond_for_shape(shape_id, diamond_material)
	if diamond != null:
		presentation.add_child(diamond)
	if with_trail:
		root.add_child(_build_trail())
	root.scale = Vector3.ONE * VISUAL_SCALE
	return root
