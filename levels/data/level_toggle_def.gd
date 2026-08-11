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
## PERSISTENT STATE EXPERIMENT (Phase 13, breadth-pass-2): when true, this
## Toggle is NOT reset at loop boundaries — it stays flipped across the
## entire level attempt, breaking GAME.md's "world resets each loop"
## contract on purpose, in an isolated sandbox only. See BACKLOG.md for
## the verdict on whether this belongs in real levels. Default false so
## every existing/normal Toggle is completely unaffected.
@export var persistent: bool = false
