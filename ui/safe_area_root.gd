class_name SafeAreaRoot
extends Control

## Applies device safe-area insets as margins on a full-rect Control,
## so children never render under notches/rounded corners/system bars.

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_apply_safe_area()
	get_tree().root.size_changed.connect(_apply_safe_area)

func _apply_safe_area() -> void:
	var window_size := DisplayServer.window_get_size()
	if window_size.x <= 0 or window_size.y <= 0:
		return
	var offsets := compute_safe_area_offsets(window_size, DisplayServer.get_display_safe_area())
	offset_left = offsets[0]
	offset_top = offsets[1]
	offset_right = offsets[2]
	offset_bottom = offsets[3]

## Pure function, isolated for testing: given the window size and whatever
## the platform reports as its safe area, returns [left, top, right,
## bottom] Control offsets.
##
## get_display_safe_area() has been observed returning coordinates that
## don't correspond to this window at all on some desktop platforms (e.g.
## screen-space rather than window-space) — applying that as-is can push
## the entire UI off-screen. Only trust it when it plausibly describes an
## inset that actually fits within the window; otherwise assume there's
## no safe-area adjustment needed (the correct default for any device
## without notches/rounded corners, and also the safe fallback if the
## API is simply lying).
static func compute_safe_area_offsets(window_size: Vector2i, safe: Rect2i) -> Array:
	var safe_end := safe.position + safe.size
	var plausible := safe.position.x >= 0 and safe.position.y >= 0 \
		and safe_end.x <= window_size.x and safe_end.y <= window_size.y \
		and safe.size.x > 0 and safe.size.y > 0

	if not plausible:
		return [0, 0, 0, 0]

	return [
		safe.position.x,
		safe.position.y,
		-(window_size.x - safe_end.x),
		-(window_size.y - safe_end.y),
	]
