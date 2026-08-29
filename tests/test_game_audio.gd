extends RefCounted

## core/game_audio.gd (V4.2 Phase 2-6): respects AppSettings.sound_enabled
## live, Echo-triggered events play quieter than Player, and near-duplicate
## identical events within the dedup window collapse to one (Phase 5's
## multi-Echo cacophony guard).

func _snapshot_streams() -> Array:
	var streams := []
	for p in GameAudio._pool:
		streams.append(p.stream)
	return streams

func _any_changed(before: Array) -> bool:
	for i in GameAudio._pool.size():
		if GameAudio._pool[i].stream != before[i]:
			return true
	return false

func test_sound_off_plays_nothing() -> bool:
	var previous := AppSettings.settings.sound_enabled
	AppSettings.settings.sound_enabled = false

	var before := _snapshot_streams()
	GameAudio.play(&"plate_press")
	var ok: bool = not _any_changed(before)

	AppSettings.settings.sound_enabled = previous
	return ok

func test_sound_on_plays_a_tone() -> bool:
	var previous := AppSettings.settings.sound_enabled
	AppSettings.settings.sound_enabled = true

	var before := _snapshot_streams()
	GameAudio.play(&"plate_press")
	var ok: bool = _any_changed(before)

	AppSettings.settings.sound_enabled = previous
	return ok

func test_unknown_event_is_a_safe_noop() -> bool:
	AppSettings.settings.sound_enabled = true
	var before := _snapshot_streams()
	GameAudio.play(&"not_a_real_event")
	return not _any_changed(before)

## Phase 5: three Echoes hitting the same Plate within the same instant
## must not produce three audible tones — only the first within the dedup
## window actually plays.
func test_rapid_duplicate_events_are_deduped() -> bool:
	var previous := AppSettings.settings.sound_enabled
	AppSettings.settings.sound_enabled = true
	GameAudio._last_played_at.clear() # isolate from any prior test's timing.

	GameAudio.play(&"toggle_switch")
	var mid := _snapshot_streams()
	GameAudio.play(&"toggle_switch") # immediately after — well within DEDUP_WINDOW_S.
	var ok: bool = not _any_changed(mid)

	AppSettings.settings.sound_enabled = previous
	GameAudio._last_played_at.clear()
	return ok

## Phase 8: an Echo-triggered event must still actually play (never fully
## silenced) but at reduced volume relative to the same Player event.
## The dedup window (GameAudio.DEDUP_WINDOW_S) is keyed off real wall-clock
## milliseconds (Time.get_ticks_msec()), not a simulated tick — waiting it
## out with a real timer was flaky under CPU contention (a slow frame
## could leave less than DEDUP_WINDOW_S of real time elapsed despite the
## timer firing, or system load could stall the timer signal itself).
## Clearing this event's dedup entry directly is a deterministic stand-in
## for "the window has already elapsed" — exactly the state play() checks
## via `_last_played_at.get(event, ...)` — with no dependency on real time.
func test_echo_source_plays_quieter_than_player() -> bool:
	var previous := AppSettings.settings.sound_enabled
	AppSettings.settings.sound_enabled = true
	GameAudio._last_played_at.clear()

	GameAudio.play(&"plate_press", &"player")
	var player_stream: AudioStreamWAV = GameAudio._pool[(GameAudio._next_pool_index - 1 + GameAudio._pool.size()) % GameAudio._pool.size()].stream

	GameAudio._last_played_at.erase(&"plate_press")
	GameAudio.play(&"plate_press", &"echo")
	var echo_stream: AudioStreamWAV = GameAudio._pool[(GameAudio._next_pool_index - 1 + GameAudio._pool.size()) % GameAudio._pool.size()].stream

	var player_peak := _peak_amplitude(player_stream)
	var echo_peak := _peak_amplitude(echo_stream)

	AppSettings.settings.sound_enabled = previous
	GameAudio._last_played_at.clear()
	return echo_peak > 0.0 and echo_peak < player_peak

func _peak_amplitude(stream: AudioStreamWAV) -> int:
	var peak := 0
	for i in range(0, stream.data.size(), 2):
		var v: int = absi(stream.data.decode_s16(i))
		if v > peak:
			peak = v
	return peak
