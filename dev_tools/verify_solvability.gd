extends SceneTree

## DEV-ONLY solvability verification: drives the real Player through a
## redesigned level via direct velocity control (bypassing touch input,
## same pattern the passing one-way/sensor regression probes use),
## waiting for a genuinely SAFE window at the new choke point before
## crossing, then continuing to the Exit. Asserts real completion via
## GameSession.state, never inferred from position alone.

func _seek(tree_player: CharacterBody2D, target: Vector2, speed: float = 420.0) -> void:
	var to_target: Vector2 = target - tree_player.global_position
	var dir: Vector2 = to_target.normalized() if to_target.length() > 4.0 else Vector2.ZERO
	tree_player.velocity = dir * speed
	tree_player.move_and_slide()

func _initialize() -> void:
	var ok1: bool = await _verify_moving_laser()
	var ok2: bool = await _verify_cycling_wall()
	print("ASSERT v3_l5_moving_laser_solvable=%s" % ok1)
	print("ASSERT v3_l15_cycling_wall_solvable=%s" % ok2)
	quit(0 if (ok1 and ok2) else 1)

func _verify_moving_laser() -> bool:
	var scene: PackedScene = load("res://levels/scenes_v3/v3_l5_movinglaser_intro.tscn")
	var level: Node2D = scene.instantiate()
	root.add_child(level)
	for i in 8:
		await process_frame

	var player: CharacterBody2D = level.get("_player")
	player.set("_input_enabled", false)
	var session: GameSession = level.get("_session")
	var laser: Node = level.get_hazards()[0] if level.get_hazard_count() > 0 else null

	# Move to just above the choke point (gap x:465-615, wall band y:770-798).
	for i in 60:
		_seek(player, Vector2(540, 700))
		await physics_frame

	# Wait for the laser to be safely clear of the gap band (x roughly
	# outside 440-640, a margin around the 150px gap) before crossing.
	var waited := 0
	while waited < 600:
		var laser_x: float = laser.position.x if laser != null else 999.0
		if laser_x < 420.0 or laser_x > 660.0:
			break
		player.velocity = Vector2.ZERO
		player.move_and_slide()
		await physics_frame
		waited += 1

	# Cross while clear, then continue to the Exit.
	for i in 260:
		_seek(player, Vector2(540, 1200))
		await physics_frame
		if session.state == GameSession.State.LEVEL_COMPLETE:
			break

	var completed: bool = session.state == GameSession.State.LEVEL_COMPLETE
	level.queue_free()
	await physics_frame
	return completed

func _verify_cycling_wall() -> bool:
	var scene: PackedScene = load("res://levels/scenes_v3/v3_l15_closingwall_intro.tscn")
	var level: Node2D = scene.instantiate()
	root.add_child(level)
	for i in 8:
		await process_frame

	var player: CharacterBody2D = level.get("_player")
	player.set("_input_enabled", false)
	var session: GameSession = level.get("_session")
	var wall: Node = level.get_hazards()[0] if level.get_hazard_count() > 0 else null

	for i in 60:
		_seek(player, Vector2(540, 700))
		await physics_frame

	# Wait for the cycling wall to actually be open before pressing through.
	var waited := 0
	while waited < 400:
		var is_open: bool = bool(wall.is_open) if (wall != null and "is_open" in wall) else true
		if is_open:
			break
		player.velocity = Vector2.ZERO
		player.move_and_slide()
		await physics_frame
		waited += 1

	for i in 260:
		_seek(player, Vector2(540, 1200))
		await physics_frame
		if session.state == GameSession.State.LEVEL_COMPLETE:
			break

	var completed: bool = session.state == GameSession.State.LEVEL_COMPLETE
	level.queue_free()
	await physics_frame
	return completed
