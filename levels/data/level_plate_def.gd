class_name LevelPlateDef
extends Resource

## A Pressure Plate and which Door(s) it gates. A Door opens only while
## EVERY plate that lists it is active (AND) — this single rule already
## covers L4-L6's one-plate case and L7/L8's two-plate simultaneous case
## without a separate mechanic.

@export var position: Vector2 = Vector2.ZERO
@export var radius: float = -1.0 # -1 = use PressurePlate's own default.
@export var controls_door_indices: Array[int] = []
## Matches PressurePlate.ActorFilter ordinals: 0=ANY, 1=PLAYER_ONLY, 2=ECHO_ONLY.
@export var actor_filter: int = 0
