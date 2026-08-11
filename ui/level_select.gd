extends CanvasLayer

## V4 redesign: player-facing level select, grouped by campaign chapter
## (CampaignRegistryFinal.chapter_for()) instead of one flat 26-button
## grid — the flat grid read as a spreadsheet, not part of the game.
## Level "cards" now use a small filled/outlined StyleBoxFlat instead of
## plain flat=true text buttons, so locked/available/completed read as
## three visually distinct STATES (shape+fill), not just font color.
##
## Still no world map, no decorative art, no per-level hand-authored
## nodes — everything generated from CampaignRegistryFinal.ORDER +
## CampaignProgress. Dev-only Prototype Select (F7) remains completely
## separate; this screen never shows mechanic names, ids, or dev labels.
##
## Root MUST be a CanvasLayer, not a bare Control: a Control parented
## directly under a Node2D (the campaign controller) never resolves a size
## against the viewport and silently renders at (0,0) with zero size — this
## was a real bug (see git history), not a style choice.

signal level_selected(id: StringName)
signal home_requested ## V4.1: back to the title/Home screen — Home is now the root screen, not this one.

const CARD_SIZE := Vector2(64, 64)

@onready var _sections: VBoxContainer = $SafeAreaRoot/Scroll/VBox/Sections
@onready var _home_button: Button = $SafeAreaRoot/Scroll/VBox/HomeButton

var _progress: CampaignProgress

func show_progress(progress: CampaignProgress) -> void:
	_progress = progress
	_rebuild()

func _ready() -> void:
	_home_button.pressed.connect(func() -> void:
		GameAudio.play(&"ui_back")
		home_requested.emit())

func _rebuild() -> void:
	for child in _sections.get_children():
		child.queue_free()

	var current_chapter := ""
	var grid: GridContainer = null
	for i in CampaignRegistryFinal.ORDER.size():
		var id: StringName = CampaignRegistryFinal.ORDER[i]
		var chapter := CampaignRegistryFinal.chapter_for(id)
		if chapter != current_chapter:
			current_chapter = chapter
			var header := Label.new()
			header.text = chapter
			header.add_theme_color_override("font_color", Palette.TEXT_MUTED)
			header.add_theme_font_size_override("font_size", 15)
			_sections.add_child(header)
			grid = GridContainer.new()
			grid.columns = 4
			grid.add_theme_constant_override("h_separation", 14)
			grid.add_theme_constant_override("v_separation", 14)
			_sections.add_child(grid)
		grid.add_child(_make_card(id, i + 1))

func _make_card(id: StringName, number: int) -> Button:
	var unlocked := _progress.is_unlocked(id)
	var completed := _progress.is_completed(id)

	var button := Button.new()
	button.custom_minimum_size = CARD_SIZE
	# NOT flat: flat=true suppressed the custom stylebox overrides below
	# entirely when this was screenshotted — the whole point of a "card"
	# state (locked/available/completed as a distinct filled/outlined
	# shape, not just font color) depends on the stylebox actually drawing.
	button.flat = false
	button.text = str(number)
	button.disabled = not unlocked
	button.add_theme_font_size_override("font_size", 20)

	var style := StyleBoxFlat.new()
	style.corner_radius_top_left = 12
	style.corner_radius_top_right = 12
	style.corner_radius_bottom_left = 12
	style.corner_radius_bottom_right = 12
	# Alpha values tuned for visibility at real screen size, not just in
	# isolation — an earlier pass at lower alpha rendered as plain text
	# with no visible card at all once actually screenshotted.
	if completed:
		style.bg_color = Color(Palette.SUCCESS.r, Palette.SUCCESS.g, Palette.SUCCESS.b, 0.14)
		style.border_color = Color(Palette.SUCCESS.r, Palette.SUCCESS.g, Palette.SUCCESS.b, 0.9)
		button.add_theme_color_override("font_color", Palette.SUCCESS)
	elif unlocked:
		style.bg_color = Color(Palette.PLAYER.r, Palette.PLAYER.g, Palette.PLAYER.b, 0.06)
		style.border_color = Color(Palette.PLAYER.r, Palette.PLAYER.g, Palette.PLAYER.b, 0.85)
		button.add_theme_color_override("font_color", Palette.TEXT_PRIMARY)
	else:
		style.bg_color = Color(Palette.WALL.r, Palette.WALL.g, Palette.WALL.b, 0.03)
		style.border_color = Color(Palette.WALL.r, Palette.WALL.g, Palette.WALL.b, 0.22)
		button.add_theme_color_override("font_disabled_color", Palette.TEXT_MUTED)
	style.border_width_left = 3
	style.border_width_top = 3
	style.border_width_right = 3
	style.border_width_bottom = 3
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("disabled", style)
	button.add_theme_stylebox_override("hover", style)

	if unlocked:
		button.pressed.connect(level_selected.emit.bind(id))
	return button
