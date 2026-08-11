class_name LevelSignalInverterDef
extends Resource

## A Signal Inverter wrapping one PressurePlate (by index into
## LevelDefinition.plates) and which Door(s) it gates. See
## interactions/signal_inverter.gd for the activation rule (active while
## the source plate is NOT).

@export var position: Vector2 = Vector2.ZERO
@export var source_plate_index: int = 0
@export var controls_door_indices: Array[int] = []
