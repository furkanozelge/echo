extends RefCounted

## GameSession extends Node, so instances created here (never added to a
## tree) must be freed manually or they leak for the process lifetime.

func _new_session(duration_ticks: int = 5) -> GameSession:
	var session := GameSession.new()
	session.loop_duration_ticks = duration_ticks
	session.start_level()
	return session

func test_start_level_enters_loop_active() -> bool:
	var session := _new_session()
	var ok := session.state == GameSession.State.LOOP_ACTIVE and session.loop_index == 0
	session.free()
	return ok

func test_commit_loop_increments_index_and_resets_clock() -> bool:
	var session := _new_session()
	session.clock.tick()
	session.clock.tick()
	session.commit_loop()
	var ok := session.loop_index == 1 and session.clock.current_tick == 0 \
		and session.state == GameSession.State.LOOP_ACTIVE
	session.free()
	return ok

func test_commit_loop_is_noop_when_not_active() -> bool:
	var session := _new_session()
	session.state = GameSession.State.LEVEL_COMPLETE
	session.commit_loop()
	var ok := session.loop_index == 0
	session.free()
	return ok

func test_retry_resets_clock_without_changing_index() -> bool:
	var session := _new_session()
	session.commit_loop()
	session.clock.tick()
	session.clock.tick()
	session.retry_current_loop()
	var ok := session.loop_index == 1 and session.clock.current_tick == 0 \
		and session.state == GameSession.State.LOOP_ACTIVE
	session.free()
	return ok

func test_full_restart_clears_loop_index() -> bool:
	var session := _new_session()
	session.commit_loop()
	session.commit_loop()
	session.clock.tick()
	session.full_restart()
	var ok := session.loop_index == 0 and session.clock.current_tick == 0 \
		and session.state == GameSession.State.LOOP_ACTIVE
	session.free()
	return ok

func test_signals_fire_with_expected_payload() -> bool:
	var session := _new_session()
	var captured := [] # mutable box; GDScript lambdas don't reliably rebind bare locals.
	session.loop_committed.connect(func(idx: int) -> void: captured.append(idx))
	session.commit_loop()
	var ok := captured == [1]
	session.free()
	return ok

func test_repeated_reset_cycles_leave_no_state_leak() -> bool:
	var session := _new_session(4)
	for i in range(100):
		match i % 3:
			0:
				session.clock.tick()
				session.commit_loop()
			1:
				session.clock.tick()
				session.retry_current_loop()
			2:
				session.clock.tick()
				session.clock.tick()
				session.full_restart()

	var ok := session.clock.current_tick == 0 \
		and session.state == GameSession.State.LOOP_ACTIVE \
		and session.loop_index >= 0
	session.free()
	return ok
