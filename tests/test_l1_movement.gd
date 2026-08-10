extends RefCounted

## L1 has no gate: reaching Exit completes the level immediately, even
## within Loop 1 — it's pure movement, no Echo dependency.

const L1_SCENE: PackedScene = preload("res://levels/scenes/l1_movement.tscn")
const EXIT_POSITION := Vector2(540, 1080) # must match l1_movement.gd's EXIT_POSITION

func test_reaching_exit_in_loop_one_completes_immediately() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level := L1_SCENE.instantiate()
	tree.root.add_child(level)
	await tree.physics_frame
	await tree.physics_frame

	var session: GameSession = level.get("_session")
	var player: CharacterBody2D = level.get("_player")
	var starts_in_loop_zero: bool = session.loop_index == 0

	player.global_position = EXIT_POSITION
	await tree.physics_frame
	await tree.physics_frame

	var completed: bool = session.state == GameSession.State.LEVEL_COMPLETE

	level.queue_free()
	await tree.physics_frame
	return starts_in_loop_zero and completed
