class_name LevelSyncNodeDef
extends Resource

## A Sync Node and which Door(s) it gates — same AND-wiring shape as
## LevelPlateDef/LevelToggleDef/LevelEchoAnchorDef. See
## interactions/sync_node.gd for the activation rule (Player + Echo
## arrive within tolerance_ticks of each other).

@export var position: Vector2 = Vector2.ZERO
@export var radius: float = -1.0 # -1 = use SyncNode's own default.
@export var tolerance_ticks: int = -1 # -1 = use SyncNode's own default.
@export var controls_door_indices: Array[int] = []
