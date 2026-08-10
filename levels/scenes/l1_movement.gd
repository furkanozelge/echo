extends LevelRunner

## L1 — Movement. The only new idea: "I can move, and I can reach Exit."
## No Echo dependency, no interactables. Exit is unconditionally active —
## completable the moment the Player reaches it, even within Loop 1.

const EXIT_SCENE: PackedScene = preload("res://interactions/exit.tscn")

const ROOM_RECT := Rect2(240, 300, 600, 900)
const EXIT_POSITION := Vector2(540, 1080)

func _build_level() -> void:
	spawn_position = Vector2(540, 420)
	_add_room_walls(ROOM_RECT)

	var exit_node: Exit = EXIT_SCENE.instantiate()
	exit_node.position = EXIT_POSITION
	exit_node.player_reached.connect(_session.complete_level)
	add_child(exit_node)
