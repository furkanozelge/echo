extends Node2D

## Player must be the unambiguous visual hero (DESIGN.md hierarchy #1), but
## identity now comes from silhouette, not glow: a small solid rounded
## chevron/teardrop token, a tiny grounding shadow, and a short trail that
## only appears while moving. No rings, no halo, no idle animation — "no
## ambiguous idle movement" means the Player itself never animates when
## still.
##
## V4: Player color is now Palette.PLAYER (a cool ink-indigo), not the old
## warm charcoal — which was nearly the same hue/value as the wall color
## (#2B2622 vs #282419), a real hierarchy problem once actually compared
## side by side rather than in isolation. See presentation/palette.gd.

## V6 systemic reconstruction (Phase 8: "Player must be much stronger"):
## 30px read as "a small dark blob" once actually judged at real screen
## scale against a full board — a direct, named failure in the brief.
## PRESENTATION radius is now well above the 32px COLLISION radius
## (player/player.tscn's CircleShape2D) — the two were previously equal,
## which is exactly the "collision shape dictates visual shape" mistake
## Phase 6 calls out by name. Physics/collision is completely untouched.
@export var body_radius: float = 44.0
@export var color: Color = Palette.PLAYER

const TRAIL_LENGTH := 4
const TRAIL_MIN_SPEED := 60.0
const TRAIL_SPACING := 26.0 # px between recorded dots — discrete breadcrumbs, not a continuous smear.
const TURN_SPEED := 12.0 # rad/s smoothing toward facing direction.
const MAX_STRETCH_SPEED := 420.0 # speed at which the stretch response caps out.
const MAX_STRETCH := 0.14 # presentation-only scale delta — never affects the collider/physics.

var _trail: Array[Vector2] = [] # global positions, oldest first.
var _facing: float = 0.0 # radians; retained at rest, never spins decoratively.
var _settling: bool = false # true while settle()'s tween owns `scale` — _process() must not fight it.

func _process(delta: float) -> void:
	var body := get_parent() as CharacterBody2D
	var speed := body.velocity.length() if body != null else 0.0
	var moving := speed > TRAIL_MIN_SPEED
	# V4.1 Reduced Motion (Phase 7): the trail and squash/stretch are pure
	## decoration, never gameplay-communicating state, so they're the safe
	## things to cut — never LoopClock/hazard/collision timing.
	var reduced := AppSettings.settings.reduced_motion
	if moving and not reduced:
		var target_facing: float = body.velocity.angle()
		_facing = lerp_angle(_facing, target_facing, clampf(TURN_SPEED * delta, 0.0, 1.0))
		# V6 pass 2: record by DISTANCE, not every frame — a breadcrumb trail
		# of discrete, evenly-spaced dots (matching the reference's dotted
		# trail motif) instead of a continuous smear of overlapping circles.
		if _trail.is_empty() or body.global_position.distance_to(_trail[-1]) >= TRAIL_SPACING:
			_trail.append(body.global_position)
			if _trail.size() > TRAIL_LENGTH:
				_trail.pop_front()
	elif moving:
		_facing = body.velocity.angle() # still track facing without the trail.
	elif not _trail.is_empty():
		_trail.pop_front() # fades out quickly once stopped, never lingers idle.
	rotation = _facing
	# Kinetic squash/stretch along the facing direction — motion carries
	# personality without any gameplay-truth delay; settles back to 1.0 at rest.
	if not _settling:
		var stretch := clampf(speed / MAX_STRETCH_SPEED, 0.0, 1.0) * MAX_STRETCH
		if reduced:
			stretch = 0.0
		scale = Vector2(1.0 + stretch, 1.0 - stretch)
	queue_redraw()

## V5 Phase 10: a tiny arrival settle when the Player reaches Exit — the
## last frame of movement should not just stop dead. Called once by
## LevelRunner on level_completed(). Skipped under Reduced Motion (purely
## decorative; completion is already communicated by Exit's own resolve
## animation and the HUD's completion label).
func settle() -> void:
	if AppSettings.settings.reduced_motion or not is_inside_tree():
		return
	_settling = true
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2(1.12, 0.88), 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void: _settling = false)

func _draw() -> void:
	_draw_trail()
	_draw_shadow()
	draw_colored_polygon(_body_points(), color)
	_draw_highlight()

## V6 systemic reconstruction: ELEVATION 3 (active token) — the strongest
## contact shadow in the game, an ELLIPSE (a token resting ON a floor,
## not a circle floating above it) offset along the shared light system's
## shadow direction. Never rotates with the token — a shadow is cast by
## the world's light, not by which way the Player is facing.
func _draw_shadow() -> void:
	var offset := -VisualMetrics.LIGHT_DIRECTION * (body_radius * 0.22)
	var local_offset := offset.rotated(-rotation)
	var shadow_r := Vector2(body_radius * 0.78, body_radius * 0.5)
	_draw_ellipse(local_offset, shadow_r, Color(0, 0, 0, VisualMetrics.ELEVATION_TOKEN_SHADOW_ALPHA))

func _draw_ellipse(center: Vector2, radii: Vector2, c: Color) -> void:
	var pts := PackedVector2Array()
	var steps := 20
	for i in steps:
		var a := TAU * float(i) / float(steps)
		pts.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	draw_colored_polygon(pts, c)

## Facet highlight facing the shared light direction (upper-left) — not
## an arbitrary nose-relative offset like the previous pass. Stronger
## than before (Phase 8's "strong visual mass"), still a single flat
## polygon — no gradient texture, no extra draw pass cost.
func _draw_highlight() -> void:
	var r := body_radius
	var lit := VisualMetrics.LIGHT_DIRECTION * r * 0.4
	var pts := PackedVector2Array([
		lit + Vector2(r * 0.28, -r * 0.05),
		lit + Vector2(r * 0.02, r * 0.22),
		lit + Vector2(-r * 0.2, -r * 0.02),
		lit + Vector2(r * 0.05, -r * 0.26),
	])
	draw_colored_polygon(pts, Color(1.0, 1.0, 1.0, VisualMetrics.ELEVATION_TOKEN_HIGHLIGHT_ALPHA))

## Discrete breadcrumb dots, not a continuous fading smear — see
## TRAIL_SPACING in _process().
func _draw_trail() -> void:
	var origin := global_position
	var count := _trail.size()
	for i in range(count):
		var t := float(i + 1) / float(count + 1) # 0 (oldest) .. ~1 (newest)
		var offset: Vector2 = (_trail[i] - origin).rotated(-rotation)
		var r := body_radius * lerpf(0.08, 0.16, t)
		var a := lerpf(0.15, 0.4, t)
		draw_circle(offset, r, Color(color.r, color.g, color.b, a))

## V6 (visual rebuild), second pass: the first flat-backed/single-notch
## revision of this shape had a real, serious problem caught only by
## actually zooming into a real screenshot at gameplay scale (not by code
## review) — a sharp symmetric nose plus a flat back reads exactly as a
## "play"/media chevron, one of a small number of silhouettes this
## rebuild's own brief explicitly prohibits by name. Fixed by (1)
## blunting the nose into a short flat facet instead of a single spike —
## play/media icons are always a clean point, this now is not — and
## (2) breaking top/bottom symmetry (the two shoulders and the notch
## position all differ top vs. bottom), which a symmetric arrow can never
## do. Still directional, still faceted, still no primitive-shape
## equivalent. Same point set reused by EchoVisual._body_points() (same
## DNA, different draw treatment) and Exit's resolving core — keep all in
## sync if this ever changes again.
func _body_points() -> PackedVector2Array:
	var r := body_radius
	return PackedVector2Array([
		Vector2(r * 0.95, r * 0.28), # nose, upper corner (blunt facet, not a spike)
		Vector2(r * 0.95, -r * 0.28), # nose, lower corner
		Vector2(r * 0.25, -r * 0.78), # lower shoulder
		Vector2(-r * 0.55, -r * 0.6), # lower back corner
		Vector2(-r * 0.22, 0.0), # carved notch, off-center toward the nose
		Vector2(-r * 0.55, r * 0.6), # upper back corner
		Vector2(r * 0.15, r * 0.68), # upper shoulder — deliberately NOT the mirror of the lower one
	])
