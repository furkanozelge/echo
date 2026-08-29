extends CanvasLayer

## Player Customization Market screen -- V2 redesign (premium collectible
## gallery, not a developer cosmetic browser). Real pre-rendered 3D
## thumbnails (cached, one-time generation), a wide 2-column grid using
## the full content width, a sticky bottom action area tied to whatever is
## currently selected, and an ECHO LOOP-styled purchase confirmation card
## with the actual cosmetic thumbnail on it.

signal closed

@onready var _back_button: Button = $SafeAreaRoot/VBox/Header/BackButton
@onready var _gold_label: Label = $SafeAreaRoot/VBox/Header/GoldRow/GoldLabel
@onready var _hero_stage: PanelContainer = $SafeAreaRoot/VBox/HeroStage
@onready var _preview_container: SubViewportContainer = $SafeAreaRoot/VBox/HeroStage/PreviewContainer
@onready var _preview_viewport: SubViewport = $SafeAreaRoot/VBox/HeroStage/PreviewContainer/PreviewViewport
@onready var _preview_root: Node3D = $SafeAreaRoot/VBox/HeroStage/PreviewContainer/PreviewViewport/Root
@onready var _preview_summary: Label = $SafeAreaRoot/VBox/PreviewSummary
@onready var _shapes_tab: Button = $SafeAreaRoot/VBox/Tabs/ShapesTab
@onready var _colors_tab: Button = $SafeAreaRoot/VBox/Tabs/ColorsTab
@onready var _grid: GridContainer = $SafeAreaRoot/VBox/Scroll/Grid
@onready var _sticky: PanelContainer = $SafeAreaRoot/StickyAction
@onready var _sticky_name: Label = $SafeAreaRoot/StickyAction/HBox/Info/NameLabel
@onready var _sticky_state: Label = $SafeAreaRoot/StickyAction/HBox/Info/StateLabel
@onready var _action_button: Button = $SafeAreaRoot/StickyAction/HBox/ActionButton
@onready var _confirm_sheet: Panel = $SafeAreaRoot/ConfirmSheet
@onready var _confirm_thumb: TextureRect = $SafeAreaRoot/ConfirmSheet/VBox/Thumb
@onready var _confirm_name: Label = $SafeAreaRoot/ConfirmSheet/VBox/NameLabel
@onready var _confirm_price: Label = $SafeAreaRoot/ConfirmSheet/VBox/PriceLabel
@onready var _confirm_balance: Label = $SafeAreaRoot/ConfirmSheet/VBox/BalanceLabel
@onready var _confirm_cancel: Button = $SafeAreaRoot/ConfirmSheet/VBox/Buttons/CancelButton
@onready var _confirm_unlock: Button = $SafeAreaRoot/ConfirmSheet/VBox/Buttons/UnlockButton
@onready var _loading_label: Label = $SafeAreaRoot/LoadingLabel

var _mode: StringName = &"shapes" # &"shapes" or &"colors".
var _preview_shape_id: StringName
var _preview_color_id: StringName
var _selected_id: StringName = &""
var _pending_purchase_id: StringName = &""
var _preview_model: Node3D = null

func _ready() -> void:
	_style_back_button()
	_style_tabs()
	_style_action_button()
	_style_confirm_sheet()
	_style_sticky_panel()
	_style_hero_stage()
	_style_scrollbar()
	_confirm_sheet.visible = false

	_preview_shape_id = AppEconomy.economy.equipped_shape_id
	_preview_color_id = AppEconomy.economy.equipped_color_id
	_selected_id = _preview_shape_id

	_back_button.pressed.connect(func() -> void:
		GameAudio.play(&"ui_back")
		closed.emit())
	_shapes_tab.pressed.connect(func() -> void: _set_mode(&"shapes"))
	_colors_tab.pressed.connect(func() -> void: _set_mode(&"colors"))
	_action_button.pressed.connect(_on_action_button_pressed)
	_confirm_cancel.pressed.connect(func() -> void:
		GameAudio.play(&"ui_back")
		_confirm_sheet.visible = false)
	_confirm_unlock.pressed.connect(_on_confirm_unlock_pressed)
	AppEconomy.changed.connect(_refresh_all)

	_build_studio_lighting()
	_rebuild_preview()
	_update_gold_label()

	_grid.visible = false
	_loading_label.visible = true
	await CosmeticThumbnailCache.generate_all(self)
	_loading_label.visible = false
	_grid.visible = true
	_set_mode(&"shapes")

func _process(delta: float) -> void:
	if _preview_model != null:
		_preview_model.rotate_y(delta * 0.5)

func _build_studio_lighting() -> void:
	StudioLighting3D.build(_preview_root)
	# Matches CosmeticThumbnailCache's card camera exactly (same fixed
	# framing + camera-aligned fill light) so the big hero preview and the
	# grid cards read consistently -- see that file for why the extra fill
	# exists and why the size/position are no longer the old cropped
	# values.
	var cam_dir := CosmeticThumbnailCache.PREVIEW_CAMERA_DIR.normalized()
	var cam_fill := DirectionalLight3D.new()
	cam_fill.name = "CameraFill"
	cam_fill.light_energy = 0.22 # see CosmeticThumbnailCache's own copy of this light for why.
	cam_fill.shadow_enabled = false
	cam_fill.look_at_from_position(Vector3.ZERO, -cam_dir, Vector3.UP)
	_preview_root.add_child(cam_fill)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = CosmeticThumbnailCache.PREVIEW_CAMERA_SIZE
	_preview_root.add_child(cam)
	CosmeticThumbnailCache.place_preview_camera(cam)
	cam.current = true
	var floor_plane := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(6.0, 6.0)
	floor_plane.mesh = pm
	floor_plane.material_override = Materials3D.floor_ivory()
	_preview_root.add_child(floor_plane)

func _rebuild_preview() -> void:
	if _preview_model != null:
		_preview_model.queue_free()
	var color := PlayerColorCatalog.get_color(_preview_color_id)
	_preview_model = Player3D.build(
		Materials3D.player_material_for(color), false,
		_preview_shape_id, Materials3D.player_accent_for(color))
	_preview_root.add_child(_preview_model)
	_preview_summary.text = "%s  ·  %s" % [
		PlayerShapeCatalog.get_shape(_preview_shape_id).display_name,
		color.display_name,
	]

func _update_gold_label() -> void:
	_gold_label.text = str(AppEconomy.economy.gold)

func _refresh_all() -> void:
	_update_gold_label()
	_rebuild_grid()
	_update_sticky_action()

func _style_back_button() -> void:
	_back_button.flat = true
	_back_button.add_theme_color_override("font_color", Color(0.541, 0.506, 0.443, 1.0))
	_back_button.add_theme_color_override("font_hover_color", Palette.TEXT_PRIMARY)
	_back_button.add_theme_font_size_override("font_size", 16)

func _tab_style(active: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	if active:
		style.bg_color = Color(Palette.PLAYER.r, Palette.PLAYER.g, Palette.PLAYER.b, 0.10)
		style.border_color = Palette.PLAYER
		style.set_border_width_all(1.5)
	else:
		style.bg_color = Color(0, 0, 0, 0)
		style.border_color = Color(Palette.INTERACTIVE.r, Palette.INTERACTIVE.g, Palette.INTERACTIVE.b, 0.25)
		style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	style.content_margin_left = 22
	style.content_margin_right = 22
	return style

func _style_tabs() -> void:
	for btn in [_shapes_tab, _colors_tab]:
		btn.flat = false
		btn.add_theme_color_override("font_color", Palette.TEXT_PRIMARY)
		btn.add_theme_color_override("font_hover_color", Palette.TEXT_PRIMARY)

func _style_action_button() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Palette.PLAYER
	style.set_corner_radius_all(14)
	_action_button.add_theme_stylebox_override("normal", style)
	_action_button.add_theme_stylebox_override("hover", style)
	_action_button.add_theme_stylebox_override("pressed", style)
	_action_button.add_theme_color_override("font_color", Color(0.988, 0.980, 0.965, 1.0))

## Sticky action area background (brief section 66): a real card, not a
## bare transparent container -- must stay visible while scrolling and
## read as one physical control bar.
func _style_sticky_panel() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Palette.BACKGROUND
	style.set_corner_radius_all(18)
	style.set_border_width_all(1)
	style.border_color = Color(Palette.INTERACTIVE.r, Palette.INTERACTIVE.g, Palette.INTERACTIVE.b, 0.3)
	style.shadow_color = Color(0.11, 0.09, 0.07, 0.12)
	style.shadow_size = 12
	style.shadow_offset = Vector2(0, 4)
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	_sticky.add_theme_stylebox_override("panel", style)

## Purchase confirmation redesign (brief section 67): warm ivory card,
## hairline border, soft shadow -- the game's own material language,
## replacing the previous generic grey system-dialog look.
func _style_confirm_sheet() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Palette.BACKGROUND
	style.set_corner_radius_all(20)
	style.set_border_width_all(1)
	style.border_color = Color(Palette.INTERACTIVE.r, Palette.INTERACTIVE.g, Palette.INTERACTIVE.b, 0.35)
	style.shadow_color = Color(0.11, 0.09, 0.07, 0.16)
	style.shadow_size = 20
	style.shadow_offset = Vector2(0, 8)
	_confirm_sheet.add_theme_stylebox_override("panel", style)

## Market rebuild (full product convergence pass): the hero preview
## previously sat directly on the same bare page background as everything
## else -- no framing at all -- so a real capture showed a big empty pale
## strip with a small dark object floating in it (a named brief failure).
## A distinct, slightly deeper "studio stage" surface gives the object
## somewhere to actually stand, the same way a Plate/Door reads as an
## object seated in a socket rather than drawn on bare floor elsewhere in
## this game.
func _style_hero_stage() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(Palette.TEXT_PRIMARY.r, Palette.TEXT_PRIMARY.g, Palette.TEXT_PRIMARY.b, 0.035)
	style.set_corner_radius_all(20)
	style.set_border_width_all(1)
	style.border_color = Color(Palette.INTERACTIVE.r, Palette.INTERACTIVE.g, Palette.INTERACTIVE.b, 0.25)
	_hero_stage.add_theme_stylebox_override("panel", style)

## Market rebuild: the default ScrollContainer vertical scrollbar is a
## raw system-grey control that reads as a desktop app, not part of this
## game's own material language (brief section 61). Thinned to a minimal
## bronze-tinted indicator with no buttons/track, matching how restrained
## the rest of the UI's chrome already is.
func _style_scrollbar() -> void:
	var v := _grid.get_parent() as ScrollContainer
	if v == null:
		return
	var bar := v.get_v_scroll_bar()
	var empty := StyleBoxEmpty.new()
	bar.add_theme_stylebox_override("scroll", empty)
	var grabber := StyleBoxFlat.new()
	grabber.bg_color = Color(Palette.INTERACTIVE.r, Palette.INTERACTIVE.g, Palette.INTERACTIVE.b, 0.35)
	grabber.set_corner_radius_all(4)
	grabber.content_margin_left = 3
	grabber.content_margin_right = 3
	bar.add_theme_stylebox_override("grabber", grabber)
	bar.add_theme_stylebox_override("grabber_highlight", grabber)
	bar.add_theme_stylebox_override("grabber_pressed", grabber)

func _set_mode(mode: StringName) -> void:
	_mode = mode
	# Bug fix: _selected_id previously kept whatever was selected in the
	# OTHER tab (e.g. a shape id like "rounded_shield") when switching to
	# Colors, so _selected_owned()/_selected_price() looked up a color that
	# doesn't exist and silently fell back to the default color's state --
	# the sticky action showed the wrong name/price for whatever card was
	# actually equipped. Reset to that tab's currently equipped item.
	_selected_id = AppEconomy.economy.equipped_shape_id if mode == &"shapes" else AppEconomy.economy.equipped_color_id
	_shapes_tab.add_theme_stylebox_override("normal", _tab_style(mode == &"shapes"))
	_shapes_tab.add_theme_stylebox_override("hover", _tab_style(mode == &"shapes"))
	_shapes_tab.add_theme_stylebox_override("pressed", _tab_style(mode == &"shapes"))
	_colors_tab.add_theme_stylebox_override("normal", _tab_style(mode == &"colors"))
	_colors_tab.add_theme_stylebox_override("hover", _tab_style(mode == &"colors"))
	_colors_tab.add_theme_stylebox_override("pressed", _tab_style(mode == &"colors"))
	GameAudio.play(&"ui_back")
	_rebuild_grid()
	_update_sticky_action()

## Market rebuild: at 0.05 alpha the unequipped card fill was visually
## indistinguishable from the bare page background in a real capture --
## thumbnails read as "floating images in empty space," not collectible
## cards with a real surface (a named brief failure). Raised to an
## opaque-reading warm ivory tile (matching Level Select's socket
## material) so every card has a real physical surface at rest; equipped
## still steps up in both fill and border to stay the strongest state.
func _card_style(equipped: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1.0, 0.988, 0.965, 1.0) if not equipped \
		else Color(Palette.PLAYER.r, Palette.PLAYER.g, Palette.PLAYER.b, 0.08)
	style.set_corner_radius_all(14)
	style.set_border_width_all(2.0 if equipped else 1.0)
	style.border_color = Palette.PLAYER if equipped else Color(Palette.INTERACTIVE.r, Palette.INTERACTIVE.g, Palette.INTERACTIVE.b, 0.22)
	style.shadow_color = Color(0.11, 0.09, 0.07, 0.05)
	style.shadow_size = 4
	return style

## Market rebuild: shrunk alongside the 2->3 column grid (brief section
## 55 — "test 3 columns first") so cards stay dense rather than each
## column just getting narrower around the same oversized thumbnail.
const THUMB_DISPLAY_SIZE := Vector2(80, 80)

func _rebuild_grid() -> void:
	for child in _grid.get_children():
		child.queue_free()
	if _mode == &"shapes":
		for shape in PlayerShapeCatalog.all():
			_grid.add_child(_make_shape_card(shape))
	else:
		for color in PlayerColorCatalog.all():
			_grid.add_child(_make_color_card(color))

func _card_state_text(owned: bool, equipped: bool, price: int) -> String:
	if equipped:
		return "Equipped"
	if owned:
		return "Owned"
	if price == 0:
		return "Free"
	return "◉ %d" % price

func _build_card(thumb_tex: Texture2D, name_text: String, state_text: String, equipped: bool, on_pressed: Callable, swatch_color: Color = Color(0, 0, 0, 0)) -> Control:
	var button := Button.new()
	button.flat = true
	button.text = ""
	button.custom_minimum_size = Vector2(0, 148)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := _card_style(equipped)
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("hover", style)
	button.add_theme_stylebox_override("pressed", style)
	button.add_theme_stylebox_override("focus", style)

	var vbox := VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 4)
	button.add_child(vbox)

	var thumb := TextureRect.new()
	thumb.texture = thumb_tex
	thumb.custom_minimum_size = THUMB_DISPLAY_SIZE
	thumb.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	thumb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(thumb)

	var name_label := Label.new()
	name_label.text = name_text
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	name_label.custom_minimum_size = Vector2(120, 0)
	name_label.add_theme_color_override("font_color", Palette.TEXT_PRIMARY)
	name_label.add_theme_font_size_override("font_size", 13)
	vbox.add_child(name_label)

	# Market rebuild (brief section 57/64): the 3D-rendered thumbnail alone
	# made adjacent dark colors (Aubergine/Burgundy/Deep Plum, etc.) hard to
	# tell apart at card scale -- shading swamps the actual hue difference.
	# A small flat swatch chip shows the raw color directly, the same way a
	# paint-chip card would, without replacing the rendered thumbnail above.
	if swatch_color.a > 0.0:
		var swatch := Panel.new()
		swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		swatch.custom_minimum_size = Vector2(16, 16)
		swatch.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var swatch_style := StyleBoxFlat.new()
		swatch_style.bg_color = swatch_color
		swatch_style.set_corner_radius_all(8)
		swatch_style.set_border_width_all(1.5)
		swatch_style.border_color = Color(1, 1, 1, 0.9)
		swatch.add_theme_stylebox_override("panel", swatch_style)
		vbox.add_child(swatch)

	var state_label := Label.new()
	state_label.text = state_text
	state_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	state_label.add_theme_color_override("font_color",
		Palette.PLAYER if equipped else Color(Palette.INTERACTIVE.r, Palette.INTERACTIVE.g, Palette.INTERACTIVE.b, 0.95))
	state_label.add_theme_font_size_override("font_size", 13)
	vbox.add_child(state_label)

	button.pressed.connect(on_pressed)
	return button

func _make_shape_card(shape: PlayerShapeDef) -> Control:
	var owned := AppEconomy.economy.owns_shape(shape.id)
	var equipped := AppEconomy.economy.equipped_shape_id == shape.id
	var thumb := CosmeticThumbnailCache.shape_thumbnail(shape.id)
	return _build_card(thumb, shape.display_name, _card_state_text(owned, equipped, shape.price_gold), equipped,
		func() -> void:
			GameAudio.play(&"cosmetic_preview")
			_selected_id = shape.id
			_preview_shape_id = shape.id
			_rebuild_preview()
			_update_sticky_action())

func _make_color_card(color: PlayerColorDef) -> Control:
	var owned := AppEconomy.economy.owns_color(color.id)
	var equipped := AppEconomy.economy.equipped_color_id == color.id
	var thumb := CosmeticThumbnailCache.color_thumbnail(color.id)
	return _build_card(thumb, color.display_name, _card_state_text(owned, equipped, color.price_gold), equipped,
		func() -> void:
			GameAudio.play(&"cosmetic_preview")
			_selected_id = color.id
			_preview_color_id = color.id
			_rebuild_preview()
			_update_sticky_action(),
		color.base_color)

func _selected_price() -> int:
	if _mode == &"shapes":
		return PlayerShapeCatalog.get_shape(_selected_id).price_gold
	return PlayerColorCatalog.get_color(_selected_id).price_gold

func _selected_owned() -> bool:
	if _mode == &"shapes":
		return AppEconomy.economy.owns_shape(_selected_id)
	return AppEconomy.economy.owns_color(_selected_id)

func _selected_equipped() -> bool:
	if _mode == &"shapes":
		return AppEconomy.economy.equipped_shape_id == _selected_id
	return AppEconomy.economy.equipped_color_id == _selected_id

func _selected_display_name() -> String:
	if _mode == &"shapes":
		return PlayerShapeCatalog.get_shape(_selected_id).display_name
	return PlayerColorCatalog.get_color(_selected_id).display_name

func _selected_thumbnail() -> Texture2D:
	if _mode == &"shapes":
		return CosmeticThumbnailCache.shape_thumbnail(_selected_id)
	return CosmeticThumbnailCache.color_thumbnail(_selected_id)

## Sticky action area (brief section 65/66): always tied to whatever is
## currently selected, visible while scrolling, replacing the old
## bottom-right-corner button that felt detached from the catalog.
func _update_sticky_action() -> void:
	_sticky_name.text = _selected_display_name()
	if _selected_equipped():
		_sticky_state.text = "Equipped"
		_action_button.visible = false
	elif _selected_owned():
		_sticky_state.text = "Owned"
		_action_button.visible = true
		_action_button.disabled = false
		_action_button.text = "Equip"
	else:
		var price := _selected_price()
		var gold := AppEconomy.economy.gold
		_action_button.visible = true
		if gold < price:
			_sticky_state.text = "Need ◉ %d more" % (price - gold)
			_action_button.text = "◉ %d" % price
			_action_button.disabled = true
		else:
			_sticky_state.text = "◉ %d" % price
			_action_button.text = "Unlock"
			_action_button.disabled = false

func _on_action_button_pressed() -> void:
	if _selected_owned():
		GameAudio.play(&"equip_cosmetic")
		GameHaptics.pulse(&"equip_cosmetic")
		if _mode == &"shapes":
			AppEconomy.equip_shape(_selected_id)
		else:
			AppEconomy.equip_color(_selected_id)
		_refresh_all()
		return
	_pending_purchase_id = _selected_id
	_confirm_thumb.texture = _selected_thumbnail()
	_confirm_name.text = _selected_display_name()
	_confirm_price.text = "◉ %d" % _selected_price()
	_confirm_balance.text = "Balance: ◉ %d" % AppEconomy.economy.gold
	_confirm_sheet.visible = true

func _on_confirm_unlock_pressed() -> void:
	var ok: bool
	if _mode == &"shapes":
		ok = AppEconomy.purchase_shape(_pending_purchase_id)
	else:
		ok = AppEconomy.purchase_color(_pending_purchase_id)
	_confirm_sheet.visible = false
	if not ok:
		GameAudio.play(&"purchase_denied")
		return
	GameAudio.play(&"purchase_success")
	GameHaptics.pulse(&"purchase_success")
	if _mode == &"shapes":
		AppEconomy.equip_shape(_pending_purchase_id)
	else:
		AppEconomy.equip_color(_pending_purchase_id)
	_refresh_all()
