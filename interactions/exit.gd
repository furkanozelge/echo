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

const EXIT_COLOR := Color(0.247, 0.478, 0.361) # DESIGN.md success #3F7A5C.
const RESOLVE_DURATION := 0.4
const GLOW_STEPS := 5

## Phase 15 (proportion discipline): scaled up alongside Player's new
## 44px presentation radius — Exit must be at least as visually strong
## as the actor arriving at it.
@export var radius: float = 70.0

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

	_draw_glow(r * idle_breathe)
	_draw_hex_frame(r)
	_draw_glyph(r)

## Soft radial glow, faked with stacked translucent hexagons rather than
## a blur shader — cheap, and matches board_frame.gd's own "no shader"
## constraint.
func _draw_glow(r: float) -> void:
	var glow_alpha := lerpf(0.05, 0.16, _resolve_progress)
	for i in GLOW_STEPS:
		var t := float(i) / float(GLOW_STEPS - 1)
		var gr := lerpf(r * 1.05, r * 1.7, t)
		var a := glow_alpha * (1.0 - t)
		draw_colored_polygon(_hex_points(gr), Color(EXIT_COLOR.r, EXIT_COLOR.g, EXIT_COLOR.b, a))

func _draw_hex_frame(r: float) -> void:
	var pts := _hex_points(r)
	var fill_alpha := lerpf(0.05, 0.22, _resolve_progress)
	draw_colored_polygon(pts, Color(EXIT_COLOR.r, EXIT_COLOR.g, EXIT_COLOR.b, fill_alpha))
	var closed := pts.duplicate()
	closed.append(pts[0])
	var stroke_alpha := lerpf(0.85, 1.0, _resolve_progress)
	draw_polyline(closed, Color(EXIT_COLOR.r, EXIT_COLOR.g, EXIT_COLOR.b, stroke_alpha), 3.5, true)
	# Shared-light-system highlight: a brighter arc along the two edges
	# nearest VisualMetrics.LIGHT_DIRECTION — same consistent upper-left
	# lighting every other object in the scene now uses.
	var lit_angle := VisualMetrics.LIGHT_DIRECTION.angle()
	draw_arc(Vector2.ZERO, r, lit_angle - 0.9, lit_angle + 0.9, 8, Color(1.0, 1.0, 1.0, 0.28), 3.0, true)

func _hex_points(r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 6:
		var angle := deg_to_rad(-90.0 + 60.0 * i) # flat-top hexagon.
		pts.append(r * Vector2(cos(angle), sin(angle)))
	return pts

## A simple three-lobe leaf/resolve glyph — "arrival," not the Player's
## own silhouette this time (the reference's glyph language is distinctly
## its own destination symbol, not a Player-shape echo). Grows from a
## thin outline at idle to a filled glyph on resolve.
func _draw_glyph(r: float) -> void:
	var scale := r * 0.34
	var alpha := lerpf(0.55, 1.0, _resolve_progress)
	var fill_alpha := lerpf(0.0, 0.9, _resolve_progress)
	var color := Color(EXIT_COLOR.r, EXIT_COLOR.g, EXIT_COLOR.b, alpha)
	var fill_color := Color(EXIT_COLOR.r, EXIT_COLOR.g, EXIT_COLOR.b, fill_alpha)
	for i in 3:
		var base_angle := deg_to_rad(-90.0 + 120.0 * i)
		var pts := _lobe_points(scale, base_angle)
		if fill_alpha > 0.01:
			draw_colored_polygon(pts, fill_color)
		var closed := pts.duplicate()
		closed.append(pts[0])
		draw_polyline(closed, color, 2.0, true)

func _lobe_points(scale: float, base_angle: float) -> PackedVector2Array:
	var tip := Vector2(cos(base_angle), sin(base_angle)) * scale
	var perp := tip.orthogonal().normalized() * scale * 0.32
	var mid := tip * 0.5
	return PackedVector2Array([Vector2.ZERO, mid + perp, tip, mid - perp])
