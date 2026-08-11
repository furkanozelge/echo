extends CanvasLayer

## Minimal settings surface (Phase 6 of the V4.1 brief): Sound, Haptics,
## Reduced Motion — nothing else, because nothing else exists yet (no
## music system, no accessibility options beyond motion). Reachable from
## both Home and Pause; closing always just emits `closed` and lets the
## caller decide what to show next, so this scene never needs to know
## whether it was opened from the title or mid-level.

signal closed

@onready var _sound_toggle: CheckButton = $SafeAreaRoot/VBox/SoundRow/Toggle
@onready var _haptics_toggle: CheckButton = $SafeAreaRoot/VBox/HapticsRow/Toggle
@onready var _reduced_motion_toggle: CheckButton = $SafeAreaRoot/VBox/ReducedMotionRow/Toggle
@onready var _back_button: Button = $SafeAreaRoot/VBox/BackButton

func _ready() -> void:
	var settings: Settings = AppSettings.settings
	_sound_toggle.button_pressed = settings.sound_enabled
	_haptics_toggle.button_pressed = settings.haptics_enabled
	_reduced_motion_toggle.button_pressed = settings.reduced_motion

	_sound_toggle.toggled.connect(AppSettings.set_sound_enabled)
	_haptics_toggle.toggled.connect(AppSettings.set_haptics_enabled)
	_reduced_motion_toggle.toggled.connect(AppSettings.set_reduced_motion)
	_back_button.pressed.connect(func() -> void: closed.emit())
