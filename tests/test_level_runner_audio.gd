extends RefCounted

## Confirms the real wiring in a real level: each of the three cued
## events actually assigns a freshly-generated tone to the level's
## AudioStreamPlayer, not just that ToneGenerator works in isolation.

func _audio_player(level: Node) -> AudioStreamPlayer:
	for child in level.get_children():
		if child is AudioStreamPlayer:
			return child
	return null

func test_loop_committed_plays_a_tone() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level: Node = load("res://levels/scenes/l1_movement.tscn").instantiate()
	tree.root.add_child(level)
	await tree.physics_frame
	await tree.physics_frame

	var player := _audio_player(level)
	var before: AudioStream = player.stream

	for i in range(500): # past L1's 480-tick default loop -> commits.
		await tree.physics_frame

	var after: AudioStream = player.stream
	var ok: bool = after != null and after != before

	level.queue_free()
	await tree.physics_frame
	return ok

func test_player_died_plays_a_tone() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level: Node = load("res://levels/scenes/l9_timed_laser.tscn").instantiate()
	tree.root.add_child(level)
	await tree.physics_frame
	await tree.physics_frame

	var player := _audio_player(level)
	var laser: TimedLaser = null
	for child in level.get_children():
		if child is TimedLaser:
			laser = child
	var char_player: CharacterBody2D = level.get("_player")
	char_player.global_position = laser.global_position

	for i in range(230): # into ACTIVE; dies in place.
		await tree.physics_frame
		if player.stream != null:
			break

	var ok: bool = player.stream != null

	level.queue_free()
	await tree.physics_frame
	return ok

func test_level_completed_plays_a_tone() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level: Node = load("res://levels/scenes/l1_movement.tscn").instantiate()
	tree.root.add_child(level)
	await tree.physics_frame
	await tree.physics_frame

	var player := _audio_player(level)
	var char_player: CharacterBody2D = level.get("_player")
	char_player.global_position = Vector2(540, 1080) # L1's EXIT_POSITION.
	await tree.physics_frame
	await tree.physics_frame

	var ok: bool = player.stream != null

	level.queue_free()
	await tree.physics_frame
	return ok
