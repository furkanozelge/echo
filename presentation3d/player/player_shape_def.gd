class_name PlayerShapeDef
extends RefCounted

## Data definition for one cosmetic Player/Echo body shape. Consumed by
## SoftTokenMeshFactory.build_mesh() to produce the actual ArrayMesh.
##
## V2 GEOMETRY MODEL (cosmetic rebuild pass): V1 placed every corner at a
## forced UNIFORM angle step (2*PI/n), varying only per-vertex RADIUS --
## that one constraint is exactly why 8 of the 22 shapes collapsed into
## "pentagon/hexagon with slightly different corner distances," despite
## having distinct names. V2 stores an EXPLICIT footprint: a hand-placed
## list of (x, z) corner points, so a kite's nose can sit close together
## near the front while its shoulders sit wide and its tail sits as a
## single planted point far behind -- genuine asymmetric silhouette
## control, not radius-only variation on a fixed polygon.
##
## TRUE ROUNDING: `roundness` (0..1) runs the footprint through Chaikin
## corner-cutting (SoftTokenMeshFactory._round_footprint) before
## extrusion -- this is what turns a hand-placed sharp-cornered polygon
## into a genuinely soft silhouette, rather than relying on a large
## vertex count alone.
##
## SCREEN-SPACE CALIBRATION: `display_scale` is a per-shape presentation
## multiplier on top of the shared Player3D.VISUAL_SCALE -- some
## silhouettes (very compact/low, or very elongated) read as less
## visually massive than others even at an identical bounding radius, so
## each shape gets its own small corrective factor instead of forcing
## every footprint to the same raw size (which produces exactly the
## "some cosmetics look bigger/smaller" problem this pass is fixing).

var id: StringName
var display_name: String
var collection: StringName # &"Default", &"Shortlist", &"SetA", &"SetB", &"SetC", &"Legacy".
var price_gold: int
var unlocked_by_default: bool

var footprint: Array # Array[Vector2], local (x, z) corner points, roughly -0.3..0.3 range.
var roundness: float = 0.35 # 0 = sharp polygon, 1 = maximally chamfered.
var round_iterations: int = 2

var height: float = 0.46
var mid_height: float = 0.30
var mid_scale: float = 0.82
var top_scale: float = 0.50
var top_offset_z: float = -0.05
var top_offset_x: float = 0.02

var lobes: int = 0 # optional sinusoidal modulation on the TOP ring only (crown/petal silhouettes).
var lobe_depth: float = 0.0

var accent_mode: StringName = &"diamond" # &"diamond" or &"none".
var display_scale: float = 1.0 # per-shape screen-space calibration multiplier (see header).
var family: StringName = &"shield" # shield | pebble | crown | badge | kite | jewel | capsule | crest.

func _init(p: Dictionary = {}) -> void:
	for key in p:
		set(key, p[key])
