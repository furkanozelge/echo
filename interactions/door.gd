class_name Door
extends StaticBody2D

## Explicit open/closed blocker. Collision and presentation always agree —
## set_open() is the only place either changes. Driven externally by
## whatever condition owns it (a plate, in M4); the door has no opinion
## about why it opens.

@export var size: Vector2 = Vector2(200, 40)

const CLOSED_COLOR := Color(0.149, 0.196, 0.282) # wall family: unquestionably blocked
const OPEN_COLOR := Color(0.149, 0.196, 0.282, 0.25) # same family, mostly retracted

@onready var _collision: CollisionShape2D = $CollisionShape2D

var is_open: bool = false

func _ready() -> void:
	var shape := RectangleShape2D.new()
	shape.size = size
	_collision.shape = shape
	_apply_state()

func set_open(open: bool) -> void:
	if is_open == open:
		return
	is_open = open
	_apply_state()

func _apply_state() -> void:
	_collision.disabled = is_open
	queue_redraw()

func _draw() -> void:
	var half := size / 2.0
	var color := OPEN_COLOR if is_open else CLOSED_COLOR
	draw_rect(Rect2(-half, size), color)
