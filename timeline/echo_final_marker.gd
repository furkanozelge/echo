extends Node2D

## TIMELINE READABILITY — smallest useful aid evaluated in breadth-pass-2
## (see BACKLOG.md Phase 3 for the other four candidates and why they were
## rejected): a tiny, permanently-faint ring at each committed Echo's
## FINAL recorded position. Answers "where does this past self end up,"
## the one planning question that isn't already visible just by watching
## the Echo move — no route spaghetti, no live-updating overlay, just one
## quiet static mark per Echo. EchoPlayback repositions this child every
## tick so its LOCAL offset cancels the parent's movement, keeping this
## marker's GLOBAL position fixed at the recording's last frame.

const MARK_COLOR := Color(Palette.PLAYER.r, Palette.PLAYER.g, Palette.PLAYER.b, 0.22) # very faint — secondary to everything.
const RADIUS := 10.0

func _ready() -> void:
	queue_redraw()

## V4.2 Phase 13: a full closed ring read too much like a debug gizmo/
## waypoint marker. Two short opposing arcs (a "footprint bracket," not a
## circle) keep the same faint weight/color but a silhouette that reads as
## an imprint rather than an editor tool.
func _draw() -> void:
	draw_arc(Vector2.ZERO, RADIUS, -0.35, 0.35, 8, MARK_COLOR, 2.0)
	draw_arc(Vector2.ZERO, RADIUS, PI - 0.35, PI + 0.35, 8, MARK_COLOR, 2.0)
