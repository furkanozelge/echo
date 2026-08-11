extends CanvasLayer

## Minimal player-facing level select: one button per campaign-order slot,
## generated from CampaignRegistryFinal.ORDER + CampaignProgress — no hand-authored
## per-level nodes, no world map, no decorative art. Locked levels are
## disabled buttons; completed ones get a small text marker; everything else
## is a plain numbered button.
##
## Root MUST be a CanvasLayer, not a bare Control: a Control parented
## directly under a Node2D (the campaign controller) never resolves a size
## against the viewport and silently renders at (0,0) with zero size — this
## was a real bug (see git history), not a style choice. CanvasLayer is the
## same pattern ui_root.tscn already uses for the gameplay HUD.

signal level_selected(id: StringName)

const PRIMARY_COLOR := Color(0.169, 0.149, 0.133) # DESIGN.md Player/primary text.
const MUTED_COLOR := Color(0.541, 0.506, 0.443) # DESIGN.md muted text.
const COMPLETE_COLOR := Color(0.247, 0.478, 0.361) # DESIGN.md success.

@onready var _grid: GridContainer = $SafeAreaRoot/Scroll/VBox/Grid

var _progress: CampaignProgress

func show_progress(progress: CampaignProgress) -> void:
	_progress = progress
	_rebuild()

func _rebuild() -> void:
	for child in _grid.get_children():
		child.queue_free()
	for i in CampaignRegistryFinal.ORDER.size():
		var id: StringName = CampaignRegistryFinal.ORDER[i]
		var button := Button.new()
		button.custom_minimum_size = Vector2(110, 64)
		button.flat = true
		var unlocked := _progress.is_unlocked(id)
		var completed := _progress.is_completed(id)
		button.text = ("%d ✓" % (i + 1)) if completed else str(i + 1)
		button.disabled = not unlocked
		button.add_theme_color_override("font_color", COMPLETE_COLOR if completed else PRIMARY_COLOR)
		button.add_theme_color_override("font_disabled_color", MUTED_COLOR)
		if unlocked:
			button.pressed.connect(level_selected.emit.bind(id))
		_grid.add_child(button)
