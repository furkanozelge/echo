class_name Exit
extends Area2D

## V6 pass 2 (reference-driven rebuild): the reference image's Exit reads
## as a distinct badge object — a hexagonal frame with a soft radial glow
## and a resolved glyph inside — clearly "a destination," not a generic
## target ring or aperture. Replaces V4/V5's two-offset-square aperture
## (a sound idea per its own comment, but a thumbnail-scale audit this
## pass found it still read as thin and forgettable). The soft glow is
## faked with stacked, decreasing-alpha hexagons (no shader, no blur
## pass) — same trick presentation/board_frame.gd uses via StyleBoxFlat's
## shadow for the board itself.
##
## Only the current Player completes a level — collision_mask is scoped to
## the PlayerBody layer alone, so Echoes (EchoSensor layer) can never
## trigger it even if one passes through the same space.

signal player_reached

const EXIT_COLOR := Palette.SUCCESS # deeper green — stroke/glyph, kept legible against the pale floor.
const GLOW_COLOR := Palette.EXIT_MINT # pale mint — glow/fill only.
const RESOLVE_DURATION := 0.4
const GLOW_STEPS := 5

## V7: scaled up alongside Player's new 54px presentation radius — spec
## calls for Exit at ~1.5-2.5x Player size so it anchors its chamber
## instead of reading as an incidental target.
@export var radius: float = VisualMetrics.EXIT_RADIUS

var _t: float = 0.0
var _resolve_progress: float = 0.0 # 0 idle; 1 resolved (glow blooms, glyph fills solid).

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(_body: Node2D) -> void:
	if is_inside_tree():
		var tween := create_tween()
		tween.tween_property(self, "_resolve_progress", 1.0, RESOLVE_DURATION).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	player_reached.emit()

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	# Idle breathing on the glow radius only — subtle, not a spin.
	# V4.1 Reduced Motion (Phase 7): decorative only, safe to flatten to 1.0;
	## the resolve tween on arrival is a real state change and is untouched.
	var idle_breathe := 1.0 if AppSettings.settings.reduced_motion else 1.0 + 0.05 * sin(_t * 1.2)
	var r := radius

	_draw_housing(r)
	_draw_ambient_blob(r * idle_breathe)
	_draw_glow(r * idle_breathe)
	_draw_hex_frame(r)
	_draw_glyph(r)

## V10: the mint hex alone read as "a colored UI icon floating on the
## floor" — this gives it the same architectural belonging the Plate's
## housing gives the pressure pad: a charcoal faceted rim (same material
## family as the walls) that the mint chamber sits INSIDE, like a socket
## cut for it, rather than a shape drawn on top of bare floor.
func _draw_housing(r: float) -> void:
	# V16: PLANE+SEAM model, thinner and quieter than V15's full gradient
	# band — the reference's Exit frame is a LIGHT, refined rim; depth
	# should come from the recess/material relationship, not a thick
	# outline or an elaborate multi-band housing.
	# V17: pale stone frame, not graphite — spec is explicit that a dark
	# Exit border reads as a UI badge; the housing must belong to the
	# floor/ceramic material family instead of the wall's.
	var housing_r := r * 1.06
	Bevel.draw_polygon_plane(self, _hex_points, housing_r, housing_r * 0.1, housing_r * 0.14, Palette.EXIT_FRAME_DARK, Palette.EXIT_FRAME_LIGHT, 6)
	# Pale base UNDER the translucent mint layers — without this, the
	# glow/fill's alpha blends against the charcoal bezel instead of a
	# light surface and reads as a muddy dark green instead of pale mint.
	draw_colored_polygon(_hex_points(r * 1.01), Palette.SURFACE)

## V8: a single large, very-low-alpha CIRCLE underneath the hex glow
## steps — reads as soft ambient illumination bleeding past the hex's own
## edges (spec #38: "one larger translucent under-shape"), cheaper and
## softer-edged than another ring of hexagons.
func _draw_ambient_blob(r: float) -> void:
	# V9: the first version's blob (1.9x radius) read as an artificial
	# halo bigger than the Exit itself — pulled tight to the hex so the
	# glow stays localized, matching the reference's restrained bleed.
	var a := lerpf(0.04, 0.08, _resolve_progress)
	draw_circle(Vector2.ZERO, r * 1.1, Color(GLOW_COLOR.r, GLOW_COLOR.g, GLOW_COLOR.b, a))

## Soft radial glow, faked with stacked translucent hexagons rather than
## a blur shader — cheap, and matches board_frame.gd's own "no shader"
## constraint.
func _draw_glow(r: float) -> void:
	var glow_alpha := lerpf(0.08, 0.22, _resolve_progress)
	for i in GLOW_STEPS:
		var t := float(i) / float(GLOW_STEPS - 1)
		var gr := lerpf(r * 1.01, r * 1.18, t)
		var a := glow_alpha * (1.0 - t)
		draw_colored_polygon(_hex_points(gr), Color(GLOW_COLOR.r, GLOW_COLOR.g, GLOW_COLOR.b, a))

func _draw_hex_frame(r: float) -> void:
	var pts := _hex_points(r)
	# V18: softer/lighter — the reference's mint core feels translucent and
	# internally lit, not an opaque colored fill.
	var fill_alpha := lerpf(0.14, 0.34, _resolve_progress)
	# V16: a single flat fill read as "colored icon," not "soft translucent
	# material" — a shallow layered wash (slightly deeper near the rim,
	# paler toward the center) gives the mint chamber a quiet sense of
	# depth without a shader or a heavy glow.
	var wash_steps := 4
	for i in wash_steps:
		var t := float(i) / float(wash_steps - 1)
		var wr := lerpf(r, r * 0.35, t)
		var a := fill_alpha * lerpf(1.0, 0.55, t)
		draw_colored_polygon(_hex_points(wr), Color(GLOW_COLOR.r, GLOW_COLOR.g, GLOW_COLOR.b, a))
	var closed := pts.duplicate()
	closed.append(pts[0])
	# V17: a 2.0px, 0.6-0.85-alpha deep-green stroke was strong enough to
	# read as "hexagon outline" before the pale frame/mint fill registered
	# at all — the reference's own edge is delicate, carried by the frame's
	# material/depth rather than a bold line.
	# V18 (direct target-image comparison): even 1.3px/0.4-0.7 alpha still
	# read as "a hexagon outline" at a glance — the reference has no clear
	# dark stroke at all, only the frame's own material/depth. Alpha
	# roughly halved and width thinned further.
	var stroke_alpha := lerpf(0.22, 0.5, _resolve_progress)
	draw_polyline(closed, Color(EXIT_COLOR.r, EXIT_COLOR.g, EXIT_COLOR.b, stroke_alpha), 1.0, true)
	# Shared-light-system highlight: a brighter arc along the two edges
	# nearest VisualMetrics.LIGHT_DIRECTION — same consistent upper-left
	# lighting every other object in the scene now uses.
	var lit_angle := VisualMetrics.LIGHT_DIRECTION.angle()
	draw_arc(Vector2.ZERO, r, lit_angle - 0.9, lit_angle + 0.9, 8, Color(1.0, 1.0, 1.0, 0.2), 2.5, true)

func _hex_points(r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 6:
		var angle := deg_to_rad(-90.0 + 60.0 * i) # flat-top hexagon.
		pts.append(r * Vector2(cos(angle), sin(angle)))
	return pts

## V15: replaced the three-lobe leaf pictogram — at gameplay scale it read
## first as "a little icon," working against "destination object, not UI
## marker." New motif ties directly to the game's own subject: several
## thin PAST slivers (small, offset, faint — the same silhouette language
## Echo uses) converging on one solid, centered PRESENT sliver — literally
## "arrival" in this game's own visual vocabulary, not a generic pictogram.
func _draw_glyph(r: float) -> void:
	# V17 (direct target-image comparison): the reference's core motif is a
	# bold, clearly-visible mark, not a faint detail found on inspection —
	# scaled up from 0.3 and the side marks' base alpha raised so the whole
	# glyph reads immediately rather than needing the resolve tween first.
	var scale := r * 0.4
	var converge := _resolve_progress

	# V18 (direct target-image comparison): a few extremely faint larger
	# ghost traces behind the main leaves — "several temporal states
	# converging," not just three flat shapes on a single plane.
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_draw_sliver(Vector2(scale * 0.18 * side, scale * 0.08), scale * (0.95 + 0.1 * float(i)), 0.12 * side, Color(EXIT_COLOR.r, EXIT_COLOR.g, EXIT_COLOR.b, 0.08))

	for i in 3:
		if i == 1:
			continue # centre handled below, always solid.
		var side := -1.0 if i == 0 else 1.0
		var start_x := scale * 0.62 * side
		var start_y := scale * 0.3
		var pos := Vector2(start_x, start_y).lerp(Vector2.ZERO, converge)
		var a := lerpf(0.42, 0.0, converge)
		if a > 0.01:
			_draw_sliver(pos, scale * 0.72, 0.0, Color(EXIT_COLOR.r, EXIT_COLOR.g, EXIT_COLOR.b, a))
	# The resolved center sliver — always present, solid, grows slightly as
	# the others converge into it.
	var center_scale := lerpf(1.0, 1.14, converge)
	var center_alpha := lerpf(0.75, 1.0, converge)
	_draw_sliver(Vector2.ZERO, scale * center_scale, 0.0, Color(EXIT_COLOR.r, EXIT_COLOR.g, EXIT_COLOR.b, center_alpha))

## A tiny faceted sliver — the same "cut, not round" language as
## ActorShape — used for both the converging past-marks and the resolved
## center, so the Exit's own glyph shares DNA with Player/Echo instead of
## being an unrelated pictogram.
## V18 (direct target-image comparison): the sharp 4-point diamond read as
## an arrowhead/spike — the reference's motif is a soft curved leaf/petal
## shape. Built from two mirrored quadratic-bezier curves (tip to base)
## instead of straight edges, and dropped the separate stroke outline —
## the fill's own color/alpha now defines the shape, matching this pass's
## "remove outlines that only exist to define a silhouette" rule.
func _draw_sliver(center: Vector2, scale: float, angle: float, color: Color) -> void:
	var tip := Vector2(0.0, -1.0)
	var ctrl := Vector2(0.32, -0.25)
	var base := Vector2(0.0, 0.8)
	var steps := 8
	var out := PackedVector2Array()
	for i in (steps + 1):
		var t := float(i) / float(steps)
		out.append(tip.lerp(ctrl, t).lerp(ctrl.lerp(base, t), t))
	for i in (steps + 1):
		var t := float(i) / float(steps)
		var p := base.lerp(ctrl * Vector2(-1, 1), t).lerp((ctrl * Vector2(-1, 1)).lerp(tip, t), t)
		out.append(p)
	var final_pts := PackedVector2Array()
	for p in out:
		final_pts.append(center + p.rotated(angle) * scale)
	draw_colored_polygon(final_pts, color)
