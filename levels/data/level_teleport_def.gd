class_name LevelTeleportDef
extends Resource

## V7 NEW MECHANIC — Teleport Pad: entering it moves the live Player to
## `target_position`. One-directional and deterministic; `cooldown_ticks`
## prevents the arrival re-triggering a pad it lands on.
##
## Changes CONNECTIVITY, which is why it earns a place next to the One-Way:
## a pad can make a sealed chamber reachable while leaving it non-returnable,
## turning "where can I get to" into a real planning question again.
@export var position: Vector2 = Vector2.ZERO
@export var target_position: Vector2 = Vector2.ZERO
@export var radius: float = 46.0
@export var cooldown_ticks: int = 45
