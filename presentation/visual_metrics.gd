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

# --- V6 systemic reconstruction: ONE virtual light source, shared by every
# object that fakes depth (walls, Player, Plate, Door, Exit). Every
# highlight/shadow in the game must derive from these same constants —
# no per-object arbitrary offsets. Light comes from upper-left, matching
# the reference; "highlight" edges face LIGHT_DIRECTION, "shadow" edges
# face its opposite. All depth is faked with flat layered shapes/
# StyleBoxFlat — no shaders, no blur passes (mobile-safe, Phase 37).
const LIGHT_DIRECTION := Vector2(-0.7071, -0.7071) # normalized(-1,-1); GDScript consts can't call methods.
const SHADOW_OFFSET_UNIT := Vector2(2.0, 3.0) # one "elevation step" of cast-shadow displacement.
const SHADOW_COLOR := Color(0.0, 0.0, 0.0, 1.0) # alpha applied per-use; keep the hue neutral ink, not colored.
const HIGHLIGHT_COLOR := Color(1.0, 1.0, 1.0, 1.0) # alpha applied per-use.

# --- Elevation levels (Phase 4's "4 presentation elevations") ---
# 0 FLOOR: base surface, no shadow of its own.
# 1 INSET/RECESSED: Plate sockets, Door channels — shadow reads INWARD (a hole), not cast outward.
# 2 WORLD STRUCTURE: walls, Door frames, obstacles — cast shadow onto the floor, has a lit top/left edge.
# 3 ACTIVE TOKEN: Player and other primary actors — strongest contact shadow + highlight, sits visually above everything else.
const ELEVATION_INSET_SHADOW_ALPHA := 0.14
const ELEVATION_STRUCTURE_SHADOW_ALPHA := 0.16
const ELEVATION_STRUCTURE_HIGHLIGHT_ALPHA := 0.12
const ELEVATION_TOKEN_SHADOW_ALPHA := 0.20
const ELEVATION_TOKEN_HIGHLIGHT_ALPHA := 0.22
