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
	_style_secondary_buttons()

## Full product convergence pass: a real capture at the old 0.82 backdrop
## alpha + fully transparent sheet showed the reported failure exactly —
## the board bleached to near-white and the menu read as bare floating
## text with no container (brief section 77-79, "extremely washed-out...
## menu floats without a strong container"). Backdrop alpha dropped to 0.4
## (see pause_overlay.tscn) so the paused board/Player stay recognizable,
## and the sheet is now a real compact physical card — the same warm
## ivory/hairline-border/soft-shadow material every other card in this UI
## system already uses (Home's secondary buttons, Market's cards) — so
## Pause stops being the one screen with no card language of its own.
func _style_sheet() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Palette.BACKGROUND
	style.set_corner_radius_all(20)
	style.set_border_width_all(1)
	style.border_color = Color(Palette.INTERACTIVE.r, Palette.INTERACTIVE.g, Palette.INTERACTIVE.b, 0.3)
	style.shadow_color = Color(0.11, 0.09, 0.07, 0.14)
	style.shadow_size = 16
	style.shadow_offset = Vector2(0, 6)
	style.content_margin_left = 28
	style.content_margin_right = 28
	style.content_margin_top = 26
	style.content_margin_bottom = 26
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

## Visual product pass (UI system unification, brief section 38/39):
## Restart/Levels/Settings were bare flat=true text, the exact same "weak
## text link" problem Home's Levels/Settings had before this pass — and
## since Pause and Home are reachable back-to-back, the mismatch was
## obvious. Same compact card language as Home's
## _style_secondary_buttons() (ui/home.gd), not a separate style.
func _style_secondary_buttons() -> void:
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
	for btn in [_restart_button, _levels_button, _settings_button]:
		btn.flat = false
		btn.custom_minimum_size = Vector2(180, 46)
		btn.add_theme_stylebox_override("normal", style)
		btn.add_theme_stylebox_override("hover", hover_style)
		btn.add_theme_stylebox_override("pressed", hover_style)
		btn.add_theme_stylebox_override("focus", style)
		btn.add_theme_color_override("font_color", Palette.TEXT_PRIMARY)
		btn.add_theme_color_override("font_hover_color", Palette.TEXT_PRIMARY)
