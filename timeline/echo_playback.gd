class_name EchoPlayback
extends Area2D

## Plays back one committed recording by directly indexing the authoritative
## tick — it never advances its own counter, so it can never drift from
## GameSession's clock. No AI, no solid collision (Area2D by construction).

@onready var _visual: Node2D = $EchoVisual
@onready var _final_marker: Node2D = $FinalMarker

var _frames: PackedVector2Array = PackedVector2Array()

func set_recording(frames: PackedVector2Array) -> void:
	_frames = frames
	visible = not _frames.is_empty()
	set_tick(0)
	if visible and _visual:
		_visual.materialize()

func clear_recording() -> void:
	_frames = PackedVector2Array()
	visible = false

## Golden rule: for a known recording, every playback tick returns exactly
## the stored frame — this is the only place Echo position is written.
func set_tick(tick: int) -> void:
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
