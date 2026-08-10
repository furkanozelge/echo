extends RefCounted

## Golden Echo test: for a known recording, every playback tick returns
## exactly the stored frame — no interpolation, no drift.

func _known_recording() -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(0, 0),
		Vector2(10, 0),
		Vector2(10, 10),
		Vector2(20, 10),
		Vector2(20, 25),
	])

func test_golden_playback_matches_every_stored_frame_exactly() -> bool:
	var echo := EchoPlayback.new()
	var frames := _known_recording()
	echo.set_recording(frames)
	var ok := true
	for tick in range(frames.size()):
		echo.set_tick(tick)
		if echo.position != frames[tick]:
			ok = false
			break
	echo.free()
	return ok

func test_tick_past_recording_end_clamps_to_last_frame() -> bool:
	var echo := EchoPlayback.new()
	var frames := _known_recording()
	echo.set_recording(frames)
	echo.set_tick(9999)
	var ok := echo.position == frames[frames.size() - 1]
	echo.free()
	return ok

func test_empty_recording_is_hidden_and_safe() -> bool:
	var echo := EchoPlayback.new()
	echo.set_recording(PackedVector2Array())
	echo.set_tick(0) # must not crash on empty frames
	var ok := not echo.visible
	echo.free()
	return ok

func test_set_recording_makes_echo_visible() -> bool:
	var echo := EchoPlayback.new()
	echo.set_recording(_known_recording())
	var ok := echo.visible
	echo.free()
	return ok

func test_replaying_from_tick_zero_reproduces_start() -> bool:
	var echo := EchoPlayback.new()
	var frames := _known_recording()
	echo.set_recording(frames)
	echo.set_tick(3)
	echo.set_tick(0) # loop restarted; Echo must snap back exactly, not ease
	var ok := echo.position == frames[0]
	echo.free()
	return ok
