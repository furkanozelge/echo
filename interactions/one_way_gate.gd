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

const WALL_COLOR := Color(0.157, 0.137, 0.114) # same ink as ordinary walls — this reads as a wall first.
const ARROW_COLOR := Color(0.851, 0.557, 0.298) # interactive accent — the arrow is the "this is special" cue.

@onready var _collision: CollisionShape2D = $CollisionShape2D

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

## V4.3 redesign: a plain arrow-glyph-on-a-wall read as exactly the
## generic "wall with an arrow" the product direction rejects (confirmed
## via a real Mechanic Lab capture this pass, not just a documented risk).
## Direction is now INTRINSIC to the silhouette — a row of diagonally
## slanted louvers/fins, all tilted the same way through the barrier, the
## same visual grammar as a real one-way vent or turnstile grate. No
## glyph reading required: the barrier's own shape implies "flow this way."
func _draw() -> void:
	draw_rect(Rect2(-size / 2.0, size), WALL_COLOR)
	_draw_louvers()

func _draw_louvers() -> void:
	var dir := passable_direction.normalized()
	var perp := dir.orthogonal()
	var span := maxf(size.x, size.y) * 0.82
	var thickness := minf(size.x, size.y)
	var count := maxi(3, int(span / 30.0))
	var fin_len := thickness * 1.35
	# Tilted 55% toward `dir`, 40% across `perp` — a diagonal slat, not a
	# perpendicular bar and not a glyph. Every fin leans the same way, so
	# the barrier as a whole reads as one directional grain.
	var tilt := (dir * 0.55 + perp * 0.42).normalized()
	for i in range(count):
		var t := (float(i) + 0.5) / float(count) - 0.5
		var center := perp * t * span
		var p1 := center - tilt * (fin_len / 2.0)
		var p2 := center + tilt * (fin_len / 2.0)
		draw_line(p1, p2, ARROW_COLOR, 5.0, true)
