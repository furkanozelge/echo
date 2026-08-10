extends RefCounted

func test_start_clears_frames() -> bool:
	var recorder := TimelineRecorder.new()
	recorder.record(Vector2(1, 1))
	recorder.start()
	return recorder.frame_count() == 0

func test_record_appends_in_order() -> bool:
	var recorder := TimelineRecorder.new()
	recorder.start()
	recorder.record(Vector2(1, 0))
	recorder.record(Vector2(2, 0))
	recorder.record(Vector2(3, 0))
	var frozen := recorder.commit()
	return frozen == PackedVector2Array([Vector2(1, 0), Vector2(2, 0), Vector2(3, 0)])

func test_discard_clears_without_committing() -> bool:
	var recorder := TimelineRecorder.new()
	recorder.start()
	recorder.record(Vector2(5, 5))
	recorder.discard()
	return recorder.frame_count() == 0

func test_commit_resets_recorder_for_next_loop() -> bool:
	var recorder := TimelineRecorder.new()
	recorder.start()
	recorder.record(Vector2(1, 1))
	recorder.commit()
	return recorder.frame_count() == 0

func test_commit_returns_independent_copy() -> bool:
	var recorder := TimelineRecorder.new()
	recorder.start()
	recorder.record(Vector2(1, 1))
	var frozen := recorder.commit()
	recorder.record(Vector2(99, 99)) # next loop's recording must not alias the frozen one
	return frozen == PackedVector2Array([Vector2(1, 1)]) and recorder.frame_count() == 1
