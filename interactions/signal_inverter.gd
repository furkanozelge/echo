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

const RING_COLOR := Color(0.196, 0.42, 0.63) # DESIGN.md state-accent — same family as Toggle/Window, "state machine," not "input."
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

## A ring with a diagonal tick through it — the familiar "NOT" bubble
## grammar (a slashed circle), the one glyph on this pass that isn't
## derived from Player/Echo silhouette language, because inversion is a
## genuinely different kind of idea (a logic relationship, not an actor
## or a place) and forcing it into the existing motif set would blur both.
func _draw() -> void:
	var color := RING_COLOR if is_active else RING_INACTIVE_COLOR
	var alpha := 0.95 if is_active else 0.5
	draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 28, Color(color.r, color.g, color.b, alpha), 2.5)
	# The slash only shows while INACTIVE (source is active, blocking the
	# inverted output) — active state resolves to a clean unbroken ring.
	if not is_active:
		var d := RADIUS * 0.7
		draw_line(Vector2(-d, -d), Vector2(d, d), Color(color.r, color.g, color.b, alpha), 2.5, true)
	else:
		draw_circle(Vector2.ZERO, RADIUS * 0.22, color)
