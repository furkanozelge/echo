class_name TemporalBeacon
extends Node2D

## V7 NEW MECHANIC — the level's public metronome: a periodic pulse driven
## by nothing the player does.
##
## Every other source in the game answers "what did someone do?". This one
## answers "what time is it?" — a fact about the level that can be read,
## counted, and planned against before you commit to anything. That makes
## it the natural clock for the rest of the V7 family: a Counter counts its
## beats, a Delay measures against them, and a Sync Node's window stops
## being guesswork because both selves can aim at the same visible beat.
##
## Deterministic by construction: phase is a pure function of the
## authoritative tick, so it is identical on every replay and cannot drift
## from a committed Echo. Nothing here is stateful except the edge
## detection used to emit signals.

signal activated
signal deactivated

@export var period_ticks: int = 240
@export var pulse_ticks: int = 60
@export var phase_offset_ticks: int = 0

const RING_COLOR := Color(0.541, 0.506, 0.443)
const PULSE_COLOR := Palette.STATE_ACCENT # temporal/sensing family, like Sensor/Window.
const CORE_RADIUS := 13.0
const RING_RADIUS := 34.0

var is_active: bool = false

var _tick: int = 0
var _t: float = 0.0

func _ready() -> void:
	queue_redraw()

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

## Authoritative tick, driven by LevelRunner via register_hazard().
func set_tick(tick: int) -> void:
	_tick = tick
	var should_be_active := _is_pulsing(tick)
	if should_be_active == is_active:
		return
	is_active = should_be_active
	queue_redraw()
	if is_active:
		GameAudio.play(&"beacon_pulse")
		activated.emit()
	else:
		deactivated.emit()

func force_reset() -> void:
	# The authoritative tick returns to 0 at every loop boundary (LoopClock.
	# reset()), so the beacon's phase restarts with it — which is exactly what
	# makes it plannable: beat 3 of one loop is beat 3 of every loop, and an
	# Echo recorded against a beat still lines up with that beat on replay.
	# Only the emitted edge state needs re-syncing here.
	var should_be_active := _is_pulsing(_tick)
	if should_be_active != is_active:
		is_active = should_be_active
		if is_active:
			activated.emit()
		else:
			deactivated.emit()
	queue_redraw()

func _is_pulsing(tick: int) -> bool:
	var period: int = maxi(period_ticks, 1)
	return posmod(tick + phase_offset_ticks, period) < maxi(pulse_ticks, 1)

## 0..1 through the current period — presentation and tests read the same
## value, so what the player sees is literally the gating condition.
func phase() -> float:
	var period: int = maxi(period_ticks, 1)
	return float(posmod(_tick + phase_offset_ticks, period)) / float(period)

## Ticks until the next pulse begins (0 while pulsing).
func ticks_until_pulse() -> int:
	if is_active:
		return 0
	var period: int = maxi(period_ticks, 1)
	var into: int = posmod(_tick + phase_offset_ticks, period)
	return period - into

# --- presentation -----------------------------------------------------------
# A RING that visibly sweeps toward the next beat, so the rhythm is readable
# without counting: the silhouette is a circle with a travelling tick mark,
# distinct from the Relay's square (logic) and the Plate's filled disc (contact).

func _draw() -> void:
	var p := phase()
	var duty := float(maxi(pulse_ticks, 1)) / float(maxi(period_ticks, 1))

	# The pulse arc of the dial, so "how long the beat lasts" is visible.
	draw_arc(Vector2.ZERO, RING_RADIUS, -PI / 2.0, -PI / 2.0 + TAU * duty, 32,
		PULSE_COLOR.lerp(Palette.SURFACE, 0.55), 5.0)
	draw_arc(Vector2.ZERO, RING_RADIUS, 0.0, TAU, 40, RING_COLOR.lerp(Palette.SURFACE, 0.35), 2.0)

	# Sweep hand at the current phase.
	var ang := -PI / 2.0 + TAU * p
	var hand := Vector2(cos(ang), sin(ang))
	draw_line(hand * (CORE_RADIUS + 3.0), hand * (RING_RADIUS - 3.0),
		PULSE_COLOR if is_active else RING_COLOR, 2.5)

	if is_active:
		# Expanding wave on the beat — the "now" cue, at the moment it matters.
		var into: float = clampf(float(posmod(_tick + phase_offset_ticks, maxi(period_ticks, 1)))
			/ float(maxi(pulse_ticks, 1)), 0.0, 1.0)
		draw_arc(Vector2.ZERO, RING_RADIUS + 10.0 * into, 0.0, TAU, 32,
			Color(PULSE_COLOR.r, PULSE_COLOR.g, PULSE_COLOR.b, 0.45 * (1.0 - into)), 3.0)
		draw_circle(Vector2.ZERO, CORE_RADIUS, PULSE_COLOR)
	else:
		draw_circle(Vector2.ZERO, CORE_RADIUS, Palette.SURFACE)
		draw_arc(Vector2.ZERO, CORE_RADIUS, 0.0, TAU, 20, RING_COLOR, 2.0)
