class_name TimelineRecorder
extends RefCounted

## Records the Player's resolved visible position once per physics tick.
## Does not re-simulate anything — it only stores what already happened.
## Frame `i` in the committed array is the position at tick `i`.

var _frames: PackedVector2Array = PackedVector2Array()

func start() -> void:
	_frames.clear()

func record(position: Vector2) -> void:
	_frames.append(position)

func discard() -> void:
	_frames.clear()

## Freezes the current recording and returns it; the recorder is left ready
## to start the next loop. The returned array is a copy — safe to hand to
## an EchoPlayback without aliasing the recorder's internal buffer.
func commit() -> PackedVector2Array:
	var frozen := _frames.duplicate()
	_frames.clear()
	return frozen

func frame_count() -> int:
	return _frames.size()
