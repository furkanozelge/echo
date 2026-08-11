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

	# V4.3 Phase 5: a toggle is a meaningful confirmed action (unlike Back),
	# so it gets the same restrained cue as a gameplay Toggle flip — but
	# only sound is unconditional; haptic only fires when turning ON, since
	# a device buzzing every time a setting is turned OFF (including
	# haptics itself) is more annoying than useful.
	_sound_toggle.toggled.connect(func(enabled: bool) -> void:
		AppSettings.set_sound_enabled(enabled)
		if enabled:
			GameAudio.play(&"toggle_switch"))
	_haptics_toggle.toggled.connect(func(enabled: bool) -> void:
		AppSettings.set_haptics_enabled(enabled)
		if enabled:
			GameHaptics.pulse(&"toggle_switch"))
	_reduced_motion_toggle.toggled.connect(func(enabled: bool) -> void:
		AppSettings.set_reduced_motion(enabled)
		GameAudio.play(&"toggle_switch"))
	_back_button.pressed.connect(func() -> void:
		GameAudio.play(&"ui_back")
		closed.emit())
