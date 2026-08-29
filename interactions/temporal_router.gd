class_name TemporalRouter
extends Area2D

## TEMPORAL ROUTER: "I set the switch NOW, and it's still set that way
## when a LATER event's signal arrives." Wraps one existing trigger
## (a Plate, by index — same "wraps a source" pattern as SignalInverter)
## and forwards its activated/deactivated state to whichever of two
## branches is CURRENTLY selected. Selection is live, player-set state via
## physically touching the router — never memory that persists across a
## loop boundary (force_reset() always returns to branch A), so this does
## NOT touch the already-rejected Temporal Door Memory pattern. See
## docs/BACKLOG.md for the full evaluation.
##
## Visual concept: a physical rail switch. A solid arm points to the
## currently-selected branch; the other branch is a faint dashed line —
## the same faint-vs-solid "reference vs. active" convention hazards
## already use, so the routing state is never a hidden rule (DESIGN.md's
## no-color-only-and-no-hidden-state rule). Player-only to flip (ActorMark
## PLAYER_ONLY) — an Echo cannot reconfigure a router, only a live Player
## decision can, matching every other actor-specific interaction.

signal branch_a_activated
signal branch_a_deactivated
signal branch_b_activated
signal branch_b_deactivated

@export var radius: float = 40.0
@export var branch_a_direction: Vector2 = Vector2(-1, 1)
@export var branch_b_direction: Vector2 = Vector2(1, 1)

const ARM_COLOR := Palette.WALL
const FAINT_COLOR := Color(Palette.WALL.r, Palette.WALL.g, Palette.WALL.b, 0.22)
const PULSE_COLOR := Color(0.161, 0.298, 0.263) # matches CausalLink's active pulse hue.
const ARM_LENGTH := 60.0

var branch_a_selected: bool = true
var _source_active: bool = false
var _flip_flash: float = 0.0

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	if _flip_flash > 0.0:
		_flip_flash = maxf(0.0, _flip_flash - delta * 3.0)
		queue_redraw()

## Connected by DataLevelRunner to the wrapped source's activated/deactivated.
func on_source_changed(active: bool) -> void:
	_source_active = active
	_emit_current(active)

func _emit_current(active: bool) -> void:
	if branch_a_selected:
		if active: branch_a_activated.emit()
		else: branch_a_deactivated.emit()
	else:
		if active: branch_b_activated.emit()
		else: branch_b_deactivated.emit()

func _on_body_entered(_body: Node2D) -> void:
	_flip()

func _flip() -> void:
	GameAudio.play(&"router_flip", &"player")
	GameHaptics.pulse(&"router_flip", &"player")
	if _source_active:
		# Live reroute: close whatever the old branch was driving before
		# opening the new one, so a signal currently in flight follows the
		# switch instantly rather than briefly satisfying both branches.
		_emit_current(false)
		branch_a_selected = not branch_a_selected
		_emit_current(true)
	else:
		branch_a_selected = not branch_a_selected
	_flip_flash = 1.0
	queue_redraw()

func force_reset() -> void:
	branch_a_selected = true
	_source_active = false
	_flip_flash = 0.0
	queue_redraw()

func _draw() -> void:
	draw_circle(Vector2.ZERO, radius * 0.5, Palette.SURFACE.darkened(0.05))
	draw_arc(Vector2.ZERO, radius * 0.5, 0.0, TAU, 24, Color(0, 0, 0, 0.1), 1.5)
	_draw_branch(branch_a_direction, branch_a_selected)
	_draw_branch(branch_b_direction, branch_b_selected())
	draw_circle(Vector2.ZERO, 8.0, ARM_COLOR)
	if _flip_flash > 0.001:
		draw_arc(Vector2.ZERO, radius * (0.5 + 0.5 * (1.0 - _flip_flash)), 0.0, TAU, 24,
			Color(PULSE_COLOR.r, PULSE_COLOR.g, PULSE_COLOR.b, PULSE_COLOR.a * _flip_flash), 2.0)
	ActorMark.draw(self, ActorMark.Kind.PLAYER_ONLY, Vector2.ZERO, radius * 0.32)

func branch_b_selected() -> bool:
	return not branch_a_selected

func _draw_branch(direction: Vector2, selected: bool) -> void:
	var dir := direction.normalized()
	var end := dir * ARM_LENGTH
	if selected:
		draw_line(Vector2.ZERO, end, ARM_COLOR, 4.0)
		draw_circle(end, 4.0, ARM_COLOR)
	else:
		var dash_count := 6
		for i in dash_count:
			if i % 2 == 0:
				var t0 := float(i) / dash_count
				var t1 := float(i + 1) / dash_count
				draw_line(dir * ARM_LENGTH * t0, dir * ARM_LENGTH * t1, FAINT_COLOR, 2.0)
