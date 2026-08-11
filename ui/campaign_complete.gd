extends CanvasLayer

## Intentional campaign-end state (V4.2 Phase 30/31): the previous
## behavior silently dropped the player back at Level Select with zero
## acknowledgement after the final level. No story, no stats dashboard —
## a restrained resolve, slightly more breathing room than a normal level
## completion (Phase 31), then Levels/Home.

signal levels_requested
signal home_requested

@onready var _levels_button: Button = $SafeAreaRoot/VBox/LevelsButton
@onready var _home_button: Button = $SafeAreaRoot/VBox/HomeButton

func _ready() -> void:
	GameAudio.play(&"campaign_complete")
	_style_primary_button()
	_levels_button.pressed.connect(func() -> void:
		GameAudio.play(&"ui_primary")
		levels_requested.emit())
	_home_button.pressed.connect(func() -> void:
		GameAudio.play(&"ui_back")
		home_requested.emit())

func _style_primary_button() -> void:
	_levels_button.flat = false
	var style := StyleBoxFlat.new()
	style.bg_color = Palette.PLAYER
	style.corner_radius_top_left = 16
	style.corner_radius_top_right = 16
	style.corner_radius_bottom_left = 16
	style.corner_radius_bottom_right = 16
	_levels_button.add_theme_stylebox_override("normal", style)
	_levels_button.add_theme_stylebox_override("hover", style)
	_levels_button.add_theme_stylebox_override("pressed", style)
	_levels_button.add_theme_stylebox_override("focus", style)
