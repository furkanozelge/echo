extends Control

## Applies device safe-area insets as margins on a full-rect Control,
## so children never render under notches/rounded corners/system bars.

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_apply_safe_area()
	get_tree().root.size_changed.connect(_apply_safe_area)

func _apply_safe_area() -> void:
	var window_size := DisplayServer.window_get_size()
	var safe := DisplayServer.get_display_safe_area()
	if window_size.x <= 0 or window_size.y <= 0:
		return

	offset_left = safe.position.x
	offset_top = safe.position.y
	offset_right = -(window_size.x - (safe.position.x + safe.size.x))
	offset_bottom = -(window_size.y - (safe.position.y + safe.size.y))
