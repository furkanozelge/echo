extends RefCounted

## Product design phase 2 (death feedback): the 2D DeathBurst
## (presentation/death_burst.gd) was NEVER actually visible in real
## production play — it's a Node2D added under the LevelRunner, which
## LevelBridge3D.bind() sets `visible = false` on for the whole 3D
## rollout. Every real hazard death in the shipped game had zero visual
## feedback; the "pre-death"/"retry restored" QA frames looked identical
## because there was genuinely nothing in between. This is the 3D
## equivalent: a thin coral ring that expands and fades at the death
## position, restrained (no fill, no bloom, no long animation) — matches
## the 2D version's own "compact burst, retry immediately" language,
## just actually rendered by the layer real players see.

## Visual lock pass: strengthened slightly -- brief section 30 flagged the
## local ring as possibly too subtle to read confidently at phone scale.
## Larger max radius and thicker stroke; still a compact local ring, not
## a board-scale wash.
const DURATION := 0.30
const MAX_RADIUS_UNITS := 0.78
const RING_THICKNESS := 0.045

static func spawn(parent: Node3D, local_position: Vector3) -> void:
	var burst := Node3D.new()
	burst.name = "DeathBurst3D"
	burst.position = local_position
	parent.add_child(burst)

	var ring := CSGTorus3D.new()
	ring.name = "Ring"
	ring.inner_radius = 0.08
	ring.outer_radius = 0.08 + RING_THICKNESS
	ring.sides = 8
	ring.ring_sides = 16
	ring.position = Vector3(0, 0.05, 0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Materials3D.hazard_active().albedo_color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	ring.material = mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	burst.add_child(ring)

	var tween := burst.create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector3.ONE * (MAX_RADIUS_UNITS / 0.09), DURATION) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(mat, "albedo_color:a", 0.0, DURATION).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(burst.queue_free)

## Screen-space convergence pass (brief section 27): completion previously
## went straight from "Player at Exit" to the HUD card with zero world-
## space acknowledgement -- the brief wants the physical world to
## communicate success FIRST. Same expanding-ring shape as the death
## burst (proven, restrained, no particles) but mint/EXIT_MINT instead of
## coral, larger and a touch slower so it reads as a settling resolve
## rather than an impact. LevelRunner spawns this at the Exit position the
## moment level_completed fires, just before the HUD card's own tween.
const SUCCESS_DURATION := 0.42
const SUCCESS_MAX_RADIUS_UNITS := 0.95

static func spawn_success(parent: Node3D, local_position: Vector3) -> void:
	var burst := Node3D.new()
	burst.name = "SuccessPulse3D"
	burst.position = local_position
	parent.add_child(burst)

	var ring := CSGTorus3D.new()
	ring.name = "Ring"
	ring.inner_radius = 0.07
	ring.outer_radius = 0.07 + RING_THICKNESS
	ring.sides = 8
	ring.ring_sides = 16
	ring.position = Vector3(0, 0.05, 0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Palette.EXIT_MINT
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	ring.material = mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	burst.add_child(ring)

	var tween := burst.create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector3.ONE * (SUCCESS_MAX_RADIUS_UNITS / 0.09), SUCCESS_DURATION) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(mat, "albedo_color:a", 0.0, SUCCESS_DURATION).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(burst.queue_free)
