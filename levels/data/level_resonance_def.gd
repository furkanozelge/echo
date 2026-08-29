class_name LevelResonanceDef
extends Resource

## V7 NEW MECHANIC — Resonance Plate: needs `required_actors` actors inside
## it AT THE SAME MOMENT. A normal Plate asks "is someone here?"; this asks
## "are we here TOGETHER?", which a single actor can never satisfy no matter
## how well it is timed. The first mechanic that makes an Echo mandatory as
## a BODY rather than as a signal.
@export var position: Vector2 = Vector2.ZERO
@export var radius: float = -1.0 # -1 = use ResonancePlate's own default.
@export var required_actors: int = 2
@export var controls_door_indices: Array[int] = []
