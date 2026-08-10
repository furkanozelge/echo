extends LevelRunner

## L2 — Loop. The new idea: "time resets, and that's safe/expected."
##
## The Exit is deliberately inert until at least one loop has fully
## committed (loop_index >= 1) — not a distance/timing guess about whether
## a first-time player happens to dawdle. This guarantees every player
## witnesses a normal, non-punishing loop-end reset before the level can
## be finished at all, regardless of how quickly they move. This is
## level-specific wiring (a plain conditional on the existing signal), not
## a change to Exit or a new mechanic.

const EXIT_SCENE: PackedScene = preload("res://interactions/exit.tscn")

const ROOM_RECT := Rect2(140, 300, 800, 1400)
const EXIT_POSITION := Vector2(540, 1600)

func _build_level() -> void:
	loop_duration_ticks = 300 # 5s — short, low end of GAME.md's 5-12s range.
	spawn_position = Vector2(540, 420)
	_add_room_walls(ROOM_RECT)

	var exit_node: Exit = EXIT_SCENE.instantiate()
	exit_node.position = EXIT_POSITION
	exit_node.player_reached.connect(_on_exit_reached)
	add_child(exit_node)

func _on_exit_reached() -> void:
	if _session.loop_index >= 1:
		_session.complete_level()
