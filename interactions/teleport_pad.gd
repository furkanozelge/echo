class_name TeleportPad
extends Area2D

## V7 NEW MECHANIC — entering this pad moves the live Player to
## `target_position`.
##
## It earns a place next to the One-Way because it changes CONNECTIVITY, not
## just distance: a pad can make a sealed chamber reachable while leaving it
## non-returnable, which puts "where can I actually get to from here?" back
## on the table in a board the player thought they had already read. One
## direction only, always — a two-way pad is a corridor with extra steps.
##
## Deterministic and readable: the destination is drawn as a paired ghost
## ring with a link line between the two, so the jump is never a surprise —
## the player can see where they will end up before they commit.
##
## `cooldown_ticks` stops the arrival from re-triggering a pad it lands on
## (and stops a pad pair from ping-ponging), counted in authoritative ticks
## so it can never vary with frame rate.

signal teleported(from_position: Vector2, to_position: Vector2)

@export var radius: float = 46.0
@export var target_position: Vector2 = Vector2.ZERO
@export var cooldown_ticks: int = 45

const HOUSING := Color(0.902, 0.882, 0.827)
const SEAM := Color(0.788, 0.757, 0.706)
const PAD_COLOR := Palette.STATE_ACCENT
const GHOST_COLOR := Color(Palette.STATE_ACCENT.r, Palette.STATE_ACCENT.g, Palette.STATE_ACCENT.b, 0.30)

var _tick: int = 0
var _ready_at_tick: int = 0
var _t: float = 0.0
var _flash: float = 0.0

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_apply_radius()
	queue_redraw()

func _process(delta: float) -> void:
	_t += delta
	if _flash > 0.0:
		_flash = maxf(_flash - delta / 0.35, 0.0)
	queue_redraw()

func _apply_radius() -> void:
	var shape_node: CollisionShape2D = get_node_or_null("CollisionShape2D")
	if shape_node == null:
		return
	var shape := CircleShape2D.new() # fresh shape — never mutate the shared .tscn one.
	shape.radius = radius
	shape_node.shape = shape

func set_radius(value: float) -> void:
	radius = value
	_apply_radius()
	queue_redraw()

## Authoritative tick, driven by LevelRunner via register_hazard().
func set_tick(tick: int) -> void:
	_tick = tick

func force_reset() -> void:
	_ready_at_tick = 0
	_flash = 0.0
	queue_redraw()

func is_ready() -> bool:
	return _tick >= _ready_at_tick

## Called by the arriving pad so a landing never immediately re-fires.
func suppress_until(tick: int) -> void:
	_ready_at_tick = maxi(_ready_at_tick, tick)

func _on_body_entered(body: Node2D) -> void:
	if not is_ready() or not (body is CharacterBody2D):
		return
	var from: Vector2 = body.global_position
	body.global_position = target_position
	_ready_at_tick = _tick + cooldown_ticks
	_flash = 1.0
	GameAudio.play(&"teleport_jump")
	GameHaptics.pulse(&"teleport_jump")
	teleported.emit(from, target_position)

# --- presentation -----------------------------------------------------------
# Silhouette: a recessed ring pad, plus a translucent GHOST ring drawn at the
# destination with a dashed link between them. The pair reads as one object,
# so the topology change is visible from a still frame.

func _draw() -> void:
	var local_target: Vector2 = target_position - global_position

	# Link line, dashed toward the destination.
	var to_target := local_target
	var dist := to_target.length()
	if dist > 1.0:
		var dir := to_target / dist
		var dash := 14.0
		var travelled: float = fposmod(_t * 60.0, dash * 2.0)
		var d := radius + 6.0 + travelled
		while d < dist - radius * 0.6:
			draw_line(dir * d, dir * minf(d + dash, dist - radius * 0.6),
				Color(PAD_COLOR.r, PAD_COLOR.g, PAD_COLOR.b, 0.22), 2.0)
			d += dash * 2.0

	# Destination ghost.
	draw_circle(local_target, radius * 0.8, Color(GHOST_COLOR.r, GHOST_COLOR.g, GHOST_COLOR.b, 0.12))
	draw_arc(local_target, radius * 0.8, 0.0, TAU, 32, GHOST_COLOR, 2.0)

	# The pad itself.
	draw_circle(Vector2(2, 3), radius * 1.04, Color(0.0, 0.0, 0.0, 0.10))
	draw_circle(Vector2.ZERO, radius * 1.04, HOUSING)
	draw_arc(Vector2.ZERO, radius * 1.04, 0.0, TAU, 36, SEAM, 2.0)
	draw_circle(Vector2.ZERO, radius * 0.82, Palette.SURFACE)

	var live := is_ready()
	var col: Color = PAD_COLOR if live else Color(0.541, 0.506, 0.443)
	if _flash > 0.0:
		col = col.lerp(Color.WHITE, 0.4 * _flash)
	# Concentric rings — "this moves you", not "stand here".
	for i in 3:
		var r: float = radius * (0.28 + 0.22 * i)
		var alpha: float = (0.85 - 0.2 * i) * (1.0 if live else 0.45)
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 28, Color(col.r, col.g, col.b, alpha), 2.0)
	if _flash > 0.0:
		draw_arc(Vector2.ZERO, radius * (0.8 + 0.5 * (1.0 - _flash)), 0.0, TAU, 32,
			Color(col.r, col.g, col.b, 0.5 * _flash), 3.0)
