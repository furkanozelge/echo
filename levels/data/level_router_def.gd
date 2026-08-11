class_name LevelRouterDef
extends Resource

## A TemporalRouter wrapping one existing Plate (by index into
## LevelDefinition.plates) and routing its activated/deactivated state to
## whichever of two branches (each its own set of gated Doors) is
## currently selected. See interactions/temporal_router.gd.

@export var position: Vector2 = Vector2.ZERO
@export var radius: float = -1.0
@export var source_plate_index: int = 0
@export var branch_a_door_indices: Array[int] = []
@export var branch_b_door_indices: Array[int] = []
