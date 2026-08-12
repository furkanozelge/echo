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

## V6 (visual rebuild): CLOSED_COLOR was a mid-value warm brown that read
## as the single brightest mass on almost every board in this pass's
## BEFORE contact sheet — a Door should read as "architecture, temporarily
## interrupted" (Phase 26), not as the most visually dominant object in
## the room, ahead of the Player. Pulled it much closer to WALL's own ink
## value so a closed Door recedes into the structure; EDGE_COLOR (the
## brighter interactive accent) now carries the ENTIRE "this is special"
## signal on its own, as a thin line, rather than filling the whole panel.
const CLOSED_COLOR := Color(0.235, 0.196, 0.145) # near-wall ink, warmed slightly — architecture, not a mechanic.
const EDGE_COLOR := Color(0.851, 0.557, 0.298) # DESIGN.md interactive accent #D98E4C.
const SOCKET_COLOR := Color(0.157, 0.137, 0.114, 0.35) # V5: faint ink notch at the resting socket — "this panel goes IN somewhere," not just fades away.
const SLOT_FILLED_COLOR := Color(0.851, 0.557, 0.298) # matches EDGE_COLOR.
const SLOT_EMPTY_COLOR := Color(0.541, 0.506, 0.443) # muted text family, same language as PressurePlate's inactive ring.
const SLIDE_DURATION := 0.2 # DESIGN.md motion: short and deliberate.

@onready var _collision: CollisionShape2D = $CollisionShape2D

var is_open: bool = false
var _open_amount: float = 0.0 # 0 fully closed, 1 fully retracted.

## V5 Phase 16-18: multi-condition requirement visualization. required<2
## draws nothing extra — a single-input Door is already fully explained by
## its own CausalLink + open/close motion; slot pips would just be noise.
## OR-controlled doors collapse to ONE shared acceptance mark (Phase 18:
## "inputs converge into one acceptance point") rather than N slots, since
## OR semantically means "any one is enough," not "fill N slots."
var _required: int = 0
var _satisfied: int = 0
var _is_or: bool = false

func set_condition_state(required: int, satisfied: int, is_or: bool) -> void:
	_required = required
	_satisfied = satisfied
	_is_or = is_or
	queue_redraw()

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
	var socket_reach := panel_w + 16.0
	var slide := _open_amount * socket_reach # panels retract into the flanking walls.

	# V5: a faint notch at the socket the panel retracts into — "this
	# panel goes somewhere," architecture rather than a fade-to-nothing.
	draw_rect(Rect2(Vector2(-half.x - socket_reach, -half.y * 0.3), Vector2(6.0, size.y * 0.6)), SOCKET_COLOR)
	draw_rect(Rect2(Vector2(half.x + socket_reach - 6.0, -half.y * 0.3), Vector2(6.0, size.y * 0.6)), SOCKET_COLOR)

	_draw_panel(Vector2(-half.x - slide, -half.y), Vector2(panel_w, size.y))
	_draw_panel(Vector2(slide, -half.y), Vector2(panel_w, size.y))
	_draw_condition_marks(half)
	_draw_frame_caps(half, socket_reach)

## V6 pass 2: small fixed gold caps at the door's outer frame edges —
## a nod to the reference's gold-tipped bar-in-bezel treatment, kept as a
## tiny fixed architectural detail (not tied to the slide animation) so
## it never competes with the panel motion itself.
const CAP_SIZE := Vector2(6.0, 10.0)

func _draw_frame_caps(half: Vector2, socket_reach: float) -> void:
	var alpha := 1.0 - _open_amount * 0.6
	var c := Color(EDGE_COLOR.r, EDGE_COLOR.g, EDGE_COLOR.b, alpha)
	var left_x := -half.x - socket_reach
	var right_x := half.x + socket_reach - CAP_SIZE.x
	draw_rect(Rect2(Vector2(left_x, -CAP_SIZE.y / 2.0), CAP_SIZE), c)
	draw_rect(Rect2(Vector2(right_x, -CAP_SIZE.y / 2.0), CAP_SIZE), c)

func _draw_panel(top_left: Vector2, panel_size: Vector2) -> void:
	if panel_size.x <= 0.5:
		return
	draw_rect(Rect2(top_left, panel_size), CLOSED_COLOR)
	# Thin leading edge — the face the Player actually approaches — reads
	# as a real gate without a glowing edge treatment.
	var leading_x := top_left.x if top_left.x < 0.0 else top_left.x + panel_size.x
	draw_line(Vector2(leading_x, top_left.y), Vector2(leading_x, top_left.y + panel_size.y), EDGE_COLOR, 2.0)

## V5 Phase 16-18: requirement-state marks above the door frame. Fades out
## as the door opens (_open_amount) so it never competes with the
## panel-retract motion itself.
func _draw_condition_marks(half: Vector2) -> void:
	if _required < 2:
		return
	var alpha_scale := 1.0 - _open_amount
	if alpha_scale <= 0.01:
		return
	var y := -half.y - 14.0
	if _is_or:
		var filled := _satisfied > 0
		var c := Color(SLOT_FILLED_COLOR.r, SLOT_FILLED_COLOR.g, SLOT_FILLED_COLOR.b, alpha_scale) if filled \
			else Color(SLOT_EMPTY_COLOR.r, SLOT_EMPTY_COLOR.g, SLOT_EMPTY_COLOR.b, alpha_scale)
		# One shared diamond acceptance mark, not N slots — OR means "any one is enough."
		var pts := PackedVector2Array([Vector2(0, y - 6), Vector2(6, y), Vector2(0, y + 6), Vector2(-6, y)])
		if filled:
			draw_colored_polygon(pts, c)
		else:
			pts.append(pts[0])
			draw_polyline(pts, c, 2.0, true)
		return
	var spacing := 16.0
	var start_x := -spacing * (_required - 1) / 2.0
	for i in _required:
		var x := start_x + spacing * i
		var filled := i < _satisfied
		var c := Color(SLOT_FILLED_COLOR.r, SLOT_FILLED_COLOR.g, SLOT_FILLED_COLOR.b, alpha_scale) if filled \
			else Color(SLOT_EMPTY_COLOR.r, SLOT_EMPTY_COLOR.g, SLOT_EMPTY_COLOR.b, alpha_scale)
		if filled:
			draw_circle(Vector2(x, y), VisualMetrics.CONDITION_SLOT_RADIUS, c)
		else:
			draw_arc(Vector2(x, y), VisualMetrics.CONDITION_SLOT_RADIUS, 0.0, TAU, 16, c, 1.5)
