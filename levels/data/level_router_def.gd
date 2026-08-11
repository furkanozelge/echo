class_name LevelRouterDef
extends Resource

## A TemporalRouter wrapping one existing source and routing its
## activated/deactivated state to whichever of two branches (each its own
## set of gated Doors) is currently selected. See
## interactions/temporal_router.gd.
##
## Source is either a Plate (source_plate_index, by index into
## LevelDefinition.plates — the original, still the default) OR a Sensor
## (source_sensor_index, by index into LevelDefinition.sensors — V5.1
## addition). Exactly one should be set; source_sensor_index >= 0 takes
## precedence if both are somehow set. A Sensor source means the router
## forwards an EVENT-TIME delayed crossing instead of a live Plate
## occupancy — a genuinely different temporal thought (routing a delayed
## consequence, not a held one) from the Plate-sourced case.

@export var position: Vector2 = Vector2.ZERO
@export var radius: float = -1.0
@export var source_plate_index: int = 0
@export var source_sensor_index: int = -1
@export var branch_a_door_indices: Array[int] = []
@export var branch_b_door_indices: Array[int] = []
