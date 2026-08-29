class_name MovingLaser
extends Area2D

## Deterministic MOVING hazard: position is a pure function of the
## authoritative tick (a ping-pong sweep along a straight axis), driven the
## same way as TimedLaser — set_tick() every physics tick, never an
## internal Timer/tween/wall-clock value. New temporal decision: POSITION +
## TIME simultaneously — a safe crossing point now may be lethal a moment
## later, and vice versa, so the Player must read WHERE the beam is AND
## WHEN it will be there, not just wait for a fixed phase like TimedLaser.
##
## Deliberately slow/predictable (a linear ping-pong, no easing, no
## acceleration) so planning matters more than reflex — the brief's
## explicit "not reflex-heavy" requirement. Kills the current Player on
## contact; never detects Echoes (collision_mask is PlayerBody-only, same
## as TimedLaser, so Echo-immunity is structural, not a runtime check).

signal player_killed

@export var travel_offset: Vector2 = Vector2(300, 0) # sweep from -offset to +offset around `position`.
@export var period_ticks: int = 240 # 4s @ 60 ticks/s for one full there-and-back sweep.
@export var beam_radius: float = 22.0

const ACTIVE_COLOR := Color(0.82, 0.322, 0.29, 0.95) # DESIGN.md hazard #D1524A.
const TRAIL_COLOR := Color(0.82, 0.322, 0.29, 0.22) # faint travel-path reference, always visible.

var _base_position: Vector2 = Vector2.ZERO
var _t: float = 0.0

func _ready() -> void:
	_base_position = position
	var shape := CircleShape2D.new()
	shape.radius = beam_radius
	($CollisionShape2D as CollisionShape2D).shape = shape
	body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

## Driven once per physics tick by LevelRunner, exactly like TimedLaser.
func set_tick(tick: int) -> void:
	var phase := float(tick % period_ticks) / float(period_ticks) # 0..1 over one full period.
	# Triangle wave, linear (no easing): 0 -> 1 -> 0 across the period, so the
	# sweep speed itself is a fixed, learnable rhythm — not reflex-heavy.
	var fold := phase * 2.0
	if fold > 1.0:
		fold = 2.0 - fold
	position = _base_position + travel_offset * (fold * 2.0 - 1.0)

func _on_body_entered(_body: Node2D) -> void:
	player_killed.emit()

func _draw() -> void:
	# Faint full travel path so the sweep range is always legible, even when
	# the beam is at one extreme — WHERE it can be, not just where it is now.
	draw_line(-travel_offset, travel_offset, TRAIL_COLOR, 4.0)
	# V11: small architectural sockets at the two travel endpoints (same
	# family as TimedLaser's fixed emitter posts) — the sweep now reads
	# as a mechanism running a fixed track, not an untethered dot.
	_draw_endpoint_socket(-travel_offset - position + _base_position)
	_draw_endpoint_socket(travel_offset - position + _base_position)
	draw_circle(Vector2.ZERO, beam_radius, ACTIVE_COLOR)
	draw_arc(Vector2.ZERO, beam_radius, 0.0, TAU, 24, Color(ACTIVE_COLOR.r, ACTIVE_COLOR.g, ACTIVE_COLOR.b, 1.0), 2.0)

## V18 (production rollout): matches TimedLaser's emitter family — a
## chamfered graphite socket with a small bronze contact point, not a
## flat dark dot.
func _draw_endpoint_socket(at: Vector2) -> void:
	draw_circle(at, 8.0, Palette.WALL_SIDE_FACE)
	draw_circle(at, 5.5, Palette.FLOOR_LIP)
	draw_circle(at, 2.0, Color(Palette.INTERACTIVE.r, Palette.INTERACTIVE.g, Palette.INTERACTIVE.b, 0.8))
