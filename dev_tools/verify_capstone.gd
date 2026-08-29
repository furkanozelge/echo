extends SceneTree

## DEV-ONLY solvability probe for the redesigned final capstone (v3_l24):
## Loop 1 records the Player walking to the Echo-hold Plate and staying
## there; Loop 2 drives the current Player through the toggle chain +
## one-way commitment + timing hazard while the committed Echo holds the
## plate the whole time. Same direct-velocity-drive pattern as the other
## dev_tools verify_*.gd probes.

func _seek(p: CharacterBody2D, target: Vector2, speed: float = 420.0) -> void:
	var to_target: Vector2 = target - p.global_position
	var dir: Vector2 = to_target.normalized() if to_target.length() > 4.0 else Vector2.ZERO
	p.velocity = dir * speed
	p.move_and_slide()

func _hold(p: CharacterBody2D) -> void:
	p.velocity = Vector2.ZERO
	p.move_and_slide()

func _initialize() -> void:
	var scene: PackedScene = load("res://levels/scenes_v3/v3_l24_order_echo_split.tscn")
	var level: Node2D = scene.instantiate()
	root.add_child(level)
	for i in 8:
		await process_frame

	var player: CharacterBody2D = level.get("_player")
	player.set("_input_enabled", false)
	var session: GameSession = level.get("_session")

	# --- Loop 1: walk to the Echo-hold plate and stand there for the rest
	# of the loop, so the committed Echo sits on it the whole of loop 2.
	for i in 90:
		_seek(player, Vector2(300, 650))
		await physics_frame
	print("session.clock.duration_ticks=%s state=%s" % [session.clock.duration_ticks, session.state])
	var remaining: int = 900 - 90
	for i in remaining:
		_hold(player)
		await physics_frame
		if i % 150 == 0:
			print("tick=%s state=%s" % [session.clock.current_tick, session.state])
		if session.state == GameSession.State.LEVEL_COMPLETE or session.state == GameSession.State.LOOP_COMMIT:
			break

	print("after loop1 state=%s loop_index=%s" % [session.state, level.get("_loop_index") if level.get("_loop_index") != null else "?"])

	# --- Loop 2: real solve route.
	var route := [
		Vector2(850, 500),   # Toggle_A
		Vector2(540, 900),   # approach the one-way gap from above
		Vector2(540, 1000),  # cross down through the one-way
		Vector2(230, 1150),  # Toggle_B
		Vector2(850, 1350),  # Toggle_C
	]
	for wp in route:
		var t := 0
		while t < 240:
			_seek(player, wp)
			await physics_frame
			t += 1
			if player.global_position.distance_to(wp) < 14.0:
				break
			if session.state == GameSession.State.LEVEL_COMPLETE:
				break
		print("reached %s in %s ticks, pos=%s state=%s" % [wp, t, player.global_position, session.state])
		if session.state == GameSession.State.LEVEL_COMPLETE:
			break

	# Wait for the rotating hazard to sweep clear of the final approach
	# lane (x near 540) before crossing it.
	var hazard: Node = null
	for h in level.get_hazards():
		if h.get_script() != null and String(h.get_script().resource_path).contains("rotating"):
			hazard = h
			break
	var is_danger := func() -> bool:
		if hazard == null:
			return false
		var arm_len: float = hazard.arm_length
		var arm_tip: Vector2 = hazard.global_position + Vector2(arm_len, 0).rotated(hazard.rotation)
		var seg_a: Vector2 = hazard.global_position
		var seg_b: Vector2 = arm_tip
		var p: Vector2 = player.global_position
		var ab: Vector2 = seg_b - seg_a
		var t: float = clampf((p - seg_a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
		var closest: Vector2 = seg_a + ab * t
		return closest.distance_to(p) < 46.0

	print("before final approach: state=%s pos=%s" % [session.state, player.global_position])
	var waypoints2 := [Vector2(540, 1750), Vector2(540, 1950), Vector2(540, 2450)]
	for wp in waypoints2:
		var t2 := 0
		while t2 < 500:
			if is_danger.call():
				_hold(player)
			else:
				_seek(player, wp)
			await physics_frame
			t2 += 1
			if player.global_position.distance_to(wp) < 14.0:
				break
			if session.state == GameSession.State.LEVEL_COMPLETE:
				break
		print("approach reached %s in %s ticks state=%s pos=%s" % [wp, t2, session.state, player.global_position])
		if session.state == GameSession.State.LEVEL_COMPLETE:
			break

	var completed: bool = session.state == GameSession.State.LEVEL_COMPLETE
	print("ASSERT v3_l24_capstone_solvable=%s (final state=%s)" % [completed, session.state])
	level.queue_free()
	await physics_frame
	quit(0 if completed else 1)
