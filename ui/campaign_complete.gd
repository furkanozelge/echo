extends CanvasLayer

## Intentional campaign-end state (V4.2 Phase 30/31): the previous
## behavior silently dropped the player back at Level Select with zero
## acknowledgement after the final level. No story, no stats dashboard —
## a restrained resolve, slightly more breathing room than a normal level
## completion (Phase 31), then Levels/Home.

signal levels_requested
signal home_requested

@onready var _summary_label: Label = $SafeAreaRoot/VBox/SummaryLabel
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

## Full product convergence pass (brief section 71/85): the previous
## screen showed nothing but a small badge + "ECHO LOOP / Complete" — no
## acknowledgement of how many levels that represents. Real
## CampaignProgress/AppEconomy data only (brief section 86 forbids
## fabricating stats) — a level count and the currently equipped cosmetic,
## nothing invented.
func show_progress(progress: CampaignProgress) -> void:
	var total := CampaignRegistry200.ORDER.size()
	var color := PlayerColorCatalog.get_color(AppEconomy.economy.equipped_color_id)
	var shape := PlayerShapeCatalog.get_shape(AppEconomy.economy.equipped_shape_id)
	# "N of 200", not a bare count: finishing the campaign at 200/200 and
	# finishing it having skipped nothing are different achievements, and the
	# screen should be able to tell the player which one this was.
	_summary_label.text = "%d of %d levels · %s · %s" % [
		progress.completed.size(), total, shape.display_name, color.display_name]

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
