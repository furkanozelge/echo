class_name LevelBeaconDef
extends Resource

## V7 NEW MECHANIC — Temporal Beacon: a free-running periodic pulse, the
## level's public metronome. Unlike every other source in the game it is
## driven by nothing the player does: it is a fact about the level that can
## be read, counted, and planned against. Deterministic by construction —
## phase is a pure function of the authoritative tick.
@export var position: Vector2 = Vector2.ZERO
@export var period_ticks: int = 240
@export var pulse_ticks: int = 60 # how long each pulse stays active.
@export var phase_offset_ticks: int = 0 # lets two beacons beat against each other.
@export var controls_door_indices: Array[int] = []
