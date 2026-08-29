class_name EchoPlayback
extends Area2D

## Plays back one committed recording by directly indexing the authoritative
## tick — it never advances its own counter, so it can never drift from
## GameSession's clock. No AI, no solid collision (Area2D by construction).

@onready var _visual: Node2D = $EchoVisual
@onready var _final_marker: Node2D = $FinalMarker

var _frames: PackedVector2Array = PackedVector2Array()
var _current_tick: int = 0 # the frame index being replayed, for travel_direction().

## was_manual (V4.3 Phase 18): the final-position marker is only genuinely
## useful when the recording was cut short by End Loop — a full-duration
## recording's "final position" is just wherever the Player happened to be
## when the clock ran out, not a planned hold point. Shown only for
## manually-shortened recordings; this is the cleanest semantic rule the
## existing architecture supports, per the V4.3 brief's own suggestion.
func set_recording(frames: PackedVector2Array, was_manual: bool = false) -> void:
	_frames = frames
	visible = not _frames.is_empty()
	set_tick(0)
	if visible and _visual:
		_visual.materialize()
	if _final_marker:
		_final_marker.visible = was_manual

## V4.3 Phase 16: newest Echo reads strongest, older Echoes fade toward a
## floor (never to invisible) — NOW vs PAST, not a rainbow of distinct
## Echo identities. See LevelRunner._refresh_echo_age_hierarchy().
func set_age_alpha_scale(scale: float) -> void:
	if _visual:
		_visual.age_alpha_scale = scale

func clear_recording() -> void:
	_frames = PackedVector2Array()
	visible = false

## Golden rule: for a known recording, every playback tick returns exactly
## the stored frame — this is the only place Echo position is written.
func set_tick(tick: int) -> void:
	_current_tick = tick
	if _frames.is_empty():
		return
	var idx: int = clampi(tick, 0, _frames.size() - 1)
	position = _frames[idx]
	# Keep _final_marker's GLOBAL position pinned at the recording's last
	# frame regardless of where this node (the current-tick position) is.
	# Guarded: some tests instantiate EchoPlayback.new() directly without
	# ever entering the tree, so @onready children never resolve.
	if _final_marker:
		_final_marker.position = _frames[_frames.size() - 1] - position

func frame_count() -> int:
	return _frames.size()

## Which way this Echo is travelling on the frame it is currently replaying.
## An Echo has no velocity of its own — it is replayed positions — so any
## mechanic that needs its heading (V7 Direction Sensor) reads it from the
## recording itself. Returns ZERO on the first frame or an empty recording.
func travel_direction() -> Vector2:
	if _frames.size() < 2:
		return Vector2.ZERO
	var idx: int = clampi(_current_tick, 1, _frames.size() - 1)
	return _frames[idx] - _frames[idx - 1]
