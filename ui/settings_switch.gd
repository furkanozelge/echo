extends Control

## V11: replaces the default Godot CheckButton — a small custom rail
## switch, same material family as the rest of the app (pale recessed
## housing, bronze accent) but its own distinct form from the gameplay
## ToggleSwitch's rotating-bar mechanism, so Settings doesn't read as a
## borrowed gameplay object dropped into a menu.

signal toggled(pressed: bool)

@export var pressed_state: bool = false:
	set(value):
		pressed_state = value
		_slide = 1.0 if value else 0.0
		queue_redraw()

const RAIL_SIZE := Vector2(52, 28)
const KNOB_RADIUS := 11.0

var _slide: float = 0.0 # animated toward pressed_state.

func _ready() -> void:
	custom_minimum_size = RAIL_SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	gui_input.connect(_on_gui_input)

func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed or (event is InputEventMouseButton and event.pressed):
		pressed_state = not pressed_state
		var tween := create_tween()
		tween.tween_property(self, "_slide", 1.0 if pressed_state else 0.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		toggled.emit(pressed_state)
		accept_event()

func _draw() -> void:
	var r := RAIL_SIZE.y * 0.5
	var rail := StyleBoxFlat.new()
	rail.bg_color = Palette.SURFACE.darkened(0.06)
	rail.set_corner_radius_all(int(r))
	draw_style_box(rail, Rect2(Vector2.ZERO, RAIL_SIZE))
	var seam := StyleBoxFlat.new()
	seam.bg_color = Color(0, 0, 0, 0)
	seam.set_corner_radius_all(int(r))
	seam.set_border_width_all(1)
	seam.border_color = Color(0, 0, 0, 0.12)
	draw_style_box(seam, Rect2(Vector2.ZERO, RAIL_SIZE))

	var knob_x := lerpf(r, RAIL_SIZE.x - r, _slide)
	var knob_center := Vector2(knob_x, r)
	var knob_color := Palette.INTERACTIVE if pressed_state else Color(0.541, 0.506, 0.443)
	draw_circle(knob_center, KNOB_RADIUS, knob_color)
	draw_circle(knob_center + Vector2(-1, -1), KNOB_RADIUS * 0.4, Color(1, 1, 1, 0.25))
