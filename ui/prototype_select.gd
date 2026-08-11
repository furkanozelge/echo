extends CanvasLayer

## Dev-only jump list for Campaign v3's breadth-first prototype pool —
## no lock/unlock, no save/progress, no completion marker: every level is
## always reachable, because these are candidates for a future curation
## pass, not shipped content. Same CanvasLayer-root fix as level_select.gd
## (a Control parented directly under a Node2D never resolves a size).

signal level_selected(id: StringName)
signal closed

const PRIMARY_COLOR := Color(0.169, 0.149, 0.133)

@onready var _grid: GridContainer = $SafeAreaRoot/Scroll/VBox/Grid
@onready var _close_button: Button = $SafeAreaRoot/Scroll/VBox/CloseButton

func _ready() -> void:
	_close_button.pressed.connect(func() -> void: closed.emit())
	for i in CampaignRegistryV3.ORDER.size():
		var id: StringName = CampaignRegistryV3.ORDER[i]
		var button := Button.new()
		button.custom_minimum_size = Vector2(140, 56)
		button.flat = true
		button.text = String(id)
		button.add_theme_color_override("font_color", PRIMARY_COLOR)
		button.pressed.connect(level_selected.emit.bind(id))
		_grid.add_child(button)
