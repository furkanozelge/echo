class_name LevelEchoAnchorDef
extends Resource

## An Echo Anchor and which Door(s) it gates — same AND-wiring shape as
## LevelPlateDef/LevelToggleDef. See interactions/echo_anchor.gd for the
## activation rule (a committed Echo's FINAL position lies inside radius).

@export var position: Vector2 = Vector2.ZERO
@export var radius: float = -1.0 # -1 = use EchoAnchor's own default.
@export var controls_door_indices: Array[int] = []
