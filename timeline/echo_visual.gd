extends Node2D

const ActorShape = preload("res://presentation/actor_shape.gd")

## Same silhouette/family as the Player (DESIGN.md: never a rainbow of
## distinct Echo colors), clearly secondary through treatment rather than
## glow: an OUTLINE of the Player's token shape (not a solid fill) at
## reduced opacity, with a slow, subtle opacity breathing standing in for
## "temporal" — no rings, no halo, no pulse animation beyond that.

## Matches PlayerVisual's new scale (Phase 8/9: same crafted token, scaled
## consistently) — a smaller Echo next to a bigger Player would read as a
## different, weaker object rather than "the same self, historically."
@export var body_radius: float = VisualMetrics.PLAYER_RADIUS
@export var color: Color = Color(Palette.PLAYER.r, Palette.PLAYER.g, Palette.PLAYER.b, Palette.ECHO_ALPHA)
@export var outline_width: float = 2.5

## V4.3 Phase 16: age hierarchy — 1.0 for the newest Echo, fading toward
## AGE_ALPHA_FLOOR for older ones (see LevelRunner._refresh_echo_age_
## hierarchy()). Never reaches 0 — an older Echo stays visible, just quieter.
var age_alpha_scale: float = 1.0
const AGE_ALPHA_FLOOR := 0.55

const TURN_SPEED := 8.0
const MATERIALIZE_DURATION := 0.22 # DESIGN.md loop-reset feedback window (0.15-0.25s).

var _t: float = 0.0
var _facing: float = 0.0
var _prev_position: Vector2 = Vector2.ZERO
var _has_prev: bool = false
var _materialize_t: float = 1.0 # 1.0 = settled; 0.0 on fresh appearance, ramps back up.

## "My previous movement just became another actor" should read as a
## motion event, not a value change — a quick settle-in pop + fade rather
## than a glow, so the signature Echo moment stays inside DESIGN.md's
## "motion over light" rule.
func materialize() -> void:
	# V4.1 Reduced Motion (Phase 7): skip the scale-pop, keep the Echo's
	## appearance itself as the state cue (it's already a real state change —
	## a new actor exists at a specific position — independent of the pop).
	_materialize_t = 1.0 if AppSettings.settings.reduced_motion else 0.0

func _process(delta: float) -> void:
	_t += delta
	var current: Vector2 = global_position
	if _has_prev:
		var delta_pos: Vector2 = current - _prev_position
		if delta_pos.length() > 1.0:
			_facing = lerp_angle(_facing, delta_pos.angle(), clampf(TURN_SPEED * delta, 0.0, 1.0))
	_prev_position = current
	_has_prev = true
	rotation = _facing
	if _materialize_t < 1.0:
		_materialize_t = minf(_materialize_t + delta / MATERIALIZE_DURATION, 1.0)
		var settle := 1.0 - pow(1.0 - _materialize_t, 3.0) # ease-out
		scale = Vector2.ONE * lerpf(1.5, 1.0, settle)
	queue_redraw()

## V6 (visual rebuild): "past self," not "transparent clone" or ghost.
## Previously a scaled-down inner copy of the same outline (Phase 13's
## brief specifically asks for a REGISTRATION-offset trace, closer to a
## misprint than a shrunk duplicate). The newest Echo now draws a second
## contour at the SAME scale but nudged along its own facing direction —
## like a print slightly out of register with itself — which reads as
## "this shape a moment in time away" rather than "this shape, but
## smaller." Older Echoes (age_alpha_scale below the threshold) drop the
## second contour so 2-3 Echoes stay readable rather than a field of
## doubled outlines.
const DOUBLE_CONTOUR_AGE_THRESHOLD := 0.5
const REGISTRATION_OFFSET := 5.0 # px, along -facing (trailing behind, not centered).

## V11: a single registration-offset trace read closer to "two outlines"
## than "a temporal smear" once judged against the Player's own strong
## presence in a real contact-sheet comparison. A short fan of 3
## progressively fainter/farther-offset contours reads as residue
## trailing behind a moment in time, not a doubled line — and the
## outline itself is now thinner than the Player ever draws, so Echo
## reads as structurally lighter-weight, not just lower-opacity.
const TRACE_STEPS := 3
const TRACE_STEP_OFFSET := 4.0

func _draw() -> void:
	var breathe := 0.85 + 0.15 * sin(_t * 1.6)
	var appear := 1.0 - pow(1.0 - _materialize_t, 3.0)
	var age := lerpf(AGE_ALPHA_FLOOR, 1.0, age_alpha_scale)
	var final_alpha := color.a * breathe * appear * age
	_draw_halo(final_alpha)
	_draw_imprint(final_alpha)
	var pts := _body_points()
	if age_alpha_scale >= DOUBLE_CONTOUR_AGE_THRESHOLD:
		for i in range(TRACE_STEPS, 0, -1):
			var back := Vector2(-REGISTRATION_OFFSET - TRACE_STEP_OFFSET * i, 0.0)
			var trace := PackedVector2Array()
			for p in pts:
				trace.append(p + back)
			trace.append(trace[0])
			var t_alpha := final_alpha * lerpf(0.05, 0.3, 1.0 - float(i) / float(TRACE_STEPS))
			draw_polyline(trace, Color(color.r, color.g, color.b, t_alpha), outline_width * 0.55, true)
	var closed := pts.duplicate()
	closed.append(pts[0])
	draw_polyline(closed, Color(color.r, color.g, color.b, final_alpha), outline_width * 0.8, true)

## V6 systemic reconstruction (Phase 9/25): "incomplete contact shadow" —
## a Player casts a real ellipse shadow (see PlayerVisual._draw_shadow);
## an Echo only leaves a faint, mostly-transparent OUTLINE of that same
## shadow shape, never a filled one. This is the concrete difference
## between "solid material, present" and "trace material, historical."
func _draw_imprint(alpha: float) -> void:
	var r := Vector2(body_radius * 0.7, body_radius * 0.42)
	var offset := -VisualMetrics.LIGHT_DIRECTION * (body_radius * 0.2)
	var pts := PackedVector2Array()
	var steps := 18
	for i in steps:
		var a := TAU * float(i) / float(steps)
		pts.append(offset + Vector2(cos(a) * r.x, sin(a) * r.y))
	pts.append(pts[0])
	draw_polyline(pts, Color(0, 0, 0, alpha * 0.12), 1.2, true)

## V11: the dashed ring read as a UI marker/selection-reticle once
## compared directly against the Player's own material — replaced with a
## soft stacked-alpha bleed (same technique board_frame.gd/exit.gd use
## for their own glows), so an Echo reads as a quiet field of temporal
## presence fading outward, not a bounded icon with a dotted border.
const HALO_STEPS := 4
const HALO_RADIUS_SCALE := 1.5

func _draw_halo(alpha: float) -> void:
	for i in HALO_STEPS:
		var t := float(i) / float(HALO_STEPS - 1)
		var r := lerpf(body_radius * 0.55, body_radius * HALO_RADIUS_SCALE, t)
		var a := alpha * lerpf(0.1, 0.015, t)
		draw_circle(Vector2.ZERO, r, Color(color.r, color.g, color.b, a))

## Same silhouette as PlayerVisual — both now delegate to the shared
## ActorShape point set (presentation/actor_shape.gd); this draw call
## still differs (outline vs. fan-fill), which is why it stays local.
func _body_points() -> PackedVector2Array:
	return ActorShape.body_points(body_radius)
