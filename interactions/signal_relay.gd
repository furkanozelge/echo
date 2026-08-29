class_name SignalRelay
extends Node2D

## V7 NEW MECHANIC FAMILY — the signal transformer that sits between a
## source and a Door. Five rules, one node, because they share one shape:
## read named source(s), apply a rule over authoritative ticks, drive a
## Door's AND-gate slot exactly like a Plate does.
##
## They remain five distinct MECHANICS to the player — different glyph,
## different rule, different reasoning — while staying one implementation:
##
##   DELAY  output mirrors the source, `param_ticks` later.
##          New reasoning: act NOW so the world changes LATER, after you
##          have already left. The first mechanic where the useful moment
##          is not the moment you touched anything.
##   PULSE  the source's rising edge emits one `param_ticks` output pulse,
##          held or not. New reasoning: you get a BUDGET, not a hold —
##          touch and run, and the clock is already running.
##   XOR    active while EXACTLY ONE of two sources is active.
##          New reasoning: anti-cooperation. The only gate in the game a
##          player can close by helping too much, so an Echo becomes
##          something to keep OFF a plate, not to park on one.
##   COUNT  latches once the source has pulsed `param_ticks` times.
##          New reasoning: accumulation across loops — each Echo can
##          contribute one crossing, so the answer is "how many selves."
##   LATCH  latches on the source's rising edge; `reset_source` clears it.
##          New reasoning: a transient event becomes permanent state, and
##          the reset becomes a place you must not go.
##
## Determinism: every time-dependent mode derives its state from the
## authoritative tick passed to set_tick() (the same register_hazard()
## mechanism TimedLaser and TimedSensorGate use), never from wall-clock or
## frame count. Replaying the same inputs at the same ticks always produces
## the same output.

signal activated
signal deactivated

enum Mode { DELAY, PULSE, XOR, COUNT, LATCH }

@export var mode: Mode = Mode.DELAY
@export var param_ticks: int = 60 # ticks for DELAY/PULSE; required pulse COUNT for COUNT.
## Keeps COUNT/LATCH state across the loop boundary — see LevelRelayDef.
@export var persistent: bool = false

const HOUSING_COLOR := Color(0.902, 0.882, 0.827) # pale stone housing, same family as Plate/Sensor.
const SEAM_COLOR := Color(0.788, 0.757, 0.706)
const IDLE_COLOR := Color(0.541, 0.506, 0.443) # muted text family — the "wired but quiet" state.
const ACTIVE_COLOR := Palette.INTERACTIVE # bronze: this thing is doing its job.
const PENDING_COLOR := Palette.STATE_ACCENT # blue: something is in flight but not out yet.
const SIZE := 46.0

var is_active: bool = false

var _tick: int = 0
var _sources: Array[bool] = [] # live state of each wired source, index-aligned with the def.
var _reset_source_active: bool = false

# DELAY: transitions still in flight, as [fire_tick, state] pairs, oldest first.
var _pending: Array = []
var _delayed_state: bool = false
# PULSE: the tick the current output pulse ends (-1 = not pulsing).
var _pulse_until: int = -1
# COUNT: rising edges seen so far.
var _count: int = 0
# LATCH / COUNT: the latched output.
var _latched: bool = false

var _t: float = 0.0
var _flash: float = 0.0 # presentation-only: brief glow when a pulse is emitted/consumed.

func _ready() -> void:
	queue_redraw()

func _process(delta: float) -> void:
	_t += delta
	if _flash > 0.0:
		_flash = maxf(_flash - delta / 0.3, 0.0)
	queue_redraw()

## Sized once by DataLevelRunner from the def's `sources` array, so an
## unwired index can never silently read as false-but-connected.
func configure_source_count(count: int) -> void:
	_sources.resize(count)
	for i in count:
		_sources[i] = false

## Wired by DataLevelRunner to each source node's activated/deactivated.
func set_source_active(index: int, active: bool) -> void:
	if index < 0 or index >= _sources.size() or _sources[index] == active:
		return
	_sources[index] = active
	_on_input_changed(index, active)
	_recompute()

func set_reset_source_active(active: bool) -> void:
	if _reset_source_active == active:
		return
	_reset_source_active = active
	if active and mode == Mode.LATCH and _latched:
		_latched = false
		_flash = 1.0
		_recompute()

## Authoritative tick, driven by LevelRunner via register_hazard().
func set_tick(tick: int) -> void:
	_tick = tick
	if mode == Mode.DELAY:
		var changed := false
		while not _pending.is_empty() and int(_pending[0][0]) <= tick:
			_delayed_state = bool(_pending[0][1])
			_pending.remove_at(0)
			changed = true
		if changed:
			_flash = 1.0
			_recompute()
	elif mode == Mode.PULSE:
		if _pulse_until >= 0 and tick >= _pulse_until:
			_pulse_until = -1
			_recompute()

func force_reset() -> void:
	_pending.clear()
	_delayed_state = false
	_pulse_until = -1
	_reset_source_active = false
	for i in _sources.size():
		_sources[i] = false
	if persistent:
		# Accumulated state is a fact about the attempt, not the loop. Occupancy
		# inputs above still clear (they are re-established as actors re-enter),
		# but the tally and the latch survive.
		queue_redraw()
		return
	_count = 0
	_latched = false
	if is_active:
		is_active = false
		queue_redraw()
		deactivated.emit()
	else:
		queue_redraw()

## Presentation/tests: how much of a DELAY or PULSE budget is still to come,
## as 0..1. Drives the countdown arc so the player can SEE the time left
## rather than having to count ticks.
func progress() -> float:
	if mode == Mode.DELAY and not _pending.is_empty():
		var fire: int = int(_pending[0][0])
		return clampf(1.0 - float(fire - _tick) / maxf(float(param_ticks), 1.0), 0.0, 1.0)
	if mode == Mode.PULSE and _pulse_until >= 0:
		return clampf(float(_pulse_until - _tick) / maxf(float(param_ticks), 1.0), 0.0, 1.0)
	if mode == Mode.COUNT:
		return clampf(float(_count) / maxf(float(param_ticks), 1.0), 0.0, 1.0)
	return 1.0 if is_active else 0.0

func count_so_far() -> int:
	return _count

func _on_input_changed(index: int, active: bool) -> void:
	match mode:
		Mode.DELAY:
			# Queue the transition; it becomes visible param_ticks from now.
			_pending.append([_tick + param_ticks, active])
		Mode.PULSE:
			if active:
				_pulse_until = _tick + param_ticks
				_flash = 1.0
		Mode.COUNT:
			if active and index == 0 and not _latched:
				_count += 1
				_flash = 1.0
				if _count >= param_ticks:
					_latched = true
		Mode.LATCH:
			if active and index == 0:
				_latched = true
				_flash = 1.0
		Mode.XOR:
			pass # purely combinational, handled in _evaluate().

func _evaluate() -> bool:
	match mode:
		Mode.DELAY:
			return _delayed_state
		Mode.PULSE:
			return _pulse_until >= 0
		Mode.XOR:
			var a: bool = _sources[0] if _sources.size() > 0 else false
			var b: bool = _sources[1] if _sources.size() > 1 else false
			return a != b
		Mode.COUNT, Mode.LATCH:
			return _latched
	return false

func _recompute() -> void:
	var should_be_active := _evaluate()
	if should_be_active == is_active:
		queue_redraw()
		return
	is_active = should_be_active
	queue_redraw()
	if is_active:
		GameAudio.play(&"toggle_flip")
		GameHaptics.pulse(&"toggle_flip")
		activated.emit()
	else:
		deactivated.emit()

# --- presentation -----------------------------------------------------------
# A SQUARE housing (logic) against the Plate/Toggle's circle (contact) and the
# Beacon's ring (rhythm), so the family is separable by silhouette at phone
# scale before any color is read. The glyph inside names WHICH rule.

func _draw() -> void:
	var half := SIZE / 2.0
	var body := Rect2(-half, -half, SIZE, SIZE)
	draw_rect(body.grow(3.0), Color(0.0, 0.0, 0.0, 0.10)) # seated shadow.
	draw_rect(body, HOUSING_COLOR)
	draw_rect(body, SEAM_COLOR, false, 2.0)

	var tint := ACTIVE_COLOR if is_active else IDLE_COLOR
	if not is_active and (mode == Mode.DELAY or mode == Mode.PULSE) and progress() > 0.0 and not _pending.is_empty():
		tint = PENDING_COLOR
	if _flash > 0.0:
		tint = tint.lerp(Color.WHITE, 0.35 * _flash)

	match mode:
		Mode.DELAY: _draw_delay(tint)
		Mode.PULSE: _draw_pulse(tint)
		Mode.XOR: _draw_xor(tint)
		Mode.COUNT: _draw_count(tint)
		Mode.LATCH: _draw_latch(tint)

func _draw_delay(tint: Color) -> void:
	# A clock arc that fills as the queued transition approaches.
	var r := SIZE * 0.28
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 24, IDLE_COLOR.lerp(HOUSING_COLOR, 0.5), 2.0)
	var p := progress() if not _pending.is_empty() else (1.0 if is_active else 0.0)
	if p > 0.0:
		draw_arc(Vector2.ZERO, r, -PI / 2.0, -PI / 2.0 + TAU * p, 24, tint, 3.0)
	draw_line(Vector2.ZERO, Vector2(0, -r * 0.7), tint, 2.0)

func _draw_pulse(tint: Color) -> void:
	# A single spike: one event, not a held level.
	var w := SIZE * 0.30
	var h := SIZE * 0.22
	var pts := PackedVector2Array([
		Vector2(-w, h), Vector2(-w * 0.35, h), Vector2(-w * 0.35, -h),
		Vector2(w * 0.35, -h), Vector2(w * 0.35, h), Vector2(w, h),
	])
	draw_polyline(pts, tint, 3.0)
	if is_active:
		draw_arc(Vector2.ZERO, SIZE * 0.42, -PI / 2.0,
			-PI / 2.0 + TAU * progress(), 24, tint, 2.0)

func _draw_xor(tint: Color) -> void:
	# Two rings that must NOT both be filled — the rule drawn literally.
	var r := SIZE * 0.19
	var a := Vector2(-r * 0.95, 0)
	var b := Vector2(r * 0.95, 0)
	var a_on: bool = _sources.size() > 0 and _sources[0]
	var b_on: bool = _sources.size() > 1 and _sources[1]
	for spec in [[a, a_on], [b, b_on]]:
		var c: Vector2 = spec[0]
		if bool(spec[1]):
			draw_circle(c, r, tint)
		else:
			draw_arc(c, r, 0.0, TAU, 20, IDLE_COLOR, 2.0)
	if a_on and b_on: # cancelled: the "too much help" state, shown as a strike.
		draw_line(Vector2(-SIZE * 0.34, -SIZE * 0.34), Vector2(SIZE * 0.34, SIZE * 0.34),
			Palette.HAZARD, 2.5)

func _draw_count(tint: Color) -> void:
	# One pip per required pulse, filled as they land.
	var n: int = maxi(param_ticks, 1)
	var r := SIZE * 0.075
	var spacing := SIZE * 0.62 / maxf(float(n), 1.0)
	var start := -spacing * (n - 1) / 2.0
	for i in n:
		var c := Vector2(start + spacing * i, 0)
		if i < _count:
			draw_circle(c, r, tint)
		else:
			draw_arc(c, r, 0.0, TAU, 12, IDLE_COLOR, 1.5)

func _draw_latch(tint: Color) -> void:
	# A hook that closes once latched — visibly a one-way state change.
	var r := SIZE * 0.26
	draw_arc(Vector2.ZERO, r, PI * 0.25, PI * 1.75, 20, tint, 3.0)
	if _latched:
		draw_line(Vector2(r * 0.707, -r * 0.707), Vector2(r * 0.707, r * 0.707), tint, 3.0)
	else:
		draw_circle(Vector2(r * 0.707, -r * 0.707), 2.5, IDLE_COLOR)
