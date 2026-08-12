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

const CARD_SIZE := Vector2(64, 80)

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

## V6 (visual rebuild): replaces the old numbered rounded-rect-with-
## border-color button (read as a settings/dashboard grid in this pass's
## BEFORE audit — the single worst offender found) with the game's own
## token silhouette (see ui/level_token.gd) plus a small quiet caption
## number underneath for orientation. State is now communicated by SHAPE
## FILL (hollow/indigo/green), matching how Player/Echo/Exit already
## communicate state elsewhere, not by button chrome.
const TOKEN_SIZE := Vector2(48, 48)

func _make_card(id: StringName, number: int) -> Control:
	var unlocked := _progress.is_unlocked(id)
	var completed := _progress.is_completed(id)

	var button := Button.new()
	button.custom_minimum_size = CARD_SIZE
	button.flat = true
	button.text = ""
	button.disabled = not unlocked
	button.focus_mode = Control.FOCUS_ALL

	var token := Control.new()
	token.set_script(preload("res://ui/level_token.gd"))
	token.mouse_filter = Control.MOUSE_FILTER_IGNORE
	token.custom_minimum_size = TOKEN_SIZE
	token.size = TOKEN_SIZE
	token.position = (CARD_SIZE - TOKEN_SIZE) / 2.0 - Vector2(0, 8)
	if completed:
		token.state = 2 # LevelToken.State.COMPLETED
	elif unlocked:
		token.state = 1 # LevelToken.State.AVAILABLE
	else:
		token.state = 0 # LevelToken.State.LOCKED
	button.add_child(token)

	var caption := Label.new()
	caption.text = str(number)
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size", 12)
	caption.add_theme_color_override("font_color", Palette.TEXT_MUTED if unlocked else Color(Palette.TEXT_MUTED.r, Palette.TEXT_MUTED.g, Palette.TEXT_MUTED.b, 0.5))
	caption.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	caption.position.y = CARD_SIZE.y - 18
	button.add_child(caption)

	if unlocked:
		button.pressed.connect(level_selected.emit.bind(id))
	return button
