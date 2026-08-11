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

@export var body_radius: float = 30.0
@export var color: Color = Palette.PLAYER

const TRAIL_LENGTH := 5
const TRAIL_MIN_SPEED := 60.0
const TURN_SPEED := 12.0 # rad/s smoothing toward facing direction.
const SHADOW_OFFSET := Vector2(3.0, 5.0) # fixed world-space offset, never rotates with the token.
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

func _draw_shadow() -> void:
	var local_offset := SHADOW_OFFSET.rotated(-rotation)
	draw_circle(local_offset, body_radius * 0.82, Color(0.0, 0.0, 0.0, 0.08))

func _draw_trail() -> void:
	var origin := global_position
	var count := _trail.size()
	for i in range(count):
		var t := float(i + 1) / float(count + 1) # 0 (oldest) .. ~1 (newest)
		var offset: Vector2 = (_trail[i] - origin).rotated(-rotation)
		var r := body_radius * lerpf(0.2, 0.55, t)
		var a := lerpf(0.0, 0.16, t)
		draw_circle(offset, r, Color(color.r, color.g, color.b, a))

## V5 Part C: faceted cut-token pointing along local +X — a sharp nose and
## a concave notch at the back, all straight edges. Replaces the old
## rounded teardrop, which read as a soft blob rather than a designed
## object once actually compared against real world geometry (screenshot
## review this pass). Still identifiable by silhouette alone, still no
## literal character/arrow-cursor/spaceship — just a more deliberate,
## faceted shape. This exact point set is also reused by
## EchoVisual._body_points() (same DNA) and by PLATE_MOTIF-style
## actor-cavity marks — keep the three in sync if this ever changes again.
func _body_points() -> PackedVector2Array:
	var r := body_radius
	return PackedVector2Array([
		Vector2(r * 1.3, 0.0), # nose
		Vector2(r * 0.35, r * 0.85), # right shoulder
		Vector2(-r * 0.15, r * 0.5), # right notch-in
		Vector2(-r * 0.6, 0.0), # concave back point
		Vector2(-r * 0.15, -r * 0.5), # left notch-in
		Vector2(r * 0.35, -r * 0.85), # left shoulder
	])
