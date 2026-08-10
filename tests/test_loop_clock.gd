extends RefCounted

func test_configure_resets_current_tick() -> bool:
	var clock := LoopClock.new()
	clock.configure(10)
	return clock.current_tick == 0 and clock.duration_ticks == 10

func test_tick_advances_by_one() -> bool:
	var clock := LoopClock.new()
	clock.configure(10)
	clock.tick()
	clock.tick()
	return clock.current_tick == 2

func test_is_finished_at_exact_duration() -> bool:
	var clock := LoopClock.new()
	clock.configure(3)
	clock.tick()
	clock.tick()
	if clock.is_finished():
		return false
	clock.tick()
	return clock.is_finished()

func test_reset_returns_to_zero() -> bool:
	var clock := LoopClock.new()
	clock.configure(5)
	clock.tick()
	clock.tick()
	clock.reset()
	return clock.current_tick == 0 and not clock.is_finished()

func test_progress_is_clamped_fraction() -> bool:
	var clock := LoopClock.new()
	clock.configure(4)
	clock.tick()
	if not is_equal_approx(clock.progress(), 0.25):
		return false
	clock.tick()
	clock.tick()
	clock.tick()
	clock.tick() # over-tick past duration
	return is_equal_approx(clock.progress(), 1.0)

func test_configure_rejects_non_positive_duration() -> bool:
	var clock := LoopClock.new()
	clock.configure(0)
	return clock.duration_ticks == 1
