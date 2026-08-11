extends CanvasLayer

## Smallest worthwhile product front door (Phase 2 of the V4.1 brief).
## Not a menu system: three actions, no accounts/news/store/social. The
## title treatment is the one piece of "identity" work this pass does —
## see _build_wordmark() — built from Labels/geometry, no external asset.
##
## FIRST LAUNCH (no completed levels yet): primary action reads "Start"
## and goes straight to the current/first level, skipping Level Select
## entirely — a new player should be moving within seconds, not choosing
## from a grid of one unlocked card.
## RETURNING PLAYER: primary action reads "Continue" and resumes wherever
## CampaignProgress.current points.
## Both cases route through the same `continue_requested` signal; the
## caller (main.gd) already knows how to play a level by id.

signal continue_requested(id: StringName)
signal levels_requested
signal settings_requested

@onready var _continue_button: Button = $SafeAreaRoot/VBox/ContinueButton
@onready var _levels_button: Button = $SafeAreaRoot/VBox/LevelsButton
@onready var _settings_button: Button = $SafeAreaRoot/VBox/SettingsButton

var _progress: CampaignProgress

func show_progress(progress: CampaignProgress) -> void:
	_progress = progress
	var first_launch := progress.completed.is_empty()
	_continue_button.text = "Start" if first_launch else "Continue"

func _ready() -> void:
	_style_primary_button()
	_continue_button.pressed.connect(func() -> void:
		GameAudio.play(&"ui_primary")
		GameHaptics.pulse(&"ui_primary")
		continue_requested.emit(_progress.current))
	_levels_button.pressed.connect(func() -> void:
		GameAudio.play(&"ui_back")
		levels_requested.emit())
	_settings_button.pressed.connect(func() -> void:
		GameAudio.play(&"ui_back")
		settings_requested.emit())

## Continue/Start is the one dominant action on this screen (Phase 2:
## "Continue is dominant") — everything else stays a quiet text link.
func _style_primary_button() -> void:
	_continue_button.flat = false # see Level Select's flat=true gotcha, STATUS.md Notes.
	var style := StyleBoxFlat.new()
	style.bg_color = Palette.PLAYER
	# V5.1: one corner cut square instead of uniformly rounded — a faint
	# echo of the Player token's own asymmetric faceted silhouette (its
	# concave back notch), so the app's one dominant button carries a hint
	# of the game's visual DNA instead of reading as a generic rounded-rect
	# SaaS button.
	style.corner_radius_top_left = 16
	style.corner_radius_top_right = 16
	style.corner_radius_bottom_left = 2
	style.corner_radius_bottom_right = 16
	_continue_button.add_theme_stylebox_override("normal", style)
	_continue_button.add_theme_stylebox_override("hover", style)
	_continue_button.add_theme_stylebox_override("pressed", style)
	_continue_button.add_theme_stylebox_override("focus", style)
