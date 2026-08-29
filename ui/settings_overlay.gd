extends CanvasLayer

## Minimal settings surface (Phase 6 of the V4.1 brief): Sound, Haptics,
## Reduced Motion — nothing else, because nothing else exists yet (no
## music system, no accessibility options beyond motion). Reachable from
## both Home and Pause; closing always just emits `closed` and lets the
## caller decide what to show next, so this scene never needs to know
## whether it was opened from the title or mid-level.

signal closed

@onready var _card: PanelContainer = $SafeAreaRoot/VBox/Card
@onready var _sound_toggle: Control = $SafeAreaRoot/VBox/Card/CardVBox/SoundRow/Toggle
@onready var _haptics_toggle: Control = $SafeAreaRoot/VBox/Card/CardVBox/HapticsRow/Toggle
@onready var _reduced_motion_toggle: Control = $SafeAreaRoot/VBox/Card/CardVBox/ReducedMotionRow/Toggle
@onready var _back_button: Button = $SafeAreaRoot/VBox/BackButton

func _ready() -> void:
	_style_back_button()
	_style_card()
	var settings: Settings = AppSettings.settings
	_sound_toggle.pressed_state = settings.sound_enabled
	_haptics_toggle.pressed_state = settings.haptics_enabled
	_reduced_motion_toggle.pressed_state = settings.reduced_motion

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

## Full product convergence pass: rows previously floated directly on the
## bare backdrop with no container at all -- a real capture matched the
## brief's complaint exactly ("content floats in huge empty area... no
## physical card/panel language"). One grouped card, same warm-ivory/
## hairline-border/soft-shadow material as every other card in this UI
## system (Pause's sheet, Market's cards, Home's secondary buttons).
func _style_card() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Palette.BACKGROUND
	style.set_corner_radius_all(18)
	style.set_border_width_all(1)
	style.border_color = Color(Palette.INTERACTIVE.r, Palette.INTERACTIVE.g, Palette.INTERACTIVE.b, 0.3)
	style.shadow_color = Color(0.11, 0.09, 0.07, 0.08)
	style.shadow_size = 10
	style.shadow_offset = Vector2(0, 3)
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	_card.add_theme_stylebox_override("panel", style)

## Visual product pass (UI system unification): same compact secondary-
## button card Home/Pause now both use for their own Back/Levels/Settings
## actions — Back was still a bare flat text label, the last screen in
## the four-screen set (Home/Levels/Pause/Settings) still using it.
func _style_back_button() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(Palette.TEXT_PRIMARY.r, Palette.TEXT_PRIMARY.g, Palette.TEXT_PRIMARY.b, 0.045)
	style.set_corner_radius_all(12)
	style.set_border_width_all(1)
	style.border_color = Color(Palette.INTERACTIVE.r, Palette.INTERACTIVE.g, Palette.INTERACTIVE.b, 0.3)
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	style.content_margin_left = 24
	style.content_margin_right = 24
	var hover_style: StyleBoxFlat = style.duplicate()
	hover_style.bg_color = Color(Palette.TEXT_PRIMARY.r, Palette.TEXT_PRIMARY.g, Palette.TEXT_PRIMARY.b, 0.08)
	_back_button.flat = false
	_back_button.custom_minimum_size = Vector2(140, 46)
	_back_button.add_theme_stylebox_override("normal", style)
	_back_button.add_theme_stylebox_override("hover", hover_style)
	_back_button.add_theme_stylebox_override("pressed", hover_style)
	_back_button.add_theme_stylebox_override("focus", style)
	_back_button.add_theme_color_override("font_color", Palette.TEXT_PRIMARY)
	_back_button.add_theme_color_override("font_hover_color", Palette.TEXT_PRIMARY)
