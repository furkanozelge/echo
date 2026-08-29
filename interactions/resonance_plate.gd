class_name ResonancePlate
extends Area2D

## V7 NEW MECHANIC — needs `required_actors` actors inside it AT THE SAME
## MOMENT.
##
## A Pressure Plate asks "is someone standing here?". This asks "are we
## standing here TOGETHER?" — a question a single actor cannot answer no
## matter how perfectly it is timed, and the first mechanic that makes an
## Echo mandatory as a BODY rather than as a signal. Where a Sync Node is
## about ARRIVING together (a window, then it latches), a Resonance Plate is
## about BEING together: release it and it drops immediately, so the real
## puzzle is arranging for your past self to still be standing here when you
## get back.
##
## Actor counting reuses the established two-signal split every other
## actor-aware trigger uses — Player arrives as a body (PlayerBody layer,
## CharacterBody2D), Echo as an area (EchoSensor layer, Area2D) — so a
## single actor can never be double-counted into satisfying this alone.

signal activated
signal deactivated

@export var radius: float = 56.0 # larger than a Plate: two actors must fit.
@export var required_actors: int = 2

const IDLE_RING := Color(0.541, 0.506, 0.443)
const HOUSING := Color(0.902, 0.882, 0.827)
const SEAM := Color(0.788, 0.757, 0.706)
const RESOLVE_COLOR := Palette.SUCCESS # a satisfied composition, same language as Exit/SyncNode.
const PARTIAL_COLOR := Palette.INTERACTIVE
const RESOLVE_DURATION := 0.25

var is_active: bool = false

var _player_count: int = 0
var _echo_count: int = 0
var _resolve: float = 0.0
var _t: float = 0.0

func _ready() -> void:
	body_entered.connect(func(_b: Node2D) -> void: _change(1, true))
	body_exited.connect(func(_b: Node2D) -> void: _change(-1, true))
	area_entered.connect(func(_a: Area2D) -> void: _change(1, false))
	area_exited.connect(func(_a: Area2D) -> void: _change(-1, false))
	_apply_radius()
	queue_redraw()

func _process(delta: float) -> void:
	_t += delta
	var target := 1.0 if is_active else 0.0
	if not is_equal_approx(_resolve, target):
		_resolve = move_toward(_resolve, target, delta / RESOLVE_DURATION)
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

## Authoritative reset for loop boundaries, matching PressurePlate: occupancy
## is re-established fresh as bodies/echoes re-enter during the new loop.
func force_reset() -> void:
	_player_count = 0
	_echo_count = 0
	if is_active:
		is_active = false
		_resolve = 0.0
		queue_redraw()
		deactivated.emit()
	else:
		queue_redraw()

func actor_count() -> int:
	return _player_count + _echo_count

func _change(delta: int, is_player: bool) -> void:
	if is_player:
		_player_count = maxi(_player_count + delta, 0)
	else:
		_echo_count = maxi(_echo_count + delta, 0)
	var should_be_active := actor_count() >= required_actors
	if should_be_active == is_active:
		queue_redraw()
		return
	is_active = should_be_active
	queue_redraw()
	if is_active:
		GameAudio.play(&"resonance_resolve")
		GameHaptics.pulse(&"resonance_resolve")
		activated.emit()
	else:
		deactivated.emit()

# --- presentation -----------------------------------------------------------
# Silhouette: a wide recessed socket ringed by one NOTCH PER REQUIRED ACTOR,
# filling as actors arrive. The count is readable before anything happens, so
# "this needs two of us" never needs a tutorial line.

func _draw() -> void:
	draw_circle(Vector2(2, 3), radius * 1.06, Color(0.0, 0.0, 0.0, 0.10))
	draw_circle(Vector2.ZERO, radius * 1.06, HOUSING)
	draw_arc(Vector2.ZERO, radius * 1.06, 0.0, TAU, 40, SEAM, 2.0)
	draw_circle(Vector2.ZERO, radius * 0.86, Palette.SURFACE)

	var have: int = actor_count()
	var need: int = maxi(required_actors, 1)
	var tint: Color = RESOLVE_COLOR if is_active else (PARTIAL_COLOR if have > 0 else IDLE_RING)

	# One notch per required actor, arranged around the socket.
	var notch_r := radius * 0.62
	for i in need:
		var ang := -PI / 2.0 + TAU * float(i) / float(need)
		var c := Vector2(cos(ang), sin(ang)) * notch_r
		if i < have:
			draw_circle(c, radius * 0.17, tint)
		else:
			draw_arc(c, radius * 0.17, 0.0, TAU, 18, IDLE_RING, 2.0)

	if is_active:
		var breathe := 1.0 + 0.02 * sin(_t * 3.0)
		draw_arc(Vector2.ZERO, radius * 0.86 * breathe, 0.0, TAU, 40, RESOLVE_COLOR, 3.0)
		draw_circle(Vector2.ZERO, radius * 0.2 * _resolve, RESOLVE_COLOR)
	else:
		draw_arc(Vector2.ZERO, radius * 0.86, 0.0, TAU, 40, IDLE_RING.lerp(Palette.SURFACE, 0.4), 2.0)
