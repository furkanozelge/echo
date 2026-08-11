extends Node2D

## Same silhouette/family as the Player (DESIGN.md: never a rainbow of
## distinct Echo colors), clearly secondary through treatment rather than
## glow: an OUTLINE of the Player's token shape (not a solid fill) at
## reduced opacity, with a slow, subtle opacity breathing standing in for
## "temporal" — no rings, no halo, no pulse animation beyond that.

@export var body_radius: float = 30.0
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

func _draw() -> void:
	var breathe := 0.85 + 0.15 * sin(_t * 1.6)
	var appear := 1.0 - pow(1.0 - _materialize_t, 3.0)
	var pts := _body_points()
	var closed := pts.duplicate()
	closed.append(pts[0])
	var age := lerpf(AGE_ALPHA_FLOOR, 1.0, age_alpha_scale)
	draw_polyline(closed, Color(color.r, color.g, color.b, color.a * breathe * appear * age), outline_width, true)

## Identical construction to PlayerVisual's token silhouette — kept as a
## short local copy rather than a shared dependency, since the two draw
## calls differ (fill vs. outline) and the shape is only ~15 lines.
func _body_points() -> PackedVector2Array:
	var r := body_radius
	var pts: PackedVector2Array = []
	pts.append(Vector2(r * 1.2, 0.0))
	pts.append(Vector2(r * 0.3, r * 0.92))
	var back_center := Vector2(-r * 0.22, 0.0)
	var back_r := r * 0.8
	var steps := 10
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		var angle: float = lerp(PI * 0.62, PI * 1.38, t)
		pts.append(back_center + back_r * Vector2(cos(angle), sin(angle)))
	pts.append(Vector2(r * 0.3, -r * 0.92))
	return pts
