class_name LevelMovingLaserDef
extends Resource

## A MovingLaser hazard placement. `travel_offset` is the sweep half-extent
## around `position` (e.g. Vector2(300,0) sweeps 600px horizontally).

@export var position: Vector2 = Vector2.ZERO
@export var travel_offset: Vector2 = Vector2(300, 0)
@export var period_ticks: int = 240
@export var beam_radius: float = 22.0
