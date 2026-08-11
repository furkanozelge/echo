class_name EchoAnchor
extends Node2D

## V5 NEW MECHANIC (accepted from paper evaluation, see docs/BACKLOG.md):
## activates when a COMMITTED Echo's FINAL recorded position lies inside
## the anchor's radius — not occupancy, not crossing, a fact about where a
## recording ends. New temporal decision: WHERE SHOULD MY PAST SELF
## FINISH? Gives manual End Loop (previously just "a shorter Echo path")
## a genuine puzzle payoff.
##
## Deliberately NOT an Area2D reacting to live overlap: EchoPlayback has no
## solid collision and nothing about "an Echo is currently near this point"
## is the actual rule — the rule is about the RECORDING's last frame, a
## fact only known once a loop commits. DataLevelRunner evaluates this
## directly against GameSession.committed_recordings (see
## _recompute_echo_anchors()) and calls set_active_from_committed() here;
## this node owns presentation and edge-triggered signals only.
##
## Same actor-filter primitive as PressurePlate/TimedSensorGate, reusing
## the established PLAYER_ONLY/ECHO_ONLY/ANY language — though in practice
## only Echo recordings have a meaningful "final position," so ANY and
## ECHO_ONLY behave identically; PLAYER_ONLY would never activate (the
## live Player has no committed recording) and exists only for API
## consistency with the other actor-filtered triggers, not because it's a
## useful configuration.

signal activated
signal deactivated

@export var radius: float = 42.0

const ANCHOR_COLOR := Color(0.851, 0.557, 0.298) # DESIGN.md interactive accent — same family as Plate/Door.
const CAVITY_COLOR := Color(Palette.PLAYER.r, Palette.PLAYER.g, Palette.PLAYER.b, 0.4) # Echo-outline language for the empty cavity.
const RESOLVE_DURATION := 0.3

var is_active: bool = false
var _t: float = 0.0
var _resolve_progress: float = 0.0 # 0 empty cavity, 1 Echo contour settled in.

func _ready() -> void:
	queue_redraw()

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

## Called by DataLevelRunner after every commit/undo/restart — edge-
## triggered, so activated/deactivated only fire on a real state change.
func set_active_from_committed(active: bool) -> void:
	if active == is_active:
		return
	is_active = active
	if is_active:
		_play_settle()
		GameAudio.play(&"echo_anchor_settle")
		activated.emit()
	else:
		if is_inside_tree():
			var tween := create_tween()
			tween.tween_property(self, "_resolve_progress", 0.0, RESOLVE_DURATION * 0.6) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		else:
			_resolve_progress = 0.0
		deactivated.emit()

func _play_settle() -> void:
	if AppSettings.settings.reduced_motion or not is_inside_tree():
		_resolve_progress = 1.0
		queue_redraw()
		return
	_resolve_progress = 0.0
	var tween := create_tween()
	tween.tween_property(self, "_resolve_progress", 1.0, RESOLVE_DURATION) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _draw() -> void:
	# Empty state: a faint temporal-footprint bracket (same "two opposing
	# arcs" motif as EchoFinalMarker) — an Echo-shaped cavity, not a plain
	# circle, so this reads as "a place an Echo can rest" from a glance.
	var breathe := 1.0 if AppSettings.settings.reduced_motion else 0.94 + 0.06 * sin(_t * 1.1)
	var r := radius * breathe
	if _resolve_progress < 0.999:
		var idle_alpha := 1.0 - _resolve_progress
		draw_arc(Vector2.ZERO, r, -0.4, 0.4, 10, Color(CAVITY_COLOR.r, CAVITY_COLOR.g, CAVITY_COLOR.b, CAVITY_COLOR.a * idle_alpha), 2.5)
		draw_arc(Vector2.ZERO, r, PI - 0.4, PI + 0.4, 10, Color(CAVITY_COLOR.r, CAVITY_COLOR.g, CAVITY_COLOR.b, CAVITY_COLOR.a * idle_alpha), 2.5)
		draw_arc(Vector2.ZERO, r, PI / 2.0 - 0.4, PI / 2.0 + 0.4, 10, Color(CAVITY_COLOR.r, CAVITY_COLOR.g, CAVITY_COLOR.b, CAVITY_COLOR.a * idle_alpha), 2.5)
		draw_arc(Vector2.ZERO, r, -PI / 2.0 - 0.4, -PI / 2.0 + 0.4, 10, Color(CAVITY_COLOR.r, CAVITY_COLOR.g, CAVITY_COLOR.b, CAVITY_COLOR.a * idle_alpha), 2.5)
	if _resolve_progress > 0.001:
		# Settled state: the Echo's own faceted contour fills the cavity —
		# "this past self ends exactly here," a strong satisfying alignment.
		var scale := radius * 0.6 * _resolve_progress
		var pts := PackedVector2Array([
			Vector2(1.3, 0.0), Vector2(0.35, 0.85), Vector2(-0.15, 0.5),
			Vector2(-0.6, 0.0), Vector2(-0.15, -0.5), Vector2(0.35, -0.85),
		])
		for i in pts.size():
			pts[i] *= scale
		pts.append(pts[0])
		draw_polyline(pts, Color(ANCHOR_COLOR.r, ANCHOR_COLOR.g, ANCHOR_COLOR.b, _resolve_progress), 3.0, true)
