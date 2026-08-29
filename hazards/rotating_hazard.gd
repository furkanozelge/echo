class_name RotatingHazard
extends Node2D

## Deterministic ROTATING hazard: angle is a pure function of the
## authoritative tick (linear rotation, no easing, no randomness) — driven
## once per physics tick via set_tick(), same pattern as TimedLaser/
## MovingLaser. New temporal decision vs. MovingLaser: ANGLE + POSITION +
## TIME together — the danger sweeps around a fixed pivot rather than back
## and forth along a line, so "which side is safe" keeps changing shape,
## not just position. Deliberately slow (a full revolution takes several
## seconds) so planning matters more than reflex, per design policy.
##
## arm_count = 2 places a second arm directly opposite the first (180
## degrees out of phase) — still one pivot, one rotation, no extra state.

signal player_killed

@export var arm_length: float = 220.0
@export var arm_width: float = 20.0
@export var arm_count: int = 1 # 1 or 2.
@export var period_ticks: int = 360 # 6s @ 60 ticks/s per full revolution.

const ACTIVE_COLOR := Color(0.82, 0.322, 0.29, 0.95) # DESIGN.md hazard #D1524A.
const PIVOT_COLOR := Palette.WALL # ink, reads as machinery, not a threat itself.
const SWEEP_HINT_COLOR := Color(0.82, 0.322, 0.29, 0.08) # V4.3: faint danger-zone ring, not a full overlay.

var _t: float = 0.0

func _ready() -> void:
	for i in arm_count:
		var arm := Area2D.new()
		arm.name = "Arm%d" % i
		arm.collision_layer = 8 # Hazard.
		arm.collision_mask = 2 # PlayerBody only — Echo-immune by construction, same as TimedLaser.
		arm.rotation = (TAU / arm_count) * i # 2nd arm sits opposite the 1st; both share self's rotation.
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(arm_length, arm_width)
		shape.shape = rect
		shape.position = Vector2(arm_length / 2.0, 0.0)
		arm.add_child(shape)
		arm.body_entered.connect(func(_b: Node2D) -> void: player_killed.emit())
		add_child(arm)

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

## Driven once per physics tick by LevelRunner, exactly like TimedLaser.
func set_tick(tick: int) -> void:
	var phase := float(tick % period_ticks) / float(period_ticks)
	rotation = phase * TAU

## V4.3 Phase 8: a faint full-circle ring at the arm's radius — the
## "this whole region sweeps through danger" hint the brief asks for,
## without a giant opaque future-path overlay (DESIGN.md: no glow, no
## decoration that competes with the arm itself).
func _draw() -> void:
	draw_arc(Vector2.ZERO, arm_length, 0.0, TAU, 48, SWEEP_HINT_COLOR, 3.0)
	# A real pivot mechanism — a small recessed housing (same family as
	# Toggle/Sensor) the arm physically mounts to — instead of a bare
	# dot (spec: "real pivot mechanism + sweep arm," not "circle + line").
	draw_circle(Vector2.ZERO, 20.0, Palette.WALL_SIDE_FACE)
	draw_circle(Vector2.ZERO, 16.0, Palette.SURFACE.darkened(0.04))
	draw_circle(Vector2.ZERO, 10.0, PIVOT_COLOR)
	draw_circle(Vector2.ZERO, 3.5, Palette.INTERACTIVE)
	for i in arm_count:
		var arm_angle := (TAU / arm_count) * i
		var dir := Vector2(cos(arm_angle), sin(arm_angle))
		var perp := dir.orthogonal() * (arm_width / 2.0)
		var tip := dir * arm_length
		var pts := PackedVector2Array([-perp, tip - perp, tip + perp, perp])
		draw_colored_polygon(pts, ACTIVE_COLOR)
		# V18: a thin dark edge — the flat fill alone read as a UI bar;
		# a material edge sells "restrained danger arm," not a colored stripe.
		var closed := pts.duplicate()
		closed.append(pts[0])
		draw_polyline(closed, ACTIVE_COLOR.darkened(0.35), 1.5, true)
