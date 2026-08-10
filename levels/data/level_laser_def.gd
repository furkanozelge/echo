class_name LevelLaserDef
extends Resource

## A TimedLaser hazard placement. Timing fields are opt-in overrides;
## -1 means "use TimedLaser's own default" so most levels only need to
## set position.

@export var position: Vector2 = Vector2.ZERO
@export var beam_length: float = -1.0 # -1 = span the arena's full width.
@export var cycle_ticks: int = -1
@export var safe_ticks: int = -1
@export var warning_ticks: int = -1
