class_name LevelToggleDef
extends Resource

## A ToggleSwitch placement and which Door(s) it gates — same
## controls_door_indices shape as LevelPlateDef, since a Door's AND-gate
## doesn't care whether the source is a Plate or a Toggle.

@export var position: Vector2 = Vector2.ZERO
@export var controls_door_indices: Array[int] = []
