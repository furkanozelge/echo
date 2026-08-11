class_name LevelOneWayDef
extends Resource

## A OneWayGate placement — a directional wall segment, not wired through
## the divider/Door AND-gate system since it has no open/closed state.

@export var position: Vector2 = Vector2.ZERO
@export var size: Vector2 = Vector2(200, 28)
@export var passable_direction: Vector2 = Vector2.DOWN
