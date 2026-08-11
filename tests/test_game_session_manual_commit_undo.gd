extends RefCounted

## Focused tests for Phase 4/5's new GameSession capabilities: manual early
## commit (reuses commit_loop(), just called before the clock finishes) and
## undo_last_echo(). Also covers had_death_this_attempt, the no-death
## mastery indicator's source of truth.

func _new_session(duration_ticks: int = 10) -> GameSession:
	var session := GameSession.new()
	session.loop_duration_ticks = duration_ticks
	session.start_level()
	return session

func test_manual_commit_before_duration_freezes_short_recording() -> bool:
	var session := _new_session(100)
	session.advance_tick(Vector2(1, 1))
	session.advance_tick(Vector2(2, 2))
	session.advance_tick(Vector2(3, 3))
	session.commit_loop()
	var ok := session.loop_index == 1 \
		and session.committed_recordings.size() == 1 \
		and session.committed_recordings[0].size() == 3 \
		and session.state == GameSession.State.LOOP_ACTIVE \
		and session.clock.current_tick == 0
	session.free()
	return ok

func test_undo_last_echo_removes_most_recent_recording_only() -> bool:
	var session := _new_session(3)
	session.advance_tick(Vector2(1, 1))
	session.advance_tick(Vector2(1, 1))
	session.advance_tick(Vector2(1, 1)) # commits loop 1.
	session.advance_tick(Vector2(2, 2))
	session.advance_tick(Vector2(2, 2))
	session.advance_tick(Vector2(2, 2)) # commits loop 2.
	var ok := session.committed_recordings.size() == 2 and session.loop_index == 2
	session.undo_last_echo()
	ok = ok and session.committed_recordings.size() == 1 and session.loop_index == 1 \
		and session.state == GameSession.State.LOOP_ACTIVE
	session.free()
	return ok

func test_undo_last_echo_is_noop_with_no_committed_recordings() -> bool:
	var session := _new_session()
	session.undo_last_echo()
	var ok := session.committed_recordings.is_empty() and session.loop_index == 0
	session.free()
	return ok

func test_undo_last_echo_is_noop_when_level_complete() -> bool:
	var session := _new_session(1)
	session.advance_tick(Vector2.ZERO) # commits one recording.
	session.complete_level()
	session.undo_last_echo()
	var ok := session.committed_recordings.size() == 1 and session.state == GameSession.State.LEVEL_COMPLETE
	session.free()
	return ok

func test_death_occurred_this_attempt_tracks_across_loop_resets_until_full_restart() -> bool:
	var session := _new_session()
	var ok := not session.had_death_this_attempt
	session.die_and_retry()
	ok = ok and session.had_death_this_attempt
	session.retry_current_loop() # a voluntary retry must not clear it.
	ok = ok and session.had_death_this_attempt
	session.full_restart()
	ok = ok and not session.had_death_this_attempt
	session.free()
	return ok

func test_death_occurred_this_attempt_signal_fires_only_once_per_attempt() -> bool:
	var session := _new_session()
	# GDScript lambdas capture outer locals by value, not by reference — a
	# plain int wouldn't observe mutations from inside the callable. Array is
	# a reference type, so this actually works as a shared counter.
	var fire_count: Array[int] = [0]
	session.death_occurred_this_attempt.connect(func() -> void: fire_count[0] += 1)
	session.die_and_retry()
	session.die_and_retry()
	session.die_and_retry()
	var ok := fire_count[0] == 1
	session.free()
	return ok
