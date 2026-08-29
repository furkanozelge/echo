class_name LevelConveyorDef
extends Resource

## V7 NEW MECHANIC — Flow Strip: a deterministic directional push applied to
## the live Player while inside it. Changes what a route COSTS rather than
## whether it exists: a strip can carry you across a window you could not
## walk in time, or make a corridor one-way in practice without a One-Way's
## hard commitment.
##
## Applies to the live Player only. Echo playback is recorded POSITIONS, so
## an Echo already replays whatever the strip did to it when recorded —
## consistent and deterministic without special-casing.
@export var position: Vector2 = Vector2.ZERO
@export var size: Vector2 = Vector2(200, 200)
@export var push_direction: Vector2 = Vector2.RIGHT
@export var strength: float = 210.0 # px/s, added to the Player's own 420.
