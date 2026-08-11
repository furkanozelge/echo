extends LevelRunner

## ANOMALOUS ECHO EXPERIMENT (Phase 14, breadth-pass-2) — development-only,
## never reachable from the real campaign. Proves the technical question:
## can a deviation from normal Echo rules ("an Echo pauses," "an Echo takes
## one different action") be authored later without new engine work?
##
## Answer demonstrated here: YES, trivially — EchoPlayback.set_recording()
## takes a plain PackedVector2Array and has NO idea whether it came from a
## real recorded loop or was hand-authored. This scene injects one
## hand-authored recording with a deliberate multi-tick PAUSE spliced into
## the middle (the same position repeated for `PAUSE_TICKS` frames) next to
## a normal one for comparison — the anomalous one visibly hesitates where
## the normal one does not, using zero new EchoPlayback/EchoVisual code.
##
## Verdict (see BACKLOG.md for the full writeup): the mechanism is free —
## the real cost of using this in the actual campaign is entirely a
## LATE-GAME PACING/TRUST decision (the brief's own "do not use before the
## player deeply trusts normal Echo behavior"), not an architecture one.
## This file stays a standalone dev sandbox; nothing here is wired into
## Campaign v2/v3.

const PAUSE_TICKS := 90 # 1.5s dwell — long enough to read as deliberate, not a stutter.

func _build_level() -> void:
	loop_duration_ticks = 300
	spawn_position = Vector2(540, 420)
	_add_room_walls(Rect2(90, 300, 900, 900))

	var exit_node: Exit = preload("res://interactions/exit.tscn").instantiate()
	exit_node.position = Vector2(540, 1100)
	exit_node.player_reached.connect(func() -> void: _session.complete_level())
	add_child(exit_node)

	call_deferred("_spawn_scripted_echoes")

func _spawn_scripted_echoes() -> void:
	var normal_frames := _straight_line_recording(Vector2(300, 500), Vector2(300, 1000), 200)
	var anomalous_frames := _paused_recording(Vector2(780, 500), Vector2(780, 1000), 200)

	var normal_echo: EchoPlayback = ECHO_SCENE.instantiate()
	add_child(normal_echo)
	normal_echo.set_recording(normal_frames)
	_echoes.append(normal_echo)

	var anomalous_echo: EchoPlayback = ECHO_SCENE.instantiate()
	add_child(anomalous_echo)
	anomalous_echo.set_recording(anomalous_frames)
	_echoes.append(anomalous_echo)

func _straight_line_recording(from: Vector2, to: Vector2, frames: int) -> PackedVector2Array:
	var result := PackedVector2Array()
	for i in frames:
		result.append(from.lerp(to, float(i) / float(frames - 1)))
	return result

## Identical total frame count and endpoints to _straight_line_recording,
## but PAUSE_TICKS of it are spent motionless halfway through — the
## anomalous deviation. Still just a PackedVector2Array; EchoPlayback
## cannot tell the difference from a real recording.
func _paused_recording(from: Vector2, to: Vector2, frames: int) -> PackedVector2Array:
	var moving_frames := frames - PAUSE_TICKS
	var half := moving_frames / 2
	var result := PackedVector2Array()
	for i in half:
		result.append(from.lerp(to, float(i) / float(moving_frames - 1)))
	var pause_pos: Vector2 = from.lerp(to, float(half) / float(moving_frames - 1))
	for i in PAUSE_TICKS:
		result.append(pause_pos)
	for i in range(half, moving_frames):
		result.append(from.lerp(to, float(i) / float(moving_frames - 1)))
	return result
