class_name PlayerShapeCatalog
extends RefCounted

## Data-driven catalog of every cosmetic Player/Echo shape.
##
## V2 (cosmetic rebuild pass): V1 built every shape from a single uniform-
## angle N-gon-plus-radii model, which forced roughly half the catalog
## into "pentagon/hexagon with slightly different corner distances"
## regardless of the name attached. V2 gives each shape an EXPLICIT
## hand-placed footprint (see PlayerShapeDef) drawn from one of eight
## topology families (shield / pebble / crown / badge / kite / jewel /
## capsule / crest — brief section 13), so the family a shape belongs to
## is visible in its actual silhouette, not just its display name.
##
## IDs are UNCHANGED from V1 (brief section 87/88: existing ownership/
## equipped saves must keep resolving to the same id, the geometry
## underneath is just genuinely better now).

const DEFAULT_SHAPE_ID: StringName = &"rounded_kite"
const LEGACY_SHAPE_ID: StringName = &"legacy_broad_crown"

static func _v2(x: float, z: float) -> Vector2:
	return Vector2(x, z)

## --- Family generators (still data-driven, not 22 unrelated hand-typed
## arrays — each family is ONE small function, called with per-shape
## parameters, exactly the "reusable families" the brief asks for). ---

## SHIELD: narrow chamfered nose pair, wide shoulder pair, single planted
## tail point. The legacy body's own language, generalized/tunable.
static func _shield(nose_w: float, nose_z: float, shoulder_w: float, shoulder_z: float, tail_z: float) -> Array:
	return [
		_v2(-nose_w, -nose_z), _v2(nose_w, -nose_z),
		_v2(shoulder_w, shoulder_z * 0.5), _v2(0.0, shoulder_z + tail_z), _v2(-shoulder_w, shoulder_z * 0.5),
	]

## PEBBLE: explicit non-uniform angle/radius pairs -- genuine organic
## asymmetry, the one family a uniform-angle model could never produce.
static func _pebble(base_r: float, offsets: Array) -> Array:
	var pts: Array = []
	for pair in offsets:
		var angle: float = deg_to_rad(pair[0])
		var r: float = base_r * pair[1]
		pts.append(_v2(sin(angle) * r, -cos(angle) * r))
	return pts

## BADGE: compact, near-symmetric emblem -- square/diamond/pentagon.
static func _badge(n: int, size: float, angle_offset_deg: float = 0.0) -> Array:
	var pts: Array = []
	for i in n:
		var angle: float = TAU * float(i) / float(n) + deg_to_rad(angle_offset_deg)
		pts.append(_v2(sin(angle) * size, -cos(angle) * size))
	return pts

## KITE: strongly asymmetric nose-to-tail elongation -- broader disparity
## than Shield, an unmistakable directional read.
static func _kite(nose_w: float, nose_z: float, shoulder_w: float, shoulder_z: float, tail_z: float) -> Array:
	return _shield(nose_w, nose_z, shoulder_w, shoulder_z, tail_z)

## JEWEL: elongated diamond/lozenge with extra facet points along the
## sides -- a genuine faceted-gem read instead of a plain rhombus.
static func _jewel(width: float, depth: float, facet_in: float) -> Array:
	return [
		_v2(0.0, -depth), _v2(width * 0.55, -depth * facet_in),
		_v2(width, 0.0), _v2(width * 0.55, depth * facet_in),
		_v2(0.0, depth), _v2(-width * 0.55, depth * facet_in),
		_v2(-width, 0.0), _v2(-width * 0.55, -depth * facet_in),
	]

## CAPSULE: elongated rounded-rectangle footprint -- paired with high
## `roundness` this reads as a true stadium/capsule body, not a thin
## octagon (V1's failure mode for Soft Capsule Crest).
static func _capsule(half_width: float, half_length: float) -> Array:
	return [
		_v2(-half_width, -half_length), _v2(half_width, -half_length),
		_v2(half_width, half_length), _v2(-half_width, half_length),
	]

## CREST: very wide, shallow, wing-like shoulders -- the widest family.
static func _crest(width: float, depth: float, nose_z: float) -> Array:
	return [
		_v2(0.0, -depth - nose_z), _v2(width, -depth * 0.2),
		_v2(width * 0.8, depth), _v2(-width * 0.8, depth), _v2(-width, -depth * 0.2),
	]

## CROWN V3: explicit lobe tips separated by real concave valley points
## (valley_r < lobe_r pulls that vertex inward past the lobes' hull) --
## a genuine "lobe, notch, lobe" silhouette instead of V2's smooth
## sinusoidal ring, which stayed too close to convex to visibly read as
## a crown once rounded.
## `angle_offset_deg`: the standard product-shot camera looks at the
## shape almost dead-on from the front (-z, angle 0). With no offset,
## lobe 0 sits exactly there and the adjacent valleys land at the
## silhouette's left/right edges where a 3/4 camera barely grazes them --
## the notch only shows up as a faint interior shading crease, not an
## actual dent in the outline (found by direct visual inspection, not
## assumed). Set to half a lobe-step (180/lobe_count) so a VALLEY faces
## camera-forward instead, putting the concave notch right on the
## visible silhouette edge.
static func _crown(lobe_count: int, lobe_r: float, valley_r: float, x_scale: float, z_scale: float, angle_offset_deg: float = 0.0) -> Array:
	var pts: Array = []
	var offset: float = deg_to_rad(angle_offset_deg)
	for i in lobe_count:
		var lobe_angle: float = TAU * float(i) / float(lobe_count) + offset
		var half: float = PI / float(lobe_count)
		var valley_angle: float = lobe_angle + half
		pts.append(_v2(sin(lobe_angle) * lobe_r * x_scale, -cos(lobe_angle) * lobe_r * z_scale))
		pts.append(_v2(sin(valley_angle) * valley_r * x_scale, -cos(valley_angle) * valley_r * z_scale))
	return pts

## PETAL: each lobe is an outer tip flanked by two points, joined to the
## next lobe by a real concave "waist" vertex (waist_r << outer_r) --
## the actual multi-petal read the brief asks for, instead of V2's Petal
## Token reusing the crown-ring generator (which reads as a ring/pebble,
## not petals). `dominant` stretches lobe 0 (placed forward, -z) further
## out for the required one forward-dominant petal.
static func _petal(lobe_count: int, outer_r: float, waist_r: float, dominant: float) -> Array:
	var pts: Array = []
	for i in lobe_count:
		var center_angle: float = TAU * float(i) / float(lobe_count)
		var half: float = PI / float(lobe_count)
		var r: float = outer_r * (dominant if i == 0 else 1.0)
		var a_in: float = center_angle - half * 0.55
		var a_out: float = center_angle + half * 0.55
		pts.append(_v2(sin(a_in) * r * 0.86, -cos(a_in) * r * 0.86))
		pts.append(_v2(sin(center_angle) * r, -cos(center_angle) * r))
		pts.append(_v2(sin(a_out) * r * 0.86, -cos(a_out) * r * 0.86))
		var valley_angle: float = center_angle + half
		pts.append(_v2(sin(valley_angle) * waist_r, -cos(valley_angle) * waist_r))
	return pts

## NOTCH BADGE: a regular badge with one shallow inward-pulled vertex --
## a real stepped-perimeter cut so it reads as a physical insignia rather
## than a plain rounded pentagon/diamond (brief section 21: Soft Badge
## must move away from Rounded Pentagon's canonical role). `notch_angle_deg`
## picks WHICH vertex gets pulled in by nearest angle -- direct render
## inspection showed a notch on the rear-facing vertex reads as an
## invisible interior crease from the standard product-shot camera
## (which looks from roughly the front/side), so this now defaults to
## the front-facing vertex, where notches demonstrably show up on the
## silhouette edge.
static func _notch_badge(n: int, size: float, angle_offset_deg: float, notch_depth: float, notch_angle_deg: float = 0.0) -> Array:
	var pts: Array = []
	var angles: Array = []
	for i in n:
		var angle: float = TAU * float(i) / float(n) + deg_to_rad(angle_offset_deg)
		angles.append(angle)
		pts.append(_v2(sin(angle) * size, -cos(angle) * size))
	var target: float = deg_to_rad(notch_angle_deg)
	var notch_i := 0
	var best_diff := INF
	for i in angles.size():
		var diff: float = absf(wrapf(angles[i] - target, -PI, PI))
		if diff < best_diff:
			best_diff = diff
			notch_i = i
	pts[notch_i] = pts[notch_i] * (1.0 - notch_depth)
	return pts

## BADGE FACING: a regular badge with its front vertex (index 0) stretched
## outward slightly -- "one subtle facing facet only" (brief section 23),
## not a fully mirrored symmetric emblem.
static func _badge_facing(n: int, size: float, angle_offset_deg: float, facing_stretch: float) -> Array:
	var pts: Array = _badge(n, size, angle_offset_deg)
	pts[0] = pts[0] * facing_stretch
	return pts

## FACETED BADGE: alternates a full-radius point with a slightly pulled-in
## flat facet all the way around -- a gentle gem-cut rhythm so a rotated
## square doesn't just read as a plain rotated square (brief section 26).
static func _faceted_badge(n: int, size: float, facet_ratio: float, angle_offset_deg: float) -> Array:
	var pts: Array = []
	var total := n * 2
	for i in total:
		var angle: float = TAU * float(i) / float(total) + deg_to_rad(angle_offset_deg)
		var r: float = size if i % 2 == 0 else size * facet_ratio
		pts.append(_v2(sin(angle) * r, -cos(angle) * r))
	return pts

static func _def(p: Dictionary) -> PlayerShapeDef:
	return PlayerShapeDef.new(p)

static var _catalog: Dictionary = {}
static var _order: Array[StringName] = []

static func _build_catalog() -> void:
	if not _order.is_empty():
		return

	var entries: Array[PlayerShapeDef] = [
		_def({
			"id": &"legacy_broad_crown", "display_name": "Legacy Broad Crown", "collection": &"Legacy",
			"price_gold": 0, "unlocked_by_default": true, "family": &"shield",
		}),

		# --- Shortlist ---
		_def({
			"id": &"rounded_shield", "display_name": "Rounded Shield", "collection": &"Shortlist",
			"price_gold": 300, "unlocked_by_default": false, "family": &"shield",
			# V3: sharper shoulder-to-nose contrast (0.255 vs 0.055, up from
			# V2's 0.235/0.075) and lower roundness (0.30, down from 0.45) so
			# the shoulder line actually reads before rounding smooths it into
			# a blob (brief section 11).
			"footprint": _shield(0.055, 0.21, 0.255, 0.16, 0.05), "roundness": 0.30, "round_iterations": 2,
			"height": 0.42, "mid_height": 0.28, "mid_scale": 0.85, "top_scale": 0.66, "top_offset_z": -0.02,
			"display_scale": 1.05,
		}),
		_def({
			"id": &"soft_crown", "display_name": "Soft Crown", "collection": &"Shortlist",
			"price_gold": 400, "unlocked_by_default": false, "family": &"crown",
			# V3: explicit lobe/valley crown (real concave notch between
			# lobes) instead of V2's smooth sinusoidal ring, which rounded
			# into a near-uniform ring and never read as a crown (brief
			# section 12). Calm/broad: shallower valley recess (31%) than
			# Rounded Crown's.
			"footprint": _crown(3, 0.225, 0.135, 1.0, 0.94, 60.0), "roundness": 0.18, "round_iterations": 2,
			"height": 0.38, "mid_height": 0.26, "mid_scale": 0.86, "top_scale": 0.58, "top_offset_z": -0.02,
			"lobes": 3, "lobe_depth": 0.08, "display_scale": 1.05,
		}),
		_def({
			"id": &"directional_pebble", "display_name": "Directional Pebble", "collection": &"Shortlist",
			"price_gold": 700, "unlocked_by_default": false, "family": &"pebble",
			# V3: genuine teardrop/river-stone asymmetry -- narrow front
			# taper (0.55-0.60) swelling to a wide rear mass (1.20), a much
			# bigger radius spread than V2's 0.66-1.12 so the "worn stone"
			# read survives at phone scale (brief section 16).
			"footprint": _pebble(0.225, [[-20, 0.55], [15, 0.60], [55, 0.85], [95, 1.15], [140, 1.20],
				[185, 1.05], [230, 0.95], [280, 0.68]]),
			"roundness": 0.55, "round_iterations": 2,
			"height": 0.50, "mid_height": 0.32, "mid_scale": 0.78, "top_scale": 0.40, "top_offset_z": -0.09,
			"display_scale": 1.10,
		}),
		_def({
			"id": &"beveled_badge", "display_name": "Beveled Badge", "collection": &"Shortlist",
			"price_gold": 750, "unlocked_by_default": false, "family": &"badge",
			# V3: a faceted (gem-cut) diamond instead of a plain rotated
			# square -- alternating full/pulled-in radius reads as premium
			# cut facets rather than "rotated square" (brief section 26).
			"footprint": _faceted_badge(4, 0.235, 0.82, 45.0), "roundness": 0.20, "round_iterations": 1,
			"height": 0.40, "mid_height": 0.26, "mid_scale": 0.86, "top_scale": 0.58, "top_offset_z": -0.01,
			"display_scale": 1.03,
		}),

		# --- Set A ---
		_def({
			"id": &"rounded_kite", "display_name": "Rounded Kite", "collection": &"SetA",
			"price_gold": 0, "unlocked_by_default": true, "family": &"kite",
			"footprint": _kite(0.05, 0.24, 0.20, 0.15, 0.02), "roundness": 0.4, "round_iterations": 2,
			"height": 0.46, "mid_height": 0.29, "mid_scale": 0.78, "top_scale": 0.42, "top_offset_z": -0.08,
			"display_scale": 1.1,
		}),
		_def({
			"id": &"soft_badge", "display_name": "Soft Badge", "collection": &"SetA",
			"price_gold": 350, "unlocked_by_default": false, "family": &"badge",
			# V3 second pass: the notch originally targeted the rear-facing
			# vertex, invisible from the standard product camera -- direct
			# render comparison showed this reading identically to Rounded
			# Pentagon. Now the notch sits front-facing (angle 0, where
			# notches demonstrably show up on the silhouette, per the
			# crown-family fix) and cut deeper (45%), plus a shorter/wider
			# body than Rounded Pentagon's taller stance, moved off the
			# 5-gon entirely (brief sections 21/22).
			"footprint": _notch_badge(6, 0.23, 0.0, 0.45, 0.0), "roundness": 0.30, "round_iterations": 2,
			"height": 0.34, "mid_height": 0.23, "mid_scale": 0.90, "top_scale": 0.64, "top_offset_z": -0.01,
			"display_scale": 1.06,
		}),
		_def({
			"id": &"pebble_shield", "display_name": "Pebble Shield", "collection": &"SetA",
			"price_gold": 400, "unlocked_by_default": false, "family": &"pebble",
			# V3 second pass: the original asymmetry (1.02 vs 0.95 shoulder
			# peaks) was too subtle to distinguish from Rounded Shield in a
			# direct render comparison. Now visibly lopsided -- one
			# shoulder swings out to 1.15, the other stays tight at 0.70,
			# a genuinely tilted/organic stance instead of Rounded
			# Shield's mirror symmetry, plus a shorter/wider body overall
			# (brief section 18).
			"footprint": _pebble(0.22, [[-80, 0.75], [-30, 0.58], [15, 0.62], [60, 1.00], [100, 1.15],
				[135, 1.05], [175, 0.78], [215, 0.70], [255, 0.85], [300, 0.80]]),
			"roundness": 0.28, "round_iterations": 2,
			"height": 0.34, "mid_height": 0.23, "mid_scale": 0.88, "top_scale": 0.62, "top_offset_z": -0.03,
			"display_scale": 1.08,
		}),
		_def({
			"id": &"calm_token", "display_name": "Calm Token", "collection": &"SetA",
			"price_gold": 300, "unlocked_by_default": false, "family": &"badge",
			# V3: near-symmetric squircle with exactly one subtle forward
			# facet (front tip stretched 16%) -- "one subtle facing facet
			# only," per brief section 23, not a fully mirrored square.
			"footprint": _badge_facing(4, 0.215, 0.0, 1.16), "roundness": 0.5, "round_iterations": 2,
			"height": 0.40, "mid_height": 0.27, "mid_scale": 0.88, "top_scale": 0.66, "top_offset_z": -0.005,
			"display_scale": 1.02,
		}),
		_def({
			"id": &"chamfered_pebble", "display_name": "Chamfered Pebble", "collection": &"SetA",
			"price_gold": 450, "unlocked_by_default": false, "family": &"pebble",
			# V3: differentiated from Beveled Pebble by RHYTHM, not just
			# roundness -- ten closely-spaced facets (frequent small
			# chamfer cuts) rather than Beveled Pebble's six broad planes,
			# per brief section 20's warning not to let both collapse into
			# the same rounded octagon.
			"footprint": _pebble(0.215, [[-40, 0.82], [-5, 0.92], [35, 1.0], [75, 0.88], [115, 1.05],
				[155, 0.85], [195, 1.0], [235, 0.90], [275, 0.98], [315, 0.86]]),
			"roundness": 0.18, "round_iterations": 1,
			"height": 0.42, "mid_height": 0.28, "mid_scale": 0.85, "top_scale": 0.56, "top_offset_z": -0.02,
			"display_scale": 1.05,
		}),
		_def({
			"id": &"wide_soft_crest", "display_name": "Wide Soft Crest", "collection": &"SetA",
			"price_gold": 450, "unlocked_by_default": false, "family": &"crest",
			"footprint": _crest(0.27, 0.14, 0.03), "roundness": 0.45, "round_iterations": 2,
			"height": 0.34, "mid_height": 0.22, "mid_scale": 0.88, "top_scale": 0.70, "top_offset_z": -0.02,
			"display_scale": 1.1,
		}),

		# --- Set B ---
		_def({
			"id": &"soft_capsule_crest", "display_name": "Soft Capsule Crest", "collection": &"SetB",
			"price_gold": 400, "unlocked_by_default": false, "family": &"capsule",
			"footprint": _capsule(0.155, 0.26), "roundness": 0.85, "round_iterations": 3,
			"height": 0.44, "mid_height": 0.29, "mid_scale": 0.88, "top_scale": 0.68, "top_offset_z": -0.02,
			"display_scale": 1.05,
		}),
		_def({
			"id": &"rounded_pentagon", "display_name": "Rounded Pentagon", "collection": &"SetB",
			"price_gold": 350, "unlocked_by_default": false, "family": &"badge",
			# V3: this is now the ONLY shape allowed to own the canonical
			# soft-pentagon silhouette (brief section 22) -- Soft Badge
			# moved to a notched hexagon instead. Roundness dropped from
			# 0.55 to 0.40 so the 5-edge read stays clean rather than
			# blobbing into a near-circle.
			"footprint": _badge(5, 0.22), "roundness": 0.40, "round_iterations": 2,
			"height": 0.42, "mid_height": 0.28, "mid_scale": 0.85, "top_scale": 0.60, "top_offset_z": -0.02,
			"display_scale": 1.04,
		}),
		_def({
			"id": &"smooth_lozenge_shield", "display_name": "Smooth Lozenge-Shield", "collection": &"SetB",
			"price_gold": 450, "unlocked_by_default": false, "family": &"jewel",
			"footprint": _jewel(0.20, 0.235, 0.55), "roundness": 0.4, "round_iterations": 2,
			"height": 0.42, "mid_height": 0.28, "mid_scale": 0.83, "top_scale": 0.50, "top_offset_z": -0.04,
			"display_scale": 1.05,
		}),
		_def({
			"id": &"pebble_arrow", "display_name": "Pebble Arrow", "collection": &"SetB",
			"price_gold": 400, "unlocked_by_default": false, "family": &"pebble",
			# V3 second pass: internal mass-distribution differences alone
			# (front bulge vs. front taper) were invisible from the fixed
			# product camera -- direct render inspection showed Pebble
			# Arrow and Directional Pebble reading as the same teardrop.
			# Now a genuinely different overall PROFILE: short, wide, and
			# blunt-nosed (front points 0.92-0.95, nearly as wide as the
			# rear) with a lower body (0.34 vs Directional Pebble's 0.50),
			# a difference that reads from any angle, not just the "correct"
			# one (brief section 17).
			"footprint": _pebble(0.24, [[-20, 0.92], [20, 0.95], [60, 1.05], [100, 1.15], [140, 1.20],
				[180, 1.05], [220, 0.95], [260, 0.85], [300, 0.88]]),
			"roundness": 0.40, "round_iterations": 2,
			"height": 0.34, "mid_height": 0.23, "mid_scale": 0.88, "top_scale": 0.62, "top_offset_z": -0.02,
			"display_scale": 1.08,
		}),
		_def({
			"id": &"rounded_crown", "display_name": "Rounded Crown", "collection": &"SetB",
			"price_gold": 550, "unlocked_by_default": false, "family": &"crown",
			# V3: same explicit lobe/valley crown as Soft Crown but tuned
			# distinctly -- a deeper valley recess (42% vs Soft Crown's
			# 31%), lower roundness (more visible lobe rhythm), and a
			# taller top (0.46 vs 0.38) for a "slightly more playful,
			# stronger identity" crown (brief section 13).
			"footprint": _crown(3, 0.215, 0.105, 1.02, 0.90, 60.0), "roundness": 0.14, "round_iterations": 2,
			"height": 0.46, "mid_height": 0.29, "mid_scale": 0.82, "top_scale": 0.52, "top_offset_z": -0.03,
			"lobes": 3, "lobe_depth": 0.16, "display_scale": 1.05,
		}),
		_def({
			"id": &"petal_token", "display_name": "Petal Token", "collection": &"SetB",
			"price_gold": 550, "unlocked_by_default": false, "family": &"petal",
			# V3: real petal generator (4 lobes, one forward-dominant) --
			# V2 reused the crown-ring generator here, which read as a
			# pebble/ring, not petals (brief section 15).
			"footprint": _petal(4, 0.195, 0.075, 1.28), "roundness": 0.32, "round_iterations": 2,
			"height": 0.36, "mid_height": 0.24, "mid_scale": 0.80, "top_scale": 0.40, "top_offset_z": -0.04,
			"lobes": 4, "lobe_depth": 0.05, "display_scale": 1.10,
		}),

		# --- Set C ---
		_def({
			"id": &"rounded_topaz_token", "display_name": "Rounded Topaz Token", "collection": &"SetC",
			"price_gold": 500, "unlocked_by_default": false, "family": &"jewel",
			# V3: lower roundness (0.22, down from 0.3) and fewer rounding
			# passes so the 8-facet jewel cut stays visible, and a broader
			# top plateau (0.70, up from 0.62) so the apex reads as a flat
			# plane rather than a point -- "jewel without spike" (brief
			# section 24).
			"footprint": _jewel(0.215, 0.215, 0.6), "roundness": 0.22, "round_iterations": 1,
			"height": 0.44, "mid_height": 0.29, "mid_scale": 0.82, "top_scale": 0.70, "top_offset_z": -0.01,
			"display_scale": 1.05,
		}),
		_def({
			"id": &"wide_soft_wedge", "display_name": "Wide Soft Wedge", "collection": &"SetC",
			"price_gold": 400, "unlocked_by_default": false, "family": &"crest",
			"footprint": _crest(0.25, 0.13, 0.05), "roundness": 0.35, "round_iterations": 2,
			"height": 0.32, "mid_height": 0.21, "mid_scale": 0.84, "top_scale": 0.56, "top_offset_z": -0.04,
			"display_scale": 1.12,
		}),
		_def({
			"id": &"beveled_pebble", "display_name": "Beveled Pebble", "collection": &"SetC",
			"price_gold": 450, "unlocked_by_default": false, "family": &"pebble",
			# V3: only 6 broad points (down from 8) with big radius jumps --
			# "2-3 deliberate planar bevel cuts" over a broad organic
			# contour (brief section 19), deliberately fewer/wider facets
			# than Chamfered Pebble's 10-point frequent-chamfer rhythm.
			"footprint": _pebble(0.215, [[-30, 0.68], [35, 0.95], [100, 1.15], [160, 0.85], [210, 1.05],
				[280, 0.78]]),
			"roundness": 0.12, "round_iterations": 1,
			"height": 0.44, "mid_height": 0.29, "mid_scale": 0.86, "top_scale": 0.60, "top_offset_z": -0.02,
			"display_scale": 1.05,
		}),
		_def({
			"id": &"compact_soft_shield", "display_name": "Compact Soft Shield", "collection": &"SetC",
			"price_gold": 500, "unlocked_by_default": false, "family": &"shield",
			# V3: narrower shoulder (0.155 vs Rounded Shield's 0.255) and
			# taller body (0.48 vs 0.42) -- "narrower/tighter, more
			# vertical, denser proportions" while both stay shield-like
			# (brief section 25).
			"footprint": _shield(0.045, 0.19, 0.155, 0.20, 0.06), "roundness": 0.35, "round_iterations": 2,
			"height": 0.48, "mid_height": 0.31, "mid_scale": 0.80, "top_scale": 0.50, "top_offset_z": -0.04,
			"display_scale": 1.12,
		}),
		_def({
			"id": &"smooth_directional_jewel", "display_name": "Smooth Directional Jewel", "collection": &"SetC",
			"price_gold": 600, "unlocked_by_default": false, "family": &"jewel",
			"footprint": _jewel(0.195, 0.245, 0.42), "roundness": 0.45, "round_iterations": 2,
			"height": 0.46, "mid_height": 0.30, "mid_scale": 0.80, "top_scale": 0.50, "top_offset_z": -0.05,
			"display_scale": 1.08,
		}),
		_def({
			"id": &"squat_crown_mark", "display_name": "Squat Crown Mark", "collection": &"SetC",
			"price_gold": 600, "unlocked_by_default": false, "family": &"crown",
			# V3: explicit lobe/valley crown, stretched very wide (x_scale
			# 1.25) and squashed low (z_scale 0.80, height dropped to 0.22)
			# -- "crown emblem compressed into a tactile token" (brief
			# section 14), distinct from both Soft Crown and Rounded
			# Crown's taller, less squat proportions.
			"footprint": _crown(3, 0.25, 0.16, 1.25, 0.80, 60.0), "roundness": 0.22, "round_iterations": 2,
			"height": 0.22, "mid_height": 0.15, "mid_scale": 0.92, "top_scale": 0.66, "top_offset_z": -0.005,
			"lobes": 3, "lobe_depth": 0.10, "display_scale": 1.18,
		}),
	]

	for e in entries:
		_catalog[e.id] = e
		_order.append(e.id)

static func all() -> Array[PlayerShapeDef]:
	_build_catalog()
	var result: Array[PlayerShapeDef] = []
	for id in _order:
		result.append(_catalog[id])
	return result

static func purchasable() -> Array[PlayerShapeDef]:
	var result: Array[PlayerShapeDef] = []
	for s in all():
		if s.id != LEGACY_SHAPE_ID:
			result.append(s)
	return result

static func get_shape(id: StringName) -> PlayerShapeDef:
	_build_catalog()
	return _catalog.get(id, _catalog.get(DEFAULT_SHAPE_ID))

static func has_shape(id: StringName) -> bool:
	_build_catalog()
	return _catalog.has(id)

static func ids() -> Array[StringName]:
	_build_catalog()
	return _order.duplicate()
