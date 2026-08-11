class_name ToggleSwitch
extends Area2D

## LATCH (Campaign v2's first new primitive): flips on the first
## compatible actor to enter and STAYS flipped until an explicit
## loop-boundary reset — continued occupancy after the flip is
## irrelevant, unlike PressurePlate. New temporal decision: ORDER. A
## brief action by an earlier self can permanently (for the rest of the
## loop) change the environment for a later self.
##
## Same public interface as PressurePlate (`is_active`/`activated`/
## `deactivated`/`force_reset`) so it plugs into DataLevelRunner's
## existing AND-gate wiring unchanged — a Door doesn't care whether the
## thing gating it is a Plate or a Toggle.

signal activated
signal deactivated

@export var radius: float = 32.0

const ACCENT_COLOR := Color(0.196, 0.42, 0.63) # DESIGN.md toggle accent — cobalt.
const INACTIVE_RING_COLOR := Color(0.541, 0.506, 0.443)
const FLIP_DURATION := 0.18

var is_active: bool = false
## ORDER enforcement (DataLevelRunner's requires_before): while locked, a
## contact is silently ignored — no flip, no signal — same as if the actor
## had never touched it. Unlocked externally once the required toggles are
## all active. Defaults unlocked so most toggles (no ordering requirement)
## behave exactly as before.
var locked: bool = false
var _flip_progress: float = 0.0 # 0 = off pose, 1 = on pose.
var _pin_amount: float = 0.0 # V5 Part I: 0 retracted, 1 blocking — see set_locked().

func _ready() -> void:
	body_entered.connect(_on_entered)
	area_entered.connect(_on_entered)

func _on_entered(who: Node) -> void:
	if is_active or locked:
		return
	is_active = true
	_play_flip(1.0)
	var source: StringName = &"player" if who is CharacterBody2D else &"echo"
	GameAudio.play(&"toggle_switch", source)
	GameHaptics.pulse(&"toggle_switch", source)
	activated.emit()

## V5 Part I/21: a MECHANICALLY BLOCKED read, not a plain grey/slash —
## a small stopper physically retracts when the prerequisite is met,
## the same "condition satisfied -> physical release" language as
## Door's requirement slots.
func set_locked(value: bool) -> void:
	locked = value
	if is_inside_tree():
		var tween := create_tween()
		tween.tween_property(self, "_pin_amount", 1.0 if value else 0.0, FLIP_DURATION) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		_pin_amount = 1.0 if value else 0.0
	queue_redraw()

## Authoritative loop-boundary reset — same contract as PressurePlate.force_reset().
func force_reset() -> void:
	if not is_active:
		return
	is_active = false
	_play_flip(0.0)
	deactivated.emit()

func _play_flip(target: float) -> void:
	if not is_inside_tree():
		_flip_progress = target
		queue_redraw()
		return
	var tween := create_tween()
	tween.tween_property(self, "_flip_progress", target, FLIP_DURATION).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _draw() -> void:
	# A short bar that rotates from horizontal (off) to vertical (on) —
	# the FLIP verb: silhouette itself communicates state, not color alone.
	var angle := lerpf(0.0, PI / 2.0, _flip_progress)
	var half_len := radius * 0.85
	var dir := Vector2(cos(angle), sin(angle))
	var color := Color(ACCENT_COLOR.r, ACCENT_COLOR.g, ACCENT_COLOR.b, 1.0) if is_active else INACTIVE_RING_COLOR
	draw_line(-dir * half_len, dir * half_len, color, 6.0, true)
	draw_circle(Vector2.ZERO, 5.0, color)
	# Faint base ring, always present, so the switch reads as an object
	# even before it's ever touched.
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 28, Color(INACTIVE_RING_COLOR.r, INACTIVE_RING_COLOR.g, INACTIVE_RING_COLOR.b, 0.35), 1.5)
	if _pin_amount > 0.01:
		# A stopper positioned at the bar's "on" angle (PI/2), physically
		# in the way of the rotation it's blocking — retracts outward
		# along its own axis as the prerequisite clears, not a fade.
		var pin_dir := Vector2(cos(PI / 2.0 + 0.35), sin(PI / 2.0 + 0.35))
		var pin_base := pin_dir * (radius * 0.55)
		var pin_tip := pin_dir * (radius * (0.55 + 0.4 * _pin_amount))
		var perp := pin_dir.orthogonal() * 3.0
		var alpha := 0.9 * _pin_amount
		draw_line(pin_base - perp, pin_tip - perp, Color(INACTIVE_RING_COLOR.r, INACTIVE_RING_COLOR.g, INACTIVE_RING_COLOR.b, alpha), 3.0, true)
		draw_line(pin_base + perp, pin_tip + perp, Color(INACTIVE_RING_COLOR.r, INACTIVE_RING_COLOR.g, INACTIVE_RING_COLOR.b, alpha), 3.0, true)
