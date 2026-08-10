extends LevelRunner

## L3 — Observe Echo. The new idea: "that is my previous movement."
##
## Same loop_index >= 1 gate as L2, for the same reason but a stronger
## requirement here: the whole point of this level is noticing the Echo,
## so one must actually exist (and be visibly replaying) before the level
## can be finished — not left to chance. No cooperation is required; the
## Player can walk straight past the Echo to Exit once it's there.
## Spawn and Exit sit on a diagonal so the Echo's path reads clearly
## against the Player's current one, not overlapping it.

const EXIT_SCENE: PackedScene = preload("res://interactions/exit.tscn")

const ROOM_RECT := Rect2(140, 300, 800, 1400)
const EXIT_POSITION := Vector2(780, 1600)

func _build_level() -> void:
	loop_duration_ticks = 480 # 8s — generous, comfortable time to notice the Echo.
	spawn_position = Vector2(300, 420)
	_add_room_walls(ROOM_RECT)

	var exit_node: Exit = EXIT_SCENE.instantiate()
	exit_node.position = EXIT_POSITION
	exit_node.player_reached.connect(_on_exit_reached)
	add_child(exit_node)

func _on_exit_reached() -> void:
	if _session.loop_index >= 1:
		_session.complete_level()
