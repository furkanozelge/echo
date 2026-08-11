extends CanvasLayer

## Dev-only jump list for Campaign v3's breadth-first prototype pool —
## no lock/unlock, no save/progress, no completion marker: every level is
## always reachable, because these are candidates for a future curation
## pass, not shipped content. Same CanvasLayer-root fix as level_select.gd
## (a Control parented directly under a Node2D never resolves a size).
##
## PHASE 23 — dev chapter grouping: with 26+ prototype levels, a flat grid
## became slow to scan. Groups by CampaignRegistryV3.group_for() (a plain
## family label, e.g. "SENSOR", "ONE-WAY") with a small header per group —
## navigation only, not a final campaign chapter structure.

signal level_selected(id: StringName)
signal closed

const PRIMARY_COLOR := Color(0.169, 0.149, 0.133)
const MUTED_COLOR := Color(0.541, 0.506, 0.443)

@onready var _sections: VBoxContainer = $SafeAreaRoot/Scroll/VBox/Sections
@onready var _close_button: Button = $SafeAreaRoot/Scroll/VBox/CloseButton

func _ready() -> void:
	_close_button.pressed.connect(func() -> void: closed.emit())
	var current_group := ""
	var grid: GridContainer = null
	for id in CampaignRegistryV3.ORDER:
		var group := CampaignRegistryV3.group_for(id)
		if group != current_group:
			current_group = group
			var header := Label.new()
			header.text = group
			header.add_theme_color_override("font_color", MUTED_COLOR)
			header.add_theme_font_size_override("font_size", 15)
			_sections.add_child(header)
			grid = GridContainer.new()
			grid.columns = 3
			grid.add_theme_constant_override("h_separation", 12)
			grid.add_theme_constant_override("v_separation", 12)
			_sections.add_child(grid)
		var button := Button.new()
		button.custom_minimum_size = Vector2(140, 56)
		button.flat = true
		button.text = String(id)
		button.add_theme_color_override("font_color", PRIMARY_COLOR)
		button.pressed.connect(level_selected.emit.bind(id))
		grid.add_child(button)
