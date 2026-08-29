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

const ACCENT_COLOR := Palette.INTERACTIVE # V10: consolidated onto the one mechanical accent (bronze) — no separate cobalt family.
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

## V11 fix: without this, the flip tween's changing `_flip_progress` never
## triggered a redraw — CanvasItem only repaints when queue_redraw() is
## called, and nothing here called it after the initial draw. The switch
## silently never visually flipped during real gameplay (state was
## correct, the animation just never rendered) — found via a direct
## state-capture harness, not visible in any prior screenshot because
## every earlier capture happened to redraw for an unrelated reason.
func _process(_delta: float) -> void:
	queue_redraw()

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

## V18 (production rollout, direct target-image comparison): "circle +
## rotating line" read as a UI symbol, not an installed mechanism — the
## same failure the reference calls out by name. Rebuilt as a small
## rotary latch: a chamfered graphite rim around a pale recess (matching
## the Plate's own bay-material language), a tapered bronze lever/needle
## instead of a flat line, and a bronze pivot cap instead of a plain dot.
func _draw() -> void:
	_draw_housing()
	var angle := lerpf(0.0, PI / 2.0, _flip_progress)
	var dir := Vector2(cos(angle), sin(angle))
	var color := ACCENT_COLOR if is_active else INACTIVE_RING_COLOR.lerp(ACCENT_COLOR, 0.15)
	_draw_lever(dir, color)
	var pivot_r := radius * 0.16
	draw_circle(Vector2.ZERO, pivot_r, color.darkened(0.15))
	draw_circle(Vector2.ZERO, pivot_r * 0.55, color.lightened(0.2))

## A tapered polygon lever (wide at the pivot, narrow at the tip) instead
## of a uniform-width line — reads as a physical part, not a stroke.
func _draw_lever(dir: Vector2, color: Color) -> void:
	var len := radius * 0.82
	var base_w := radius * 0.16
	var tip_w := radius * 0.05
	var perp := dir.orthogonal()
	var base := dir * (radius * 0.18)
	var tip := dir * len
	var pts := PackedVector2Array([
		base + perp * base_w, tip + perp * tip_w, tip - perp * tip_w, base - perp * base_w,
		-base - perp * base_w, -tip - perp * tip_w, -tip + perp * tip_w, -base + perp * base_w,
	])
	draw_colored_polygon(pts, color)

## V10: a small recessed floor housing (same pale-recess/dark-seam
## language as PressurePlate's) so a Toggle reads as a device set into
## the room, not a line drawing floating on bare floor.
## V18: added a chamfered graphite rim (dark outer, thin light inner
## edge) — the same wall-plane material every other mechanism now shares
## — instead of a bare pale disc with a hairline stroke.
func _draw_housing() -> void:
	var r := radius * 1.2
	draw_circle(Vector2.ZERO, r, Palette.WALL_SIDE_FACE)
	draw_circle(Vector2.ZERO, r * 0.88, Palette.FLOOR_LIP)
	draw_circle(Vector2.ZERO, r * 0.8, Palette.SURFACE.darkened(0.05))
	draw_arc(Vector2.ZERO, r * 0.8, 0.0, TAU, 24, Color(0, 0, 0, 0.1), 1.5)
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
