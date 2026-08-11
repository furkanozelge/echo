class_name LevelSensorDef
extends Resource

## A TimedSensorGate placement: the gate sits at `position`; the sensor is
## `sensor_offset` away from it (matches TimedSensorGate's own local
## sensor_offset). Self-contained like LevelWindowDef — it IS its own gate,
## not wired through the divider/Door AND-gate system.

@export var position: Vector2 = Vector2.ZERO
@export var sensor_offset: Vector2 = Vector2(-160, 0)
@export var gate_size: Vector2 = Vector2(200, 40)
@export var delay_ticks: int = 120
@export var open_ticks: int = 180
## Matches TimedSensorGate.ActorFilter ordinals: 0=ANY, 1=PLAYER_ONLY, 2=ECHO_ONLY.
@export var actor_filter: int = 0
