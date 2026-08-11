class_name Door
extends StaticBody2D

## Explicit open/closed blocker. Collision and presentation always agree —
## set_open() is the only place either changes. Driven externally by
## whatever condition owns it (a plate, in M4); the door has no opinion
## about why it opens.
##
## Presentation: two panels that slide apart and retract toward the
## flanking walls, instead of a single rect fading its alpha — DESIGN.md
## calls for "open visibly retracts/moves away", not a recolor. Flat
## barrier styling, no sci-fi edge glow.

@export var size: Vector2 = Vector2(200, 40)

const CLOSED_COLOR := Color(0.612, 0.494, 0.325) # darker shade of the interactive accent family.
const EDGE_COLOR := Color(0.851, 0.557, 0.298) # DESIGN.md interactive accent #D98E4C.
const SLIDE_DURATION := 0.2 # DESIGN.md motion: short and deliberate.

@onready var _collision: CollisionShape2D = $CollisionShape2D

var is_open: bool = false
var _open_amount: float = 0.0 # 0 fully closed, 1 fully retracted.

func _ready() -> void:
	var shape := RectangleShape2D.new()
	shape.size = size
	_collision.shape = shape
	_apply_state()

func _process(_delta: float) -> void:
	queue_redraw()

func set_open(open: bool) -> void:
	if is_open == open:
		return
	is_open = open
	_apply_state()
	# Door doesn't know which actor caused the gate condition (a Plate/Toggle
	# further away might) — always played at Player volume rather than
	# guessing; a wrong-source guess would be worse than the simplification.
	GameAudio.play(&"door_open" if open else &"door_close")

func _apply_state() -> void:
	# set_open() is commonly called from inside a physics callback chain
	# (Plate body_entered/area_entered -> here). The physics server rejects
	# a synchronous shape-disabled change while it's mid-step ("flushing
	# queries") and silently no-ops it — is_open flips and the visual
	# redraws, but the actual collision shape stays exactly as it was. Must
	# defer the physics-server-facing change; the visual can update immediately.
	_collision.set_deferred("disabled", is_open)
	if is_inside_tree(): # guards direct/unit-test calls before the node ever entered a tree.
		var tween := create_tween()
		tween.tween_property(self, "_open_amount", 1.0 if is_open else 0.0, SLIDE_DURATION) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		_open_amount = 1.0 if is_open else 0.0
	queue_redraw()

func _draw() -> void:
	var half := size / 2.0
	var panel_w := half.x
	var slide := _open_amount * (panel_w + 16.0) # panels retract into the flanking walls.

	_draw_panel(Vector2(-half.x - slide, -half.y), Vector2(panel_w, size.y))
	_draw_panel(Vector2(slide, -half.y), Vector2(panel_w, size.y))

func _draw_panel(top_left: Vector2, panel_size: Vector2) -> void:
	if panel_size.x <= 0.5:
		return
	draw_rect(Rect2(top_left, panel_size), CLOSED_COLOR)
	# Thin leading edge — the face the Player actually approaches — reads
	# as a real gate without a glowing edge treatment.
	var leading_x := top_left.x if top_left.x < 0.0 else top_left.x + panel_size.x
	draw_line(Vector2(leading_x, top_left.y), Vector2(leading_x, top_left.y + panel_size.y), EDGE_COLOR, 2.0)
