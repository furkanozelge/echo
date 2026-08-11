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

func _draw() -> void:
	draw_rect(Rect2(-size / 2.0, size), WALL_COLOR)
	_draw_direction_arrows()

## Arrows drawn along the passable axis, pointing the way through —
## the ONLY visual cue distinguishing this from an ordinary wall, so it
## must read clearly at a glance (DESIGN.md: no hidden rules).
func _draw_direction_arrows() -> void:
	var dir := passable_direction.normalized()
	var perp := dir.orthogonal()
	var count := maxi(1, int(size.length() / 90.0))
	var span := size.project(perp).length() if perp.x != 0.0 or perp.y != 0.0 else size.x
	span = maxf(size.x, size.y) * 0.7
	for i in range(count):
		var t := (float(i) + 0.5) / float(count) - 0.5
		var center := perp * t * span
		_draw_arrow(center, dir)

func _draw_arrow(center: Vector2, dir: Vector2) -> void:
	var len := 14.0
	var tip := center + dir * len
	var back := center - dir * len
	var wing := dir.orthogonal() * (len * 0.6)
	draw_line(back, tip, ARROW_COLOR, 4.0, true)
	draw_line(tip, tip - dir * (len * 0.7) + wing, ARROW_COLOR, 4.0, true)
	draw_line(tip, tip - dir * (len * 0.7) - wing, ARROW_COLOR, 4.0, true)
