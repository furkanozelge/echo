class_name LoopClock
extends RefCounted

## Fixed-tick authoritative loop timer. Physics ticks are the single source
## of truth for gameplay time; nothing here reads engine delta or wall time.

var duration_ticks: int = 0
var current_tick: int = 0

func configure(ticks: int) -> void:
	duration_ticks = maxi(ticks, 1)
	current_tick = 0

func tick() -> void:
	current_tick += 1

func is_finished() -> bool:
	return current_tick >= duration_ticks

func reset() -> void:
	current_tick = 0

## 0..1 fraction of the loop elapsed. For HUD/VFX only — never gameplay truth.
func progress() -> float:
	if duration_ticks <= 0:
		return 0.0
	return clampf(float(current_tick) / float(duration_ticks), 0.0, 1.0)
