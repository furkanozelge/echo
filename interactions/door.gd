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
const CLOSED_COLOR := Palette.WALL_TOP_FACE # V9: lighter than the full-mass divider bars flanking it — reads as a precise mechanism set INTO the architecture, not another equally-heavy wall segment.
const EDGE_COLOR := Palette.INTERACTIVE # warm bronze — the ONLY accent, kept to small mechanical contact points.
const SOCKET_COLOR := Color(0.0, 0.0, 0.0, 0.22) # faint ink notch at the resting socket — "this panel goes IN somewhere," not just fades away.
const SLOT_FILLED_COLOR := Palette.INTERACTIVE # matches EDGE_COLOR.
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

## V8: the door bridge visually reads as a lighter MECHANISM set into the
## structural wall, not another wall segment — its drawn height is a
## fraction of `size.y` (the actual collision/gap height, untouched) so
## it reads as thinner than the massive walls flanking it (spec: "Door
## should be thinner than structural wall").
## V10: a much smaller mechanism, not a thinner wall bar — the shutter is
## now a small fraction of the gap height, sitting inside a visibly wider
## pale recessed channel (same FLOOR_LIP family the board uses for its
## own inner threshold), so the passage itself reads as a carved socket
## with a small precise part inside it.
## V18 (direct target-image comparison): reduced further — the shutter
## must read as a fine inserted mechanism, not a visible mini-wall.
const VISUAL_HEIGHT_RATIO := 0.26
const CHANNEL_HEIGHT_RATIO := 0.85

func _draw() -> void:
	var half := size / 2.0
	var panel_w := half.x
	var socket_reach := panel_w + 16.0
	var slide := _open_amount * socket_reach # panels retract into the flanking walls.
	var visual_half_y := half.y * VISUAL_HEIGHT_RATIO
	var channel_half_y := half.y * CHANNEL_HEIGHT_RATIO

	# The recessed passage socket itself — pale, same family as the
	# board's inner lip — spans the full gap regardless of open state.
	var channel := StyleBoxFlat.new()
	channel.bg_color = Palette.FLOOR_LIP
	channel.set_corner_radius_all(4)
	channel.anti_aliasing = true
	draw_style_box(channel, Rect2(Vector2(-half.x - socket_reach, -channel_half_y), Vector2((half.x + socket_reach) * 2.0, channel_half_y * 2.0)))
	var channel_seam := StyleBoxFlat.new()
	channel_seam.bg_color = Color(0, 0, 0, 0)
	channel_seam.set_corner_radius_all(4)
	channel_seam.set_border_width_all(1)
	channel_seam.border_color = Color(0, 0, 0, 0.06)
	channel_seam.anti_aliasing = true
	draw_style_box(channel_seam, Rect2(Vector2(-half.x - socket_reach, -channel_half_y), Vector2((half.x + socket_reach) * 2.0, channel_half_y * 2.0)))

	_draw_panel(Vector2(-half.x - slide, -visual_half_y), Vector2(panel_w, visual_half_y * 2.0))
	_draw_panel(Vector2(slide, -visual_half_y), Vector2(panel_w, visual_half_y * 2.0))
	_draw_condition_marks(Vector2(half.x, visual_half_y))
	_draw_terminals(visual_half_y)
	_draw_wall_terminals(channel_half_y, socket_reach)
	_draw_engraving(socket_reach)

## V17 (direct target-image comparison): the bridge between the two wall
## terminals was bare — the reference shows a fine bronze engraved
## texture running the full width of the mechanism, not just two dots at
## the shutter's leading edges. A thin dashed bronze line reads as
## precision machining without becoming a bold decorative motif.
func _draw_engraving(socket_reach: float) -> void:
	var alpha := (1.0 - _open_amount) * 0.16
	if alpha <= 0.01:
		return
	var span := size.x / 2.0 + socket_reach - 8.0
	var c := Color(EDGE_COLOR.r, EDGE_COLOR.g, EDGE_COLOR.b, alpha)
	var dash_w := 3.0
	var gap_w := 3.0
	var x := -span
	while x < span:
		draw_line(Vector2(x, 0.0), Vector2(minf(x + dash_w, span), 0.0), c, 1.0)
		x += dash_w + gap_w

## V17: narrow bronze terminals right where the channel meets the flanking
## wall mass on each side — the reference's Door reads as GRAPHITE ->
## bronze terminal -> light shutter -> bronze terminal -> GRAPHITE, and
## the only bronze previously present was at the shutter's own leading
## edges (_draw_terminals), nowhere near the wall seam itself.
func _draw_wall_terminals(channel_half_y: float, socket_reach: float) -> void:
	# V17 (direct target-image comparison): thin rectangular marks read as
	# tick marks, not fittings — the reference's terminals are small
	# rounded bronze capsules. Widened and fully rounded.
	var w := 5.0
	var h := channel_half_y * 1.1
	for side: float in [-1.0, 1.0]:
		var x: float = side * (size.x / 2.0 + socket_reach - w * 0.5)
		var box := StyleBoxFlat.new()
		# V18 (direct target-image comparison): dimmed slightly — the Plate
		# should own the strongest bronze punctuation, the Door's own bronze
		# is a quieter mechanical detail by comparison.
		box.bg_color = Color(EDGE_COLOR.r, EDGE_COLOR.g, EDGE_COLOR.b, 0.75)
		box.set_corner_radius_all(int(w * 0.5))
		box.anti_aliasing = true
		draw_style_box(box, Rect2(Vector2(x - w * 0.5, -h * 0.5), Vector2(w, h)))

## V10: small bronze mechanical contact points at the two leading edges
## of the shutter (where the panels meet at the gap's center when
## closed) instead of caps at the outer socket ends — reads as "the
## mechanism's own contacts," not decorative end-trim.
func _draw_terminals(visual_half_y: float) -> void:
	var alpha := 1.0 - _open_amount
	if alpha <= 0.01:
		return
	var r := 3.0
	var c := Color(EDGE_COLOR.r, EDGE_COLOR.g, EDGE_COLOR.b, alpha)
	draw_circle(Vector2(-6.0, 0.0), r, c)
	draw_circle(Vector2(6.0, 0.0), r, c)

func _draw_panel(top_left: Vector2, panel_size: Vector2) -> void:
	if panel_size.x <= 0.5:
		return
	# V11: a rounded machined slab instead of a flat sliver — the panel
	# still reads as "line" at VISUAL_HEIGHT_RATIO's thinness unless its
	# own corners read as manufactured, not a raw rect edge.
	var box := StyleBoxFlat.new()
	box.bg_color = CLOSED_COLOR
	box.set_corner_radius_all(int(panel_size.y * 0.4))
	box.anti_aliasing = true
	draw_style_box(box, Rect2(top_left, panel_size))
	# Lit top edge — same shared light system every wall/token now uses,
	# so a Door panel reads as the SAME material as the architecture that
	# holds it, not a separately-lit "mechanic sticker."
	draw_rect(Rect2(top_left + Vector2(panel_size.y * 0.3, 0), Vector2(panel_size.x - panel_size.y * 0.6, 2.5)), Color(1.0, 1.0, 1.0, VisualMetrics.ELEVATION_STRUCTURE_HIGHLIGHT_ALPHA))
	# Thin leading edge — the face the Player actually approaches — reads
	# as a real gate without a glowing edge treatment.
	var leading_x := top_left.x if top_left.x < 0.0 else top_left.x + panel_size.x
	draw_line(Vector2(leading_x, top_left.y), Vector2(leading_x, top_left.y + panel_size.y), EDGE_COLOR, 2.0)

## V6 systemic reconstruction (Phase 7): requirement state is now carved
## INTO the door frame as small inset notches along its top edge, not
## floating pips hovering above it — "integrate condition state into
## architecture," not a scoreboard. Each notch is a shallow recess (dark
## inset, same SOCKET_COLOR-family shading Plate's socket uses) that
## fills with the interactive accent once satisfied. Fades out as the
## door opens so it never competes with the panel-retract motion.
func _draw_condition_marks(half: Vector2) -> void:
	if _required < 2:
		return
	var alpha_scale := 1.0 - _open_amount
	if alpha_scale <= 0.01:
		return
	var y := -half.y + 6.0 # inset into the panel's own top edge, not floating above it.
	if _is_or:
		var filled := _satisfied > 0
		_draw_notch(Vector2(0, y), filled, alpha_scale)
		return
	var spacing := 16.0
	var start_x := -spacing * (_required - 1) / 2.0
	for i in _required:
		var x := start_x + spacing * i
		_draw_notch(Vector2(x, y), i < _satisfied, alpha_scale)

func _draw_notch(at: Vector2, filled: bool, alpha_scale: float) -> void:
	var r := VisualMetrics.CONDITION_SLOT_RADIUS
	var recess := Color(0.0, 0.0, 0.0, 0.18 * alpha_scale)
	draw_circle(at, r + 1.5, recess) # the carved recess itself, always visible once required >= 2.
	if filled:
		draw_circle(at, r, Color(SLOT_FILLED_COLOR.r, SLOT_FILLED_COLOR.g, SLOT_FILLED_COLOR.b, alpha_scale))
	else:
		draw_arc(at, r, 0.0, TAU, 16, Color(SLOT_EMPTY_COLOR.r, SLOT_EMPTY_COLOR.g, SLOT_EMPTY_COLOR.b, alpha_scale * 0.7), 1.2)
