extends CanvasLayer

## PHASE 26 — dev-only debug timeline inspector (breadth-pass-2). NOT a
## full editor: a small always-on-top text readout of exactly what a
## developer needs to debug a temporal puzzle without instrumenting code
## by hand. Toggled by F6 from the campaign controller; never shown in
## normal play (nothing wires this into the real campaign flow).
##
## Reads state through the same public surface gameplay code already uses
## (GameSession's clock/loop_index/committed_recordings, LevelRunner's
## _echoes/_hazards) — no new instrumentation hooks added to those classes,
## keeping this purely a read-only observer.

@onready var _label: Label = $Label

var _runner: LevelRunner
var _session: GameSession

func attach(runner: LevelRunner, session: GameSession) -> void:
	_runner = runner
	_session = session

func _process(_delta: float) -> void:
	if not visible or _session == null or _runner == null:
		return
	_label.text = _build_report()

func _build_report() -> String:
	var lines: Array[String] = []
	lines.append("tick %d / %d" % [_session.clock.current_tick, _session.clock.duration_ticks])
	lines.append("loop %d" % (_session.loop_index + 1))
	lines.append("committed echoes: %d" % _session.committed_recordings.size())
	for i in _session.committed_recordings.size():
		var frames: PackedVector2Array = _session.committed_recordings[i]
		var final_pos: Vector2 = frames[-1] if not frames.is_empty() else Vector2.ZERO
		lines.append("  echo %d: %d frames, final (%.0f, %.0f)" % [i + 1, frames.size(), final_pos.x, final_pos.y])
	lines.append("hazards/gates: %d" % _runner.get_hazard_count())
	for h in _runner.get_hazards():
		lines.append("  %s @ %s" % [h.get_class(), h.get("position")])
	return "\n".join(lines)
