class_name LevelWindowDef
extends Resource

## A TimedWindowGate placement: the gate sits at `position`; the pad is
## `pad_offset` away from it (matches TimedWindowGate's own local
## pad_position). Self-contained — unlike Plate/Toggle it does not use
## the divider/Door AND-gate wiring, since it IS its own gate.

@export var position: Vector2 = Vector2.ZERO
@export var pad_offset: Vector2 = Vector2(-160, 0)
@export var gate_size: Vector2 = Vector2(200, 40)
@export var window_ticks: int = 240
