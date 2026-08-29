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
const BACKGROUND := Color(0.965, 0.949, 0.902) # #F6F2E6 — warm near-white screen surround.
const SURFACE := Color(0.961, 0.949, 0.914) # #F5F2E9 — warm ivory/ceramic floor, slightly warmer than V3's near-white.
const WALL := Color(0.259, 0.243, 0.220) # #423E38 — V14: nudged slightly cooler/less-taupe than V13, closer to the target's neutral graphite than a warm brown.
const WALL_TOP_FACE := Color(0.478, 0.455, 0.412) # #7A746A — V14: pushed lighter still — the V13 chamfer read as fairly flat/low-contrast against the side face once compared directly to the target's more sculptural highlight.
const WALL_SIDE_FACE := Color(0.176, 0.161, 0.141) # #2D2924 — V14: pulled a touch darker again to restore chamfer CONTRAST after lightening the top face — still well clear of V9b's near-black, but the two-tone read is stronger.
const FLOOR_LIP := Color(0.902, 0.882, 0.827) # #E6E1D3 — V9: intermediate band between wall and floor, where the wall's inner face meets the recessed floor.
const EXIT_FRAME_DARK := Color(0.788, 0.757, 0.706) # #C9C1B4 — V17: pale stone Exit rim shadow face — NOT graphite; the housing must read as a light socket frame, distinct from the dark wall material.
const EXIT_FRAME_LIGHT := Color(0.933, 0.914, 0.871) # #EEE9DE — pale stone Exit rim lit face, close to floor tone.

# --- Player / Echo (cool ink-indigo, distinct from warm wall charcoal) ---
const PLAYER := Color(0.137, 0.161, 0.259) # #232942 — deep indigo-black.
const ECHO_ALPHA := 0.35 # Echo = Player hue, outline, reduced opacity.

# --- Interaction families (V7: INTERACTIVE pulled toward a muted warm bronze/metal, less orange-cheerful) ---
const INTERACTIVE := Color(0.784, 0.671, 0.475) # #C8AB79 — V18: warm champagne bronze (direct target-image comparison) — the previous #C19D65 read too brown/dark; premium machined metal reads lighter and less saturated.
const STATE_ACCENT := Color(0.196, 0.42, 0.63) # #32699F — Toggle/Window/Sensor.
const HAZARD := Color(0.82, 0.322, 0.29) # #D1524A — lethal hazards.
const SUCCESS := Color(0.216, 0.42, 0.322) # #37785D — Exit stroke/glyph, deep enough for contrast against the pale mint glow.
const EXIT_MINT := Color(0.616, 0.769, 0.694) # #9DC4B1 — Exit's pale glow/fill, distinct from the deeper stroke color.

# --- Text ---
const TEXT_PRIMARY := Color(0.169, 0.149, 0.133) # #2B2622.
const TEXT_MUTED := Color(0.541, 0.506, 0.443) # #8A8171.

# --- Motion timing families (Phase 35) ---
const DURATION_MICRO := 0.12
const DURATION_INTERACTION := 0.2
const DURATION_LOOP := 0.25
const DURATION_COMPLETION := 0.6
