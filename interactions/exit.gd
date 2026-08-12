class_name Exit
extends Area2D

## V4 redesign: replaces the old plain concentric-circle "target/bullseye"
## (explicitly called out as generic-technical-target imagery, not the
## editorial-geometric destination language the product target calls for)
## with an APERTURE — two square frames, offset in rotation, that read as
## slightly "unresolved" at idle and align cleanly into one shape the
## instant the Player arrives. The idle misalignment IS the idle motion
## cue (DESIGN.md: "motion, not light, carries personality") — no glow,
## no bloom, no pulsing ring.
##
## Only the current Player completes a level — collision_mask is scoped to
## the PlayerBody layer alone, so Echoes (EchoSensor layer) can never
## trigger it even if one passes through the same space.

signal player_reached

const EXIT_COLOR := Color(0.247, 0.478, 0.361) # DESIGN.md success #3F7A5C.
const IDLE_OFFSET_DEGREES := 14.0 # how far the two frames sit apart at rest.
const RESOLVE_DURATION := 0.4

## V6 (visual rebuild): Exit was the single least-visible object in a
## thumbnail-scale audit of this pass's BEFORE screenshots — a thin
## 3px-stroke frame at 46px radius all but disappeared against a full
## board. This is meant to be a signature, screenshot-worthy object
## (Phase 43), so both scale and stroke weight go up, and the idle state
## now carries a faint fill (not stroke-only) so it reads as a real mass,
## not a wireframe.
@export var radius: float = 58.0

var _t: float = 0.0
var _resolve_progress: float = 0.0 # 0 idle (frames offset); 1 resolved (frames aligned + filled).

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
	# Idle breathing narrows the offset slightly — subtle, not a spin.
	# V4.1 Reduced Motion (Phase 7): decorative only, safe to flatten to 1.0;
	## the resolve tween on arrival is a real state change and is untouched.
	var idle_breathe := 1.0 if AppSettings.settings.reduced_motion else 1.0 + 0.06 * sin(_t * 1.2)
	var offset_deg: float = lerpf(IDLE_OFFSET_DEGREES * idle_breathe, 0.0, _resolve_progress)
	var r := radius

	_draw_square_frame(r, deg_to_rad(offset_deg / 2.0))
	_draw_square_frame(r * 0.72, deg_to_rad(-offset_deg / 2.0))

	# V5 Part P: the resolving core is now the Player's own faceted
	# silhouette (not a generic circle) — the destination literally takes
	# the Player's shape as it resolves, "Player settles into destination"
	# rather than an abstract dot appearing. Same point set as
	# PlayerVisual._body_points(), scaled down; kept as a short local copy
	# for the same reason those two already are (different draw treatment).
	if _resolve_progress > 0.0:
		var scale := r * 0.4 * _resolve_progress
		# Same silhouette family as PlayerVisual/EchoVisual — the destination
		# literally takes the Player's shape as it resolves.
		var pts := PackedVector2Array([
			Vector2(0.95, 0.28), Vector2(0.95, -0.28), Vector2(0.25, -0.78),
			Vector2(-0.55, -0.6), Vector2(-0.22, 0.0), Vector2(-0.55, 0.6), Vector2(0.15, 0.68),
		])
		for i in pts.size():
			pts[i] *= scale
		draw_colored_polygon(pts, Color(EXIT_COLOR.r, EXIT_COLOR.g, EXIT_COLOR.b, _resolve_progress))

func _draw_square_frame(size: float, angle: float) -> void:
	var half := size * 0.62
	var pts := PackedVector2Array([
		Vector2(-half, -half), Vector2(half, -half), Vector2(half, half), Vector2(-half, half), Vector2(-half, -half),
	])
	for i in pts.size():
		pts[i] = pts[i].rotated(angle)
	# Idle fill gives the aperture real mass instead of reading as a
	# wireframe at a glance — still clearly "unresolved" via the two-frame
	# offset, just no longer nearly invisible in a thumbnail.
	var fill_alpha: float = lerpf(0.05, 0.0, _resolve_progress)
	draw_colored_polygon(pts, Color(EXIT_COLOR.r, EXIT_COLOR.g, EXIT_COLOR.b, fill_alpha))
	var alpha: float = lerpf(0.9, 1.0, _resolve_progress)
	draw_polyline(pts, Color(EXIT_COLOR.r, EXIT_COLOR.g, EXIT_COLOR.b, alpha), 4.0, true)
