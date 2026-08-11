extends RefCounted

## GameSession extends Node, so instances created here (never added to a
## tree) must be freed manually or they leak for the process lifetime.

func _new_session(duration_ticks: int = 5) -> GameSession:
	var session := GameSession.new()
	session.loop_duration_ticks = duration_ticks
	session.start_level()
	return session

func _tick_n(session: GameSession, n: int, position: Vector2 = Vector2.ZERO) -> void:
	for i in range(n):
		session.advance_tick(position)

func test_start_level_enters_loop_active() -> bool:
	var session := _new_session()
	var ok := session.state == GameSession.State.LOOP_ACTIVE and session.loop_index == 0
	session.free()
	return ok

func test_advance_tick_records_and_advances_clock() -> bool:
	var session := _new_session()
	session.advance_tick(Vector2(1, 2))
	session.advance_tick(Vector2(3, 4))
	var ok := session.clock.current_tick == 2 and session.recorder.frame_count() == 2
	session.free()
	return ok

func test_commit_happens_automatically_at_loop_duration() -> bool:
	var session := _new_session(3)
	_tick_n(session, 3)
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

func test_retry_discards_uncommitted_recording_without_changing_index() -> bool:
	var session := _new_session(10)
	_tick_n(session, 3)
	session.retry_current_loop()
	var ok := session.loop_index == 0 and session.clock.current_tick == 0 \
		and session.recorder.frame_count() == 0 \
		and session.state == GameSession.State.LOOP_ACTIVE
	session.free()
	return ok

func test_retry_preserves_committed_recordings() -> bool:
	var session := _new_session(3)
	_tick_n(session, 3) # commits loop 1
	_tick_n(session, 2) # partial loop 2
	session.retry_current_loop()
	var ok := session.committed_recordings.size() == 1 and session.loop_index == 1
	session.free()
	return ok

func test_full_restart_clears_index_and_committed_recordings() -> bool:
	var session := _new_session(3)
	_tick_n(session, 3)
	_tick_n(session, 3)
	session.full_restart()
	var ok := session.loop_index == 0 and session.clock.current_tick == 0 \
		and session.committed_recordings.is_empty() \
		and session.recorder.frame_count() == 0 \
		and session.state == GameSession.State.LOOP_ACTIVE
	session.free()
	return ok

func test_signals_fire_with_expected_payload() -> bool:
	var session := _new_session(2)
	var captured := [] # mutable box; GDScript lambdas don't reliably rebind bare locals.
	session.loop_committed.connect(func(idx: int, recording: PackedVector2Array, _was_manual: bool) -> void:
		captured.append([idx, recording]))
	session.advance_tick(Vector2(10, 20))
	session.advance_tick(Vector2(30, 40))
	var ok: bool = captured.size() == 1 and captured[0][0] == 1 \
		and captured[0][1] == PackedVector2Array([Vector2(10, 20), Vector2(30, 40)])
	session.free()
	return ok

func test_die_and_retry_fires_player_died_then_behaves_like_retry() -> bool:
	var session := _new_session(10)
	var events := [] # mutable box; GDScript lambdas don't reliably rebind bare locals.
	session.player_died.connect(func() -> void: events.append("died"))
	session.loop_reset.connect(func() -> void: events.append("reset"))
	_tick_n(session, 3)
	session.die_and_retry()
	var ok: bool = events == ["died", "reset"] \
		and session.clock.current_tick == 0 and session.loop_index == 0 \
		and session.state == GameSession.State.LOOP_ACTIVE
	session.free()
	return ok

func test_die_and_retry_preserves_committed_recordings() -> bool:
	var session := _new_session(3)
	_tick_n(session, 3) # commits loop 1
	_tick_n(session, 2) # partial loop 2
	session.die_and_retry()
	var ok := session.committed_recordings.size() == 1 and session.loop_index == 1
	session.free()
	return ok

func test_die_and_retry_is_noop_after_level_complete() -> bool:
	var session := _new_session()
	session.complete_level()
	var events := []
	session.player_died.connect(func() -> void: events.append(true))
	session.die_and_retry()
	var ok: bool = events.is_empty() and session.state == GameSession.State.LEVEL_COMPLETE
	session.free()
	return ok

func test_repeated_reset_cycles_leave_no_state_leak() -> bool:
	var session := _new_session(4)
	for i in range(100):
		match i % 3:
			0:
				_tick_n(session, 4) # completes a loop -> commit
			1:
				_tick_n(session, 1)
				session.retry_current_loop()
			2:
				_tick_n(session, 2)
				session.full_restart()

	var ok := session.clock.current_tick == 0 \
		and session.state == GameSession.State.LOOP_ACTIVE \
		and session.recorder.frame_count() == 0 \
		and session.loop_index >= 0
	session.free()
	return ok
