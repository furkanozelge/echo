extends SceneTree

## DEV-ONLY solvability probe for the redesigned onboarding levels
## (batch A). Same direct-velocity-drive pattern as verify_solvability.gd.

func _seek(p: CharacterBody2D, target: Vector2, speed: float = 420.0) -> void:
	var to_target: Vector2 = target - p.global_position
	var dir: Vector2 = to_target.normalized() if to_target.length() > 4.0 else Vector2.ZERO
	p.velocity = dir * speed
	p.move_and_slide()

func _run_route(scene_path: String, waypoints: Array, max_ticks: int, loops_needed: int = 0) -> bool:
	var scene: PackedScene = load(scene_path)
	var level: Node2D = scene.instantiate()
	root.add_child(level)
	for i in 8:
		await process_frame
	var player: CharacterBody2D = level.get("_player")
	player.set("_input_enabled", false)
	var session: GameSession = level.get("_session")

	var loops_done := 0
	var completed := false
	for loop_i in (loops_needed + 1):
		for wp in waypoints:
			var t := 0
			while t < max_ticks:
				_seek(player, wp)
				await physics_frame
				t += 1
				if player.global_position.distance_to(wp) < 12.0:
					break
				if session.state == GameSession.State.LEVEL_COMPLETE:
					completed = true
					break
			if completed:
				break
		if completed:
			break
		if loop_i < loops_needed:
			# Let the loop timer run out to commit/reset naturally.
			for i in max_ticks:
				await physics_frame
				if session.state == GameSession.State.LEVEL_COMPLETE:
					completed = true
					break
			if completed:
				break

	completed = completed or session.state == GameSession.State.LEVEL_COMPLETE
	level.queue_free()
	await physics_frame
	return completed

func _initialize() -> void:
	var ok1: bool = await _run_route(
		"res://levels/scenes_v2/v2_l1_move.tscn",
		[Vector2(300, 420), Vector2(300, 810), Vector2(310, 850), Vector2(780, 850), Vector2(780, 1450)],
		400)
	print("ASSERT v2_l1_solvable=%s" % ok1)

	var ok2: bool = await _run_route(
		"res://levels/scenes_v2/v2_l2_loop.tscn",
		[Vector2(300, 420), Vector2(300, 690), Vector2(780, 690), Vector2(780, 1040), Vector2(300, 1040), Vector2(300, 1080), Vector2(780, 1500)],
		600, 1)
	print("ASSERT v2_l2_solvable=%s" % ok2)

	var ok3: bool = await _run_route(
		"res://levels/scenes_v2/v2_l3_echo.tscn",
		[Vector2(260, 420), Vector2(260, 900), Vector2(260, 1140), Vector2(820, 1140), Vector2(820, 1400)],
		600, 1)
	print("ASSERT v2_l3_solvable=%s" % ok3)

	quit(0 if (ok1 and ok2 and ok3) else 1)
