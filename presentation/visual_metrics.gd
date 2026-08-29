class_name VisualMetrics
extends RefCounted

## V5 Part B — shared scale/timing constants so new V5 objects don't
## reinvent arbitrary numbers per file. Deliberately flat, not a
## framework: add a constant here only when a second object would
## otherwise duplicate the same magic number.

# --- Scale ---
const WALL_THICKNESS := 28.0 # collision thickness — do not change without touching level geometry.
const WALL_VISUAL_GROW := 17.0 # V9: presentation-only pad added around each wall's collision rect so it reads as a structural mass, not a thin stroke. Never affects the CollisionShape2D built from WALL_THICKNESS.
const WALL_VISUAL_RADIUS := 15.0 # rounded-corner radius for individual wall masses (interior dividers/extra walls).
const BOARD_FRAME_VISUAL_GROW := 34.0 # V8: extra visual-only thickness added on top of WALL_THICKNESS for the outer board body — this is the single biggest lever against the "thin black rectangle" read.
const BOARD_CORNER_RADIUS := 96 # V17 (direct target-image comparison): reference corners sweep much wider/softer than 64px produced — outer board corner radius, px.
const BEVEL_DEPTH_RATIO := 0.4 # fraction of a wall mass's own thickness given to the darker "side face" rim (V8 two-tone chamfer — see board_frame.gd/wall_visual.gd).
const BEVEL_LIGHT_SHIFT := 5.0 # px the lighter "top face" layer is nudged toward the light, biasing the rim thicker on the shadow side.
const MIN_BEVEL_PX := 7.0 # V9: thin masses (dividers) were computing a near-zero bevel band and losing the two-tone read entirely — floor on the bevel width.
const FLOOR_LIP_WIDTH := 6.0 # V9: thin intermediate band drawn between a wall's inner face and the recessed floor.
const PLAYER_RADIUS := 118.0 # V20 (full product convergence, real-gameplay measurement): 76 still rendered as a ~40px dot on a real 1080px-wide production capture (levels/data_v3/v3_l1) — a "small icon in a large board," not the controlled hero object. Bumped again, measured the same way: real level, real camera, real viewport, not an isolated rig.
const INTERACTION_RADIUS := 52.0 # Plate/Toggle/Sensor footprint family.
const EXIT_RADIUS := 88.0 # V20: previously 1.47x PLAYER_RADIUS — the Exit read as a "giant destination badge" next to a "tiny pebble" Player. Now ~0.75x the corrected Player radius so Player reads as the primary hero object and Exit remains important without dominating. (88, not 90 — 90.0 exactly hits a floating-point coincidence in exit.gd's _draw_sliver() that produces collinear/degenerate points and fails polygon triangulation every redraw; swept 60-130 in dev_tools/repro_exit_polygon_bug.gd to confirm 88 has no such collision.)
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
