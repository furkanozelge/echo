class_name Palette
extends RefCounted

## V4 DESIGN SYSTEM — centralized visual constants. Not a framework: a
## flat list of tokens that replace scattered, slightly-inconsistent hex
## literals across Player/Echo/world/HUD scripts. New/edited presentation
## code should reference these; existing untouched scripts keep their own
## matching local consts (documented, not silently divergent) rather than
## being churned wholesale this pass — see docs/DESIGN.md's V4 section for
## which is which.
##
## KEY V4 DECISION: Player is no longer near-black-on-near-black with the
## world's own wall color (#2B2622 vs #282419 — same warm-brown hue family,
## genuinely low differentiation once actually compared side by side).
## Player now gets a distinct COOL ink-indigo hue, keeping the same
## "confident near-black" weight/premium quality but reading as clearly
## its own thing against the WARM ink walls — hierarchy through hue, not
## just value.

# --- Foundation ---
const BACKGROUND := Color(0.965, 0.949, 0.902) # #F6F2E6 — warm near-white, unchanged from V3.
const SURFACE := Color(0.988, 0.980, 0.965) # #FCFAF6 — room fill, unchanged from V3.
const WALL := Color(0.157, 0.137, 0.114) # #282419 — warm ink, unchanged from V3.

# --- Player / Echo (V4 change: cool ink-indigo, distinct from warm wall ink) ---
const PLAYER := Color(0.137, 0.161, 0.259) # #232942 — deep indigo-black.
const ECHO_ALPHA := 0.35 # Echo = Player hue, outline, reduced opacity.

# --- Interaction families (unchanged from V3, centralized here now) ---
const INTERACTIVE := Color(0.851, 0.557, 0.298) # #D98E4C — Plate/Door.
const STATE_ACCENT := Color(0.196, 0.42, 0.63) # #32699F — Toggle/Window/Sensor.
const HAZARD := Color(0.82, 0.322, 0.29) # #D1524A — lethal hazards.
const SUCCESS := Color(0.247, 0.478, 0.361) # #3F7A5C — Exit.

# --- Text ---
const TEXT_PRIMARY := Color(0.169, 0.149, 0.133) # #2B2622.
const TEXT_MUTED := Color(0.541, 0.506, 0.443) # #8A8171.

# --- Motion timing families (Phase 35) ---
const DURATION_MICRO := 0.12
const DURATION_INTERACTION := 0.2
const DURATION_LOOP := 0.25
const DURATION_COMPLETION := 0.6
