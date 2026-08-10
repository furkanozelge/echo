extends RefCounted

## L3's whole teaching point is noticing the Echo. Same loop_index >= 1
## gate as L2, but here it also guarantees an Echo actually exists (a
## committed loop always produces one) before the level can finish.

const L3_SCENE: PackedScene = preload("res://levels/scenes/l3_observe_echo.tscn")
const EXIT_POSITION := Vector2(780, 1600) # must match l3_observe_echo.gd's EXIT_POSITION

func _instantiate(tree: SceneTree) -> Node:
	var level := L3_SCENE.instantiate()
	tree.root.add_child(level)
	await tree.physics_frame
	await tree.physics_frame
	return level

func test_reaching_exit_during_loop_one_does_not_complete() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level := await _instantiate(tree)

	var session: GameSession = level.get("_session")
	var player: CharacterBody2D = level.get("_player")

	player.global_position = EXIT_POSITION
	await tree.physics_frame
	await tree.physics_frame

	var ok: bool = session.loop_index == 0 and session.state == GameSession.State.LOOP_ACTIVE

	level.queue_free()
	await tree.physics_frame
	return ok

## The core guarantee: by the time completion is even possible, an Echo
## must already exist (proving the "observe echo" lesson can't be skipped).
func test_echo_exists_by_the_time_completion_is_possible() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level := await _instantiate(tree)

	var session: GameSession = level.get("_session")
	var player: CharacterBody2D = level.get("_player")

	for i in range(500): # past the 8s/480-tick loop duration
		await tree.physics_frame
	var committed_at_least_once: bool = session.loop_index >= 1
	var echoes: Array = level.get("_echoes")
	var echo_exists: bool = echoes.size() >= 1

	player.global_position = EXIT_POSITION
	await tree.physics_frame
	await tree.physics_frame
	var completed: bool = session.state == GameSession.State.LEVEL_COMPLETE

	level.queue_free()
	await tree.physics_frame
	return committed_at_least_once and echo_exists and completed
