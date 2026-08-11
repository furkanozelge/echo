extends Control

## V4 HUD redesign: replaces the old generic Godot ProgressBar control
## (rounded pill, engine-default look) with a slim full-width line along
## the top edge — DESIGN.md Phase 16: "thin edge progress line... quiet
## but persistent." Fill color reuses Palette.PLAYER, tying loop-progress
## to the Player's own identity rather than a separate arbitrary UI color.

const LINE_HEIGHT := 4.0
const TRACK_ALPHA := 0.14
const FILL_ALPHA := 0.85

var progress: float = 0.0 # 0..1, set by HUD each frame from GameSession.clock.progress().

func _draw() -> void:
	var w := size.x
	draw_rect(Rect2(0, 0, w, LINE_HEIGHT), Color(Palette.WALL.r, Palette.WALL.g, Palette.WALL.b, TRACK_ALPHA))
	if progress > 0.0:
		draw_rect(Rect2(0, 0, w * clampf(progress, 0.0, 1.0), LINE_HEIGHT), Color(Palette.PLAYER.r, Palette.PLAYER.g, Palette.PLAYER.b, FILL_ALPHA))
