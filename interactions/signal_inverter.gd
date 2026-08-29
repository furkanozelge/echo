class_name SignalInverter
extends Node2D

## V5 NEW MECHANIC (accepted from paper evaluation, see docs/BACKLOG.md):
## a pass-through that re-emits a source trigger's activated/deactivated
## SWAPPED — active while the source is NOT. New temporal decision: "I
## need my Echo to LEAVE at the right moment," not arrive. Deliberately a
## thin wrapper around an existing trigger (PressurePlate today) rather
## than a new gate-logic primitive in DataLevelRunner: it never touches
## AND/OR evaluation, Door, or _door_gates directly — it just looks like
## any other trigger to whatever it's wired to control (same activated/
## deactivated/is_active contract as Plate/Toggle/EchoAnchor).

signal activated
signal deactivated

const RING_COLOR := Palette.INTERACTIVE # V10: consolidated onto the one mechanical accent (bronze).
const RING_INACTIVE_COLOR := Color(0.541, 0.506, 0.443)
const RADIUS := 26.0

var is_active: bool = false
var _source: Node = null
var _t: float = 0.0

func attach_to_source(source: Node) -> void:
	_source = source
	is_active = not source.is_active
	source.activated.connect(_on_source_activated)
	source.deactivated.connect(_on_source_deactivated)
	queue_redraw()

func _on_source_activated() -> void:
	_set_active(false)

func _on_source_deactivated() -> void:
	_set_active(true)

## Called by DataLevelRunner's resettable list, AFTER the source's own
## reset — recomputes directly from the source's post-reset state rather
## than relying on force_reset() having emitted a signal (it only emits
## one if the source's own active state actually changed, which isn't
## always true, e.g. a source already inactive going into the reset).
func force_reset() -> void:
	if _source:
		_set_active(not _source.is_active)

func _set_active(value: bool) -> void:
	if value == is_active:
		return
	is_active = value
	queue_redraw()
	if is_active:
		GameAudio.play(&"signal_inverter_flip")
		activated.emit()
	else:
		deactivated.emit()

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

## V11: replaced the slashed-circle "NOT" glyph (explicitly electronic-
## logic notation, not this game's physical language) with a small
## physical BALANCE — a pivoting beam in a recessed housing, tilting to
## the opposite side from its source. A real seesaw reads "opposing
## state" without borrowing symbol-language from circuit diagrams.
var _tilt: float = 0.0

func _draw() -> void:
	var color := RING_COLOR if is_active else RING_INACTIVE_COLOR
	_tilt = lerpf(_tilt, (0.4 if is_active else -0.4), 0.25)

	draw_circle(Vector2.ZERO, RADIUS * 1.2, Palette.SURFACE.darkened(0.05))
	draw_arc(Vector2.ZERO, RADIUS * 1.2, 0.0, TAU, 24, Color(0, 0, 0, 0.12), 1.5)

	var dir := Vector2(cos(_tilt), sin(_tilt))
	var beam_len := RADIUS * 0.8
	var a := dir * beam_len
	var b := -dir * beam_len
	draw_line(a, b, Palette.WALL_SIDE_FACE, 3.0, true)
	draw_circle(Vector2.ZERO, 3.0, Palette.WALL_SIDE_FACE)
	# The "up" end (opposite the source's own active side) carries the
	# bronze weight — the lit end IS the inverted output.
	var lit_end := a if is_active else b
	var dim_end := b if is_active else a
	draw_circle(lit_end, 5.0, color)
	draw_circle(dim_end, 4.0, Color(RING_INACTIVE_COLOR.r, RING_INACTIVE_COLOR.g, RING_INACTIVE_COLOR.b, 0.5))
