extends RefCounted

## V4.2: audio playback moved from a per-level AudioStreamPlayer to the
## global GameAudio autoload (core/game_audio.gd) — confirms the real
## wiring in a real level still actually triggers GameAudio for each of
## the three original cued events, not just that GameAudio works standalone
## (see tests/test_game_audio.gd for that).

func _any_pool_player_streaming(before_streams: Array) -> bool:
	for i in GameAudio._pool.size():
		if GameAudio._pool[i].stream != before_streams[i]:
			return true
	return false

func _snapshot_streams() -> Array:
	var streams := []
	for p in GameAudio._pool:
		streams.append(p.stream)
	return streams

func test_loop_committed_plays_a_tone() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level: Node = load("res://levels/scenes/l1_movement.tscn").instantiate()
	tree.root.add_child(level)
	await tree.physics_frame
	await tree.physics_frame

	var before := _snapshot_streams()
	for i in range(500): # past L1's 480-tick default loop -> commits.
		await tree.physics_frame

	var ok: bool = _any_pool_player_streaming(before)

	level.queue_free()
	await tree.physics_frame
	return ok

func test_player_died_plays_a_tone() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level: Node = load("res://levels/scenes/l9_timed_laser.tscn").instantiate()
	tree.root.add_child(level)
	await tree.physics_frame
	await tree.physics_frame

	var laser: TimedLaser = null
	for child in level.get_children():
		if child is TimedLaser:
			laser = child
	var char_player: CharacterBody2D = level.get("_player")
	char_player.global_position = laser.global_position

	var before := _snapshot_streams()
	var ok := false
	for i in range(230): # into ACTIVE; dies in place.
		await tree.physics_frame
		if _any_pool_player_streaming(before):
			ok = true
			break

	level.queue_free()
	await tree.physics_frame
	return ok

func test_level_completed_plays_a_tone() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level: Node = load("res://levels/scenes/l1_movement.tscn").instantiate()
	tree.root.add_child(level)
	await tree.physics_frame
	await tree.physics_frame

	var before := _snapshot_streams()
	var char_player: CharacterBody2D = level.get("_player")
	char_player.global_position = Vector2(540, 1080) # L1's EXIT_POSITION.
	await tree.physics_frame
	await tree.physics_frame

	var ok: bool = _any_pool_player_streaming(before)

	level.queue_free()
	await tree.physics_frame
	return ok
