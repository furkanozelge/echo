extends RefCounted

## L2's whole teaching point is that a loop-end reset is safe. The Exit is
## wired to stay inert until loop_index >= 1, guaranteeing every player
## witnesses one normal reset before the level can finish — regardless of
## how fast they move. Proves that guarantee against the real level, not a
## simplified one: reaching Exit during Loop 1 must do nothing, and reaching
## it after a loop has committed must complete the level.

const L2_SCENE: PackedScene = preload("res://levels/scenes/l2_loop.tscn")
const EXIT_POSITION := Vector2(540, 1600) # must match l2_loop.gd's EXIT_POSITION

func _instantiate(tree: SceneTree) -> Node:
	var level := L2_SCENE.instantiate()
	tree.root.add_child(level)
	await tree.physics_frame
	await tree.physics_frame
	return level

func test_reaching_exit_during_loop_one_does_not_complete() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level := await _instantiate(tree)

	var session: GameSession = level.get("_session")
	var player: CharacterBody2D = level.get("_player")
	var exit_pos: Vector2 = EXIT_POSITION

	player.global_position = exit_pos # teleport straight onto Exit, still loop 0.
	await tree.physics_frame
	await tree.physics_frame

	var ok: bool = session.loop_index == 0 and session.state == GameSession.State.LOOP_ACTIVE

	level.queue_free()
	await tree.physics_frame
	return ok

func test_reaching_exit_after_first_commit_completes() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level := await _instantiate(tree)

	var session: GameSession = level.get("_session")
	var player: CharacterBody2D = level.get("_player")
	var exit_pos: Vector2 = EXIT_POSITION

	# Let the short (5s / 300-tick) loop commit naturally instead of
	# reaching in and calling commit_loop() directly — this exercises the
	# real per-physics-tick path (advance_tick) the level actually runs on.
	for i in range(320):
		await tree.physics_frame
	var committed_at_least_once: bool = session.loop_index >= 1

	player.global_position = exit_pos
	await tree.physics_frame
	await tree.physics_frame

	var completed: bool = session.state == GameSession.State.LEVEL_COMPLETE

	level.queue_free()
	await tree.physics_frame
	return committed_at_least_once and completed
