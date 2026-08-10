class_name MovementInput
extends Node

## Relative-drag ("floating stick") one-finger movement input.
##
## Touch/click establishes a temporary origin at the press point; the drag
## vector from that origin (past a deadzone, clamped to a max radius) becomes
## the move direction. Desktop mouse input is supported only so this can be
## developed/tested without a touch device — it must never diverge from the
## touch behavior PlayerController relies on.

@export var deadzone_px: float = 12.0
@export var max_radius_px: float = 140.0

var _active: bool = false
var _touch_index: int = -1 ## -1 while tracking mouse instead of a finger.
var _origin: Vector2 = Vector2.ZERO
var _current: Vector2 = Vector2.ZERO

## Normalized, clamped [0,1]-magnitude move vector for the current frame.
func get_move_vector() -> Vector2:
	if not _active:
		return Vector2.ZERO

	var delta := _current - _origin
	var distance := delta.length()
	if distance <= deadzone_px:
		return Vector2.ZERO

	var usable_radius := max_radius_px - deadzone_px
	var magnitude := 1.0
	if usable_radius > 0.0:
		magnitude = clampf((distance - deadzone_px) / usable_radius, 0.0, 1.0)

	return delta.normalized() * magnitude

## Mobile interruption safety: the OS does not reliably deliver a touch-up
## event when the app is backgrounded mid-drag (a notification, the home
## gesture, a call). Without this, `_active` stays stuck true with a stale
## origin/current, and the Player would lurch on resume using leftover
## touch data instead of waiting for fresh input. These notifications are
## delivered to every Node regardless of pause state, so this fires even
## if the whole tree is also paused on focus loss.
func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST:
			_stop()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_on_screen_touch(event)
	elif event is InputEventScreenDrag:
		_on_screen_drag(event)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_on_mouse_button(event)
	elif event is InputEventMouseMotion:
		_on_mouse_motion(event)

func _on_screen_touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		if _active:
			return # One-finger core play: ignore additional fingers.
		_active = true
		_touch_index = event.index
		_origin = event.position
		_current = event.position
	elif event.index == _touch_index:
		_stop()

func _on_screen_drag(event: InputEventScreenDrag) -> void:
	if _active and event.index == _touch_index:
		_current = event.position

func _on_mouse_button(event: InputEventMouseButton) -> void:
	if event.pressed:
		if _active:
			return
		_active = true
		_touch_index = -1
		_origin = event.position
		_current = event.position
	elif _touch_index == -1:
		_stop()

func _on_mouse_motion(event: InputEventMouseMotion) -> void:
	if _active and _touch_index == -1:
		_current = event.position

func _stop() -> void:
	_active = false
	_touch_index = -1
	_origin = Vector2.ZERO
	_current = Vector2.ZERO
