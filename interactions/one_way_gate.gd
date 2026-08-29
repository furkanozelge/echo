class_name OneWayGate
extends StaticBody2D

## ONE-WAY GATE: a directional wall segment using Godot's native one-way
## collision — bodies may cross freely in `passable_direction`, but are
## solid-blocked attempting the opposite direction. New temporal decision:
## ROUTE COMMITMENT. A route taken through a one-way gate cannot simply be
## undone by walking back — a past self's route through it is a real,
## irreversible preparation step, and the live Player must plan a
## different way back if one exists.
##
## Purely static/geometric — no tick-driving, no internal state, nothing
## to reset at loop boundaries. Deterministic by construction: the engine's
## own collision resolution decides pass/block, not a custom per-frame check.

@export var size: Vector2 = Vector2(200, 28)
@export var passable_direction: Vector2 = Vector2.DOWN

const WALL_COLOR := Palette.WALL # same charcoal as ordinary walls — this reads as a wall first.
const ARROW_COLOR := Palette.INTERACTIVE # sole mechanical accent — the fins are the "this is special" cue.

@onready var _collision: CollisionShape2D = $CollisionShape2D

## Blocked-approach feedback (game-feel pass): the solid collision above is
## purely physical -- it has no signal of its own for "something just got
## rejected." A separate, slightly larger, non-colliding Area2D covers the
## same footprint so a body pushing against the wrong side gets a small
## acknowledging cue (reusing the existing `blocked` sound/rejection
## language, not a new effect) instead of silently failing to move.
var _blocked_area: Area2D
var _last_blocked_at_ms: int = -100000
const _BLOCKED_DEBOUNCE_MS := 400

func _ready() -> void:
	var shape := RectangleShape2D.new()
	shape.size = size
	_collision.shape = shape
	_collision.one_way_collision = true
	# Godot's one-way collision blocks motion along a shape's local +Y and
	# passes local -Y (the same rule that makes an unrotated one-way
	# platform solid from above, pass-through from below). Rotate the shape
	# so its local -Y points along `passable_direction`.
	var dir := passable_direction.normalized()
	_collision.rotation = atan2(dir.x, -dir.y)

	_blocked_area = Area2D.new()
	_blocked_area.monitorable = false
	var blocked_shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size * 1.15 # slightly larger than the solid body so contact registers on approach.
	blocked_shape.shape = rect
	blocked_shape.rotation = _collision.rotation
	_blocked_area.add_child(blocked_shape)
	add_child(_blocked_area)
	_blocked_area.body_entered.connect(_on_blocked_area_entered)

func _on_blocked_area_entered(who: Node2D) -> void:
	if not (who is CharacterBody2D):
		return
	var vel: Vector2 = who.velocity if "velocity" in who else Vector2.ZERO
	if vel.length() < 1.0:
		return
	# Only cue when the approach opposes the permitted direction -- moving
	# WITH passable_direction should stay silent, it's not a rejection.
	if vel.normalized().dot(passable_direction.normalized()) >= -0.15:
		return
	var now := Time.get_ticks_msec()
	if now - _last_blocked_at_ms < _BLOCKED_DEBOUNCE_MS:
		return
	_last_blocked_at_ms = now
	GameAudio.play(&"blocked", &"player")

## V14: the previous diagonal hairline louvers read as hazard/caution
## tape at gameplay scale — thin uniform-weight lines have no volume, so
## they never registered as "physical fins," just a stripe pattern.
## Rebuilt as actual FILLED BLADE polygons, each with its own lit face and
## shadow edge (same shared-light plane logic as ActorShape), mounted in a
## recessed channel cut into the wall mass — the fins now read as a real
## mechanical grate a body could physically yield past, not a decal on a
## flat bar. Bronze is reduced to a hairline edge accent only, per spec:
## the fins' own graphite volume carries the form.
func _draw() -> void:
	# Same two-tone chamfer language as presentation/wall_visual.gd —
	# this reads as a wall first, so it shares the wall material.
	draw_rect(Rect2(-size / 2.0, size), Palette.WALL_SIDE_FACE)
	var bevel := minf(size.x, size.y) * 0.22
	draw_rect(Rect2(-size / 2.0 + Vector2.ONE * bevel, size - Vector2.ONE * bevel * 2.0), Palette.WALL_TOP_FACE)
	_draw_channel()
	_draw_fins()

## A recessed dark channel running the length of the barrier — the socket
## the fins visibly mount inside, rather than floating on the bare top face.
func _draw_channel() -> void:
	var dir := passable_direction.normalized()
	var perp := dir.orthogonal()
	var span := maxf(size.x, size.y) * 0.86
	var depth := minf(size.x, size.y) * 0.52
	var a := perp * span / 2.0
	var half_d := dir * depth / 2.0
	var pts := PackedVector2Array([-a - half_d, a - half_d, a + half_d, -a + half_d])
	draw_colored_polygon(pts, Color(0, 0, 0, 0.14))

func _draw_fins() -> void:
	var dir := passable_direction.normalized()
	var perp := dir.orthogonal()
	var span := maxf(size.x, size.y) * 0.82
	var thickness := minf(size.x, size.y)
	var count := maxi(3, int(span / 34.0))
	var fin_len := thickness * 0.8
	var fin_w := 7.0
	# Each fin is a thin quad ANGLED toward `dir` (the yielding direction) —
	# leading edge (facing the invalid-approach side) is lit, trailing edge
	# (facing the valid-flow side) is shadowed, so the blade itself reads
	# as a physical vane that would visually brace one way and part the
	# other, without any glyph.
	var tilt := (dir * 0.62 + perp * 0.36).normalized()
	var normal := tilt.orthogonal()
	var lit := ARROW_COLOR.lerp(Color(1, 1, 1), 0.22)
	var shadow := ARROW_COLOR.lerp(Color(0, 0, 0), 0.28)
	for i in range(count):
		var t := (float(i) + 0.5) / float(count) - 0.5
		var center := perp * t * span
		var p1 := center - tilt * (fin_len / 2.0)
		var p2 := center + tilt * (fin_len / 2.0)
		var off := normal * (fin_w / 2.0)
		# Two triangles sharing the blade's spine — one lit, one shadowed —
		# so the fin has a visible cross-section instead of a flat line.
		draw_colored_polygon(PackedVector2Array([p1, p2, p2 + off, p1 + off]), lit)
		draw_colored_polygon(PackedVector2Array([p1, p2, p2 - off, p1 - off]), shadow)
		draw_line(p1, p2, Color(1, 1, 1, 0.2), 1.0, true)
