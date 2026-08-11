class_name VisualMetrics
extends RefCounted

## V5 Part B — shared scale/timing constants so new V5 objects don't
## reinvent arbitrary numbers per file. Deliberately flat, not a
## framework: add a constant here only when a second object would
## otherwise duplicate the same magic number.

# --- Scale ---
const WALL_THICKNESS := 28.0
const PLAYER_RADIUS := 30.0
const INTERACTION_RADIUS := 40.0 # Plate/Toggle/Sensor footprint family.
const ACTOR_MARK_SCALE := 0.22 # fraction of an interactable's own radius.
const CONDITION_SLOT_RADIUS := 6.0 # Door requirement-slot pips.

# --- Connector (CausalLink) ---
const CONNECTOR_WIDTH := 2.0
const CONNECTOR_INACTIVE_ALPHA := 0.1
const CONNECTOR_PULSE_RADIUS := 6.0

# --- Timing families (extends Palette.DURATION_*) ---
const DURATION_BLOCKED := 0.2 # wrong-actor / wrong-order rejection.
const DURATION_MECHANICAL := 0.2 # Door/CyclingWall panel slide, Toggle flip.
const DURATION_CAUSAL_TRANSFER := 0.22 # CausalLink pulse travel time.
