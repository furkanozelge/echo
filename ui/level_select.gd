extends CanvasLayer

## V7 redesign for 200 levels: a two-stage screen instead of one flat list.
##
## The V4 screen built every level card in one scroll. At 26 that was a long
## page; at 200 it is 200 sockets constructed on every open, and a player
## looking for level 137 has to scroll past 136 of them. So the screen is now:
##
##   CHAPTERS   ten cards, each with its name, its progress, and its state
##   LEVELS     the twenty sockets of ONE chapter, with a way back
##
## Only the visible stage is built, so opening the screen constructs ten cards
## rather than two hundred (§41). The level grid is rebuilt on entry to a
## chapter and freed on leaving it.
##
## The screen opens on the chapter containing the player's current level, so
## the common case — "continue where I was" — costs no navigation at all.
##
## Root MUST be a CanvasLayer, not a bare Control: a Control parented directly
## under a Node2D (the campaign controller) never resolves a size against the
## viewport and silently renders at (0,0) with zero size — this was a real bug
## (see git history), not a style choice.

signal level_selected(id: StringName)
signal home_requested

const CARD_SIZE := Vector2(76, 96)
const TOKEN_SIZE := Vector2(40, 40)
const SOCKET_SIZE := Vector2(64, 64)
const CHAPTER_CARD_HEIGHT := 84.0
const CHAPTER_CARD_WIDTH := 400.0
const METER_WIDTH := 96.0

@onready var _sections: VBoxContainer = $SafeAreaRoot/Scroll/Center/VBox/Sections
@onready var _home_button: Button = $SafeAreaRoot/Scroll/Center/VBox/HomeButton

var _progress: CampaignProgress
var _open_chapter: int = 0 # 0 = the chapter list itself.

func show_progress(progress: CampaignProgress) -> void:
	_progress = progress
	# Open where the player actually is, not at chapter 1.
	_open_chapter = CampaignRegistry200.chapter_number_for(progress.current)
	if _open_chapter == 0:
		_open_chapter = 1
	_rebuild()

func _ready() -> void:
	_home_button.pressed.connect(func() -> void:
		GameAudio.play(&"ui_back")
		home_requested.emit())

func _rebuild() -> void:
	for child in _sections.get_children():
		child.queue_free()
	if _open_chapter == 0:
		_build_chapter_list()
	else:
		_build_chapter_levels(_open_chapter)

# --- stage 1: the chapters ---------------------------------------------------

func _build_chapter_list() -> void:
	_sections.add_child(_heading("CHAPTERS"))
	for chapter in range(1, CampaignRegistry200.CHAPTER_COUNT + 1):
		_sections.add_child(_make_chapter_card(chapter))

## A chapter is available once its first level is unlocked. Locked chapters are
## still listed — seeing that there ARE ten of them is part of reading the
## campaign's shape — but they are dimmed and inert.
func _make_chapter_card(chapter: int) -> Control:
	var ids := CampaignRegistry200.levels_in_chapter(chapter)
	var done := 0
	for id in ids:
		if _progress.is_completed(id):
			done += 1
	var unlocked: bool = not ids.is_empty() and _progress.is_unlocked(ids[0])
	var is_current: bool = chapter == CampaignRegistry200.chapter_number_for(_progress.current)

	var button := Button.new()
	button.custom_minimum_size = Vector2(CHAPTER_CARD_WIDTH, CHAPTER_CARD_HEIGHT)
	button.flat = true
	button.text = ""
	button.disabled = not unlocked
	button.focus_mode = Control.FOCUS_ALL
	# Without an explicit fill the Button sizes to its (empty) text, and each
	# row's meter lands at a different x — the progress column has to be a
	# column, not a ragged edge.
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER

	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 16)
	button.add_child(row)

	# The chapter's own state, in exactly the language a level card uses:
	# a recessed socket with the game's token in it, hollow / indigo / green.
	var seat := Control.new()
	seat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seat.custom_minimum_size = SOCKET_SIZE
	row.add_child(seat)
	var socket := Control.new()
	socket.set_script(preload("res://ui/level_socket.gd"))
	socket.mouse_filter = Control.MOUSE_FILTER_IGNORE
	socket.set_anchors_preset(Control.PRESET_FULL_RECT)
	socket.highlighted = is_current and unlocked
	seat.add_child(socket)
	var token := Control.new()
	token.set_script(preload("res://ui/level_token.gd"))
	token.mouse_filter = Control.MOUSE_FILTER_IGNORE
	token.custom_minimum_size = TOKEN_SIZE
	token.size = TOKEN_SIZE
	token.position = (SOCKET_SIZE - TOKEN_SIZE) / 2.0
	if done == ids.size():
		token.state = 2 # LevelToken.State.COMPLETED
	elif unlocked:
		token.state = 1 # AVAILABLE
	else:
		token.state = 0 # LOCKED
	seat.add_child(token)

	var text := VBoxContainer.new()
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 2)
	row.add_child(text)

	var name_label := Label.new()
	name_label.text = "%d  %s" % [chapter, CampaignRegistry200.CHAPTER_NAMES.get(chapter, "")]
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_label.add_theme_font_size_override("font_size", 17)
	name_label.add_theme_constant_override("outline_size", 0)
	name_label.add_theme_color_override("font_color",
		Palette.TEXT_PRIMARY if unlocked else _dim(Palette.TEXT_MUTED))
	text.add_child(name_label)

	var subtitle := Label.new()
	subtitle.text = CampaignRegistry200.subtitle_for_chapter(chapter)
	subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	subtitle.add_theme_font_size_override("font_size", 12)
	subtitle.add_theme_constant_override("outline_size", 0)
	subtitle.add_theme_color_override("font_color", _dim(Palette.TEXT_MUTED))
	text.add_child(subtitle)

	var meter := Control.new()
	meter.set_script(preload("res://ui/chapter_meter.gd"))
	meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meter.custom_minimum_size = Vector2(METER_WIDTH, SOCKET_SIZE.y)
	meter.set("completed", done)
	meter.set("total", ids.size())
	meter.set("available", unlocked)
	row.add_child(meter)

	var rule := ColorRect.new()
	rule.color = Color(Palette.WALL.r, Palette.WALL.g, Palette.WALL.b, 0.10)
	rule.custom_minimum_size = Vector2(0, 1)
	rule.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(rule)

	if unlocked:
		button.pressed.connect(func() -> void:
			GameAudio.play(&"ui_primary")
			_open_chapter = chapter
			_rebuild())
	return button

# --- stage 2: one chapter's levels -------------------------------------------

func _build_chapter_levels(chapter: int) -> void:
	var back := Button.new()
	back.text = "◂  ALL CHAPTERS"
	back.flat = true
	back.custom_minimum_size = Vector2(0, 40)
	back.add_theme_font_size_override("font_size", 13)
	back.add_theme_color_override("font_color", Palette.TEXT_MUTED)
	back.pressed.connect(func() -> void:
		GameAudio.play(&"ui_back")
		_open_chapter = 0
		_rebuild())
	_sections.add_child(back)

	_sections.add_child(_heading("%d  %s" % [chapter, CampaignRegistry200.CHAPTER_NAMES.get(chapter, "")]))

	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 20)
	_sections.add_child(grid)

	for id in CampaignRegistry200.levels_in_chapter(chapter):
		grid.add_child(_make_card(id, CampaignRegistry200.number_of(id)))

func _heading(text: String) -> Label:
	var header := Label.new()
	header.text = text.to_upper()
	header.add_theme_color_override("font_color", Palette.TEXT_MUTED)
	header.add_theme_font_size_override("font_size", 14)
	header.add_theme_constant_override("outline_size", 0)
	return header

func _dim(color: Color) -> Color:
	return Color(color.r, color.g, color.b, 0.5)

## V6 (visual rebuild): the game's own token silhouette (see ui/level_token.gd)
## in a recessed architectural socket, plus a small quiet caption number for
## orientation. State is communicated by SHAPE FILL (hollow/indigo/green),
## matching how Player/Echo/Exit already communicate state elsewhere, not by
## button chrome. The current campaign frontier gets a thin bronze ring — the
## one "you are here" cue, distinct from ordinary AVAILABLE.
func _make_card(id: StringName, number: int) -> Control:
	var unlocked := _progress.is_unlocked(id)
	var completed := _progress.is_completed(id)
	var is_current := id == _progress.current

	var button := Button.new()
	button.custom_minimum_size = CARD_SIZE
	button.flat = true
	button.text = ""
	button.disabled = not unlocked
	button.focus_mode = Control.FOCUS_ALL

	var socket := Control.new()
	socket.set_script(preload("res://ui/level_socket.gd"))
	socket.mouse_filter = Control.MOUSE_FILTER_IGNORE
	socket.custom_minimum_size = SOCKET_SIZE
	socket.size = SOCKET_SIZE
	socket.position = Vector2((CARD_SIZE.x - SOCKET_SIZE.x) / 2.0, 0)
	socket.highlighted = is_current and unlocked and not completed
	button.add_child(socket)

	var token := Control.new()
	token.set_script(preload("res://ui/level_token.gd"))
	token.mouse_filter = Control.MOUSE_FILTER_IGNORE
	token.custom_minimum_size = TOKEN_SIZE
	token.size = TOKEN_SIZE
	token.position = socket.position + (SOCKET_SIZE - TOKEN_SIZE) / 2.0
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
	caption.add_theme_color_override("font_color",
		Palette.TEXT_MUTED if unlocked else _dim(Palette.TEXT_MUTED))
	caption.set_anchors_preset(Control.PRESET_TOP_WIDE)
	caption.position.y = SOCKET_SIZE.y + 6.0
	button.add_child(caption)

	if unlocked:
		button.pressed.connect(level_selected.emit.bind(id))
	return button
