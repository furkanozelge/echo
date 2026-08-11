class_name LevelToggleDef
extends Resource

## A ToggleSwitch placement and which Door(s) it gates — same
## controls_door_indices shape as LevelPlateDef, since a Door's AND-gate
## doesn't care whether the source is a Plate or a Toggle.
##
## requires_before (ORDER primitive): indices into the level's own toggles
## array that must already be active before THIS toggle's contact is
## honored — touching it too early is silently ignored (SEQUENCE / ORDER
## MATTERS decision), reusing Toggle's existing latch/reset rather than a
## new rule engine.

@export var position: Vector2 = Vector2.ZERO
@export var controls_door_indices: Array[int] = []
@export var requires_before: Array[int] = []
