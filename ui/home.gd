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
signal market_requested
signal settings_requested

@onready var _continue_button: Button = $SafeAreaRoot/VBox/ContinueButton
@onready var _levels_button: Button = $SafeAreaRoot/VBox/LevelsButton
@onready var _market_button: Button = $SafeAreaRoot/VBox/MarketButton
@onready var _settings_button: Button = $SafeAreaRoot/VBox/SettingsButton
@onready var _progress_caption: Label = $SafeAreaRoot/VBox/ProgressCaption

var _progress: CampaignProgress

## Screen-space convergence pass (brief section 36/38): the previous pass
## filled the lower breathing area with a decorative dot row that carried
## no real information (just a hardcoded progress=1.0) -- exactly the
## "fake decorative UI that implies state" the brief calls out. Removed
## the dots; replaced with a caption built from REAL CampaignProgress data
## (current chapter + level number via CampaignRegistryFinal), shown only
## once real progress exists so a fresh install doesn't show "Level 1 of
## 26" noise under a button that already says "Start".
func show_progress(progress: CampaignProgress) -> void:
	_progress = progress
	var first_launch := progress.completed.is_empty()
	_continue_button.text = "Start" if first_launch else "Continue"
	if first_launch:
		_progress_caption.text = ""
	else:
		var chapter := CampaignRegistryFinal.chapter_for(progress.current)
		var level_num := CampaignRegistryFinal.index_of(progress.current) + 1
		var total := CampaignRegistryFinal.ORDER.size()
		_progress_caption.text = "%s · Level %d of %d" % [chapter, level_num, total]

func _ready() -> void:
	_style_primary_button()
	_style_secondary_buttons()
	_continue_button.pressed.connect(func() -> void:
		GameAudio.play(&"ui_primary")
		GameHaptics.pulse(&"ui_primary")
		continue_requested.emit(_progress.current))
	_levels_button.pressed.connect(func() -> void:
		GameAudio.play(&"ui_back")
		levels_requested.emit())
	_market_button.pressed.connect(func() -> void:
		GameAudio.play(&"ui_back")
		market_requested.emit())
	_settings_button.pressed.connect(func() -> void:
		GameAudio.play(&"ui_back")
		settings_requested.emit())

## Continue/Start is the one dominant action on this screen (Phase 2:
## "Continue is dominant") — everything else stays a quiet text link.
func _style_primary_button() -> void:
	_continue_button.flat = false # see Level Select's flat=true gotcha, STATUS.md Notes.
	# V11: the flat navy rect still read as a generic rounded-rect SaaS
	# button once actually screenshotted — gave it the same two-tone
	# bevel material every gameplay mechanism now shares (a lighter top
	# edge, darker base) plus a bolder asymmetric corner cut, so the
	# app's one dominant action carries the game's own material language
	# instead of borrowing generic UI chrome.
	var style := StyleBoxFlat.new()
	style.bg_color = Palette.PLAYER
	style.corner_radius_top_left = 18
	style.corner_radius_top_right = 18
	style.corner_radius_bottom_left = 4
	style.corner_radius_bottom_right = 18
	style.border_width_top = 2
	style.border_color = Color(1, 1, 1, 0.14)
	style.shadow_color = Color(0.11, 0.09, 0.07, 0.10)
	style.shadow_size = 8
	style.shadow_offset = Vector2(0, 3)
	_continue_button.add_theme_stylebox_override("normal", style)
	_continue_button.add_theme_stylebox_override("hover", style)
	_continue_button.add_theme_stylebox_override("pressed", style)
	_continue_button.add_theme_stylebox_override("focus", style)
	# A thin bronze underline beneath the quiet secondary links — the
	# "minimal architectural underline" language instead of more buttons.
	var line := ColorRect.new()
	line.color = Color(Palette.INTERACTIVE.r, Palette.INTERACTIVE.g, Palette.INTERACTIVE.b, 0.4)
	line.custom_minimum_size = Vector2(28, 1.5)
	line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_continue_button.get_parent().add_child(line)
	_continue_button.get_parent().move_child(line, _continue_button.get_index() + 1)

## Visual product pass: Levels/Settings were bare flat=true text with no
## container at all -- at a glance they read as inert labels, not
## navigation, and the hierarchy gap against Continue's solid navy card
## was the whole screen's "one heavy button + tiny links" problem. A
## quiet compact card (pale ivory fill, hairline bronze border, no shadow)
## gives them real tap affordance and a comfortable hit region without
## competing with Continue for primary weight.
func _style_secondary_buttons() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(Palette.TEXT_PRIMARY.r, Palette.TEXT_PRIMARY.g, Palette.TEXT_PRIMARY.b, 0.045)
	style.corner_radius_top_left = 12
	style.corner_radius_top_right = 12
	style.corner_radius_bottom_left = 12
	style.corner_radius_bottom_right = 12
	style.border_width_top = 1
	style.border_width_bottom = 1
	style.border_width_left = 1
	style.border_width_right = 1
	style.border_color = Color(Palette.INTERACTIVE.r, Palette.INTERACTIVE.g, Palette.INTERACTIVE.b, 0.3)
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	style.content_margin_left = 28
	style.content_margin_right = 28
	var hover_style: StyleBoxFlat = style.duplicate()
	hover_style.bg_color = Color(Palette.TEXT_PRIMARY.r, Palette.TEXT_PRIMARY.g, Palette.TEXT_PRIMARY.b, 0.08)
	for btn in [_levels_button, _market_button, _settings_button]:
		btn.flat = false
		btn.custom_minimum_size = Vector2(200, 52)
		btn.add_theme_stylebox_override("normal", style)
		btn.add_theme_stylebox_override("hover", hover_style)
		btn.add_theme_stylebox_override("pressed", hover_style)
		btn.add_theme_stylebox_override("focus", style)
		btn.add_theme_color_override("font_color", Palette.TEXT_PRIMARY)
		btn.add_theme_color_override("font_hover_color", Palette.TEXT_PRIMARY)
