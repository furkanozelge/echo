extends CanvasLayer

## In-game Pause (Phase 4/5). Deliberately dumb: this node owns no pause
## state itself — main.gd owns pause ownership (manual vs. background, see
## its `_update_pause()`), this is just the presentation + the four
## available actions. Compact centered sheet, not a full-bleed modal —
## puzzle stays faintly visible behind via the semi-transparent backdrop.
##
## Godot detail: `process_mode = PROCESS_MODE_ALWAYS` is required on this
## whole scene, because it must remain interactive (Resume must be
## clickable) while `get_tree().paused == true` freezes everything else.

signal resume_requested
signal restart_requested
signal levels_requested
signal settings_requested

@onready var _sheet: PanelContainer = $SafeAreaRoot/Sheet
@onready var _resume_button: Button = $SafeAreaRoot/Sheet/VBox/ResumeButton
@onready var _restart_button: Button = $SafeAreaRoot/Sheet/VBox/RestartButton
@onready var _levels_button: Button = $SafeAreaRoot/Sheet/VBox/LevelsButton
@onready var _settings_button: Button = $SafeAreaRoot/Sheet/VBox/SettingsButton

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_style_sheet()
	_style_primary_button()

## V5.1 bug fix: the Sheet PanelContainer never had an explicit background,
## so it fell back to Godot's default gray panel stylebox — a real,
## screenshot-confirmed contrast bug, since RestartButton/LevelsButton/
## SettingsButton use Palette.TEXT_MUTED, a tone tuned to sit on
## Palette.SURFACE/BACKGROUND, not on that default gray (crushed them to
## near-illegible). Also happened to be exactly the "default Godot UI"
## look the project's design direction avoids everywhere else.
func _style_sheet() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Palette.SURFACE
	style.corner_radius_top_left = 18
	style.corner_radius_top_right = 18
	style.corner_radius_bottom_left = 18
	style.corner_radius_bottom_right = 18
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 20
	style.content_margin_bottom = 20
	_sheet.add_theme_stylebox_override("panel", style)
	_resume_button.pressed.connect(func() -> void:
		GameAudio.play(&"ui_primary")
		GameHaptics.pulse(&"ui_primary")
		resume_requested.emit())
	_restart_button.pressed.connect(func() -> void:
		GameAudio.play(&"ui_back")
		restart_requested.emit())
	_levels_button.pressed.connect(func() -> void:
		GameAudio.play(&"ui_back")
		levels_requested.emit())
	_settings_button.pressed.connect(func() -> void:
		GameAudio.play(&"ui_back")
		settings_requested.emit())

func _style_primary_button() -> void:
	_resume_button.flat = false
	var style := StyleBoxFlat.new()
	style.bg_color = Palette.PLAYER
	style.corner_radius_top_left = 14
	style.corner_radius_top_right = 14
	style.corner_radius_bottom_left = 14
	style.corner_radius_bottom_right = 14
	_resume_button.add_theme_stylebox_override("normal", style)
	_resume_button.add_theme_stylebox_override("hover", style)
	_resume_button.add_theme_stylebox_override("pressed", style)
	_resume_button.add_theme_stylebox_override("focus", style)
