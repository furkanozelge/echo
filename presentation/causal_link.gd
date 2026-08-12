class_name CausalLink
extends Node2D

## V5 Phase 3/38/39: the minimal version of a trigger→target connector —
## addresses direct human feedback that a switch and the Door it controls
## "can feel unrelated." Presentation-only: derives its two endpoints from
## data the gameplay layer already has (a trigger's position and its
## target Door's position, from LevelDefinition's controls_door_indices)
## and never influences DataLevelRunner's own AND/OR gate logic in any way.
##
## V6 policy revision (visual rebuild, Phase 29/73): previously drew a
## faint always-visible line between every trigger and its target. Once
## reviewed at thumbnail scale against real screenshots, that line was the
## one thing on several boards that read as "engineering schematic" — a
## thin diagonal line cutting across empty space toward nothing else. The
## brief's own Direction C ("interactions expressed by alignment and
## movement, almost no decorative color") and explicit permission to
## remove presentation aids that hurt the design (Phase 73) apply
## directly. Pulse-only now: causality is communicated by WHEN things
## react to each other (input motion -> transfer -> output motion), not
## by a permanent wire. The relationship still exists in silence; it
## announces itself only at the moment it actually fires.

const LINE_COLOR := Color(0.157, 0.137, 0.114, 0.1) # kept only for a possible future reduced-motion fallback; unused by _draw() below.
const PULSE_COLOR := Color(0.851, 0.557, 0.298, 0.95) # DESIGN.md interactive accent.
const PULSE_DURATION := 0.22 # Phase 34 "causal transfer" timing family.
const PULSE_RADIUS := 6.0

@export var from_point: Vector2
@export var to_point: Vector2

var _pulse_t: float = -1.0 # -1 idle; counts up from 0 while a pulse travels.

func _ready() -> void:
	# NOT a negative z_index: LevelRunner draws its floor/wall fill at the
	# default z_index too, so a negative value here would render the link
	# BEHIND the opaque floor — invisible (a real bug caught by an actual
	# screenshot, not just code review). Default z_index (drawn after the
	# floor, same as Door/Plate) is correct; at LINE_COLOR's low alpha and
	## 2px width it doesn't meaningfully compete with either.
	queue_redraw()

## Called by the trigger's `activated` signal — travels from_point -> to_point,
## the same direction causality actually flows (switch causes door).
func pulse() -> void:
	if AppSettings.settings.reduced_motion:
		return # Phase 84: a presentation flourish, not gameplay-communicating motion — the Door's own open animation still plays.
	_pulse_t = 0.0

func _process(delta: float) -> void:
	if _pulse_t >= 0.0:
		_pulse_t += delta
		if _pulse_t > PULSE_DURATION:
			_pulse_t = -1.0
		queue_redraw()

func _draw() -> void:
	if _pulse_t >= 0.0:
		var t := clampf(_pulse_t / PULSE_DURATION, 0.0, 1.0)
		var p := from_point.lerp(to_point, t)
		draw_circle(p, PULSE_RADIUS, PULSE_COLOR)
