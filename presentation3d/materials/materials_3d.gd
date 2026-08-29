class_name Materials3D
extends RefCounted

## Physical-material factory for the 3D presentation layer.
##
## Colors here are derived by DIRECTLY SAMPLING
## dev_tools/reference/approved_target.png (see the measured values in the
## per-function comments), not from Palette. Palette's tokens are tuned
## for flat 2D fills — under a real key light + ACES tonemap they land in
## very different places, and several of them (near-black PLAYER, near-
## white SURFACE) leave no headroom for facet/contact shading at all.
## The legacy 2D renderer keeps using Palette unchanged.
##
## Each function returns a fresh StandardMaterial3D (cheap, and avoids
## accidental shared-state mutation between board/mechanism instances).

static func _mat(albedo: Color, roughness: float, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.roughness = roughness
	m.metallic = metallic
	return m

# --- Board architecture -----------------------------------------------
# Target samples: outer lip #E2D8CD, wall top face ~#787470,
# wall inner face ~#37383A, wall/floor contact ~#1C1E21.

## Wall TOP face — now a HAIRLINE, not a broad plane (see
## Board3D.TOP_FACE_SHARE). Still takes the key light almost head-on, so
## it's kept only slightly lighter than the mass below it — a light-
## catching edge break, not a distinct lit plane.
static func wall_top() -> StandardMaterial3D:
	# Perimeter reconstruction: brightened from (0.230,0.224,0.214) to
	# match the target's own measured top-face value (~0.42, sampled
	# directly off approved_target.png) — the old value was so close to
	# wall_chamfer()'s that the "step" was invisible at render
	# resolution regardless of how wide TOP_FACE_SHARE made the band.
	return _mat(Color(0.42, 0.405, 0.385), 0.68, 0.0)

## Interior walls (divider, bay legs). The target's divider is almost
## entirely one dark mass with a thin light-catching line along its top
## edge — not a broad lit rail. Kept close in value to the chamfer/base
## below it so the wall reads as a single planar mass.
static func wall_top_interior() -> StandardMaterial3D:
	return _mat(Color(0.270, 0.262, 0.248), 0.87, 0.0)

## Plate bay legs only (Wall3D.build light_top=true) — measured off the
## target's bay crop at ~0.42 rendered value against the divider top's
## ~0.28, a genuinely brighter fitting rather than structural mass.
static func wall_top_bay() -> StandardMaterial3D:
	return _mat(Color(0.335, 0.322, 0.305), 0.85, 0.0)

## The interior wall's angled fall — close to its top edge in value; the
## depth read now comes from geometry/shading, not a stepped albedo.
static func wall_chamfer_interior() -> StandardMaterial3D:
	return _mat(Color(0.206, 0.202, 0.196), 0.86, 0.0)

## The short steep shoulder between the wall's top edge and its broad
## inner fall — kept close in value to the chamfer it feeds into.
static func wall_shoulder() -> StandardMaterial3D:
	return _mat(Color(0.212, 0.207, 0.200), 0.87, 0.0)

## Wall INNER CHAMFER — the broad steep slope between top edge and floor.
## This is the surface carrying the depth read; kept dark and close to
## the inner/base value so the whole wall reads as one dark mass rather
## than a stack of visibly different bands.
static func wall_chamfer() -> StandardMaterial3D:
	# Perimeter reconstruction: widened the gap to wall_top()/wall_inner()
	# so the slope has real value range for its own lighting gradient to
	# play across, matching the target's continuous top-to-bottom
	# darkening instead of one flat mid-tone.
	return _mat(Color(0.235, 0.228, 0.216), 0.84, 0.0)

## Wall INNER vertical face — the short darkest step where the chamfer
## meets the floor.
static func wall_inner() -> StandardMaterial3D:
	return _mat(Color(0.150, 0.148, 0.144), 0.85, 0.0)

## Wall OUTER vertical face / chamfer lip — the light warm band the
## target shows wrapping the board's outer silhouette.
static func wall_outer() -> StandardMaterial3D:
	return _mat(Color(0.80, 0.765, 0.72), 0.9, 0.0)

## Legacy alias kept so any remaining CSG path still resolves.
static func board_graphite() -> StandardMaterial3D:
	return wall_top()

## Background-matched ground plane the board rests on (see Board3D.build)
## — exists purely so the board can cast a soft grounding shadow instead
## of appearing pasted flat onto the Environment's flat clear color.
static func ground_ivory() -> StandardMaterial3D:
	return _mat(Color(0.815, 0.790, 0.742), 0.98, 0.0)

## Warm ivory ceramic/stone — recessed floor. Target reads ~#EBE5DC in
## open areas and drops to ~#B6ADA2 against walls; that falloff must come
## from real contact shadow/AO, not from a darker base color.
static func floor_ivory() -> StandardMaterial3D:
	return _mat(Color(0.752, 0.726, 0.676), 0.97, 0.0)

# --- Player / Echo ------------------------------------------------------

## Deep navy — Player. Target samples ~#242B3E..#2A3246: genuinely dark,
## but unmistakably BLUE. Double-sided because the hand-authored low-poly
## cone isn't guaranteed consistently wound on every triangle, and a
## stray backface-culled gap reads as a hole in a solid token.
static func player_navy() -> StandardMaterial3D:
	var m := _mat(Color(0.255, 0.30, 0.44), 0.5, 0.0)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

## Player customization pass: material factory driven by a
## PlayerColorDef instead of the single hardcoded navy above.
## Cached by color id (section 24: "do not rebuild materials every frame" —
## in practice this is called once per spawn, but caching keeps repeated
## Market preview swaps cheap too).
static var _player_material_cache: Dictionary = {}

## Character rebuild pass: at roughness 0.5 with no rim term, the Player's
## own facets barely separated from each other at most headings -- a real
## capture showed it reading as "a dark static lump" rather than a faceted
## body (a named product complaint). Lowered roughness so the existing key
## light actually carries a visible specular highlight across facets, and
## added a cheap Fresnel rim (StandardMaterial3D's built-in rim term, no
## shader) so the silhouette edge catches a thin light line against both
## the pale floor and dark walls -- the material stays matte/minimal
## (no metallic, no clearcoat gloss), just no longer flat.
static func player_material_for(color: PlayerColorDef) -> StandardMaterial3D:
	if _player_material_cache.has(color.id):
		return _player_material_cache[color.id]
	var m := _mat(color.base_color, 0.34, 0.0)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.rim_enabled = true
	m.rim = 0.32
	m.rim_tint = 0.55
	_player_material_cache[color.id] = m
	return m

## Accent/inset material derived from the equipped color's own accent tone
## (section 113: base / lighter accent / darker lower edge, generated
## systematically rather than hand-tuned per color).
static var _player_accent_cache: Dictionary = {}

static func player_accent_for(color: PlayerColorDef) -> StandardMaterial3D:
	if _player_accent_cache.has(color.id):
		return _player_accent_cache[color.id]
	var m := _mat(color.accent_color, 0.32, 0.1)
	_player_accent_cache[color.id] = m
	return m

## Echo — same mesh as Player, almost no material left. Target shows it
## as a barely-there pale outline, not a solid pale polygon.
static func echo_pale() -> StandardMaterial3D:
	var m := _mat(Color(0.66, 0.685, 0.735), 0.95)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# 0.09 was so faint the body read as a stray Fresnel-edge artifact
	# rather than a recognizable shape — confirmed on a real render, the
	# fill was essentially invisible except where a facet happened to
	# catch a grazing highlight. Still clearly less solid than the
	# Player, but the silhouette itself must be legible.
	# Visual overhaul (white-wedge root cause): raised from 0.20 — at close
	# camera range (the Echo standing at an interaction, e.g. holding a
	# Plate) the near-invisible fill left ONLY the bright echo_edge()
	# wireframe visible from most angles, which read as a stray white
	# line/wedge rather than a ghost body (root-caused via a runtime node
	# dump: the "artifact" was this Echo, correctly built, just with too
	# little fill to tie its own wireframe together at that distance).
	# Still far less solid than the Player.
	m.albedo_color.a = 0.42
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	# Visual lock pass ("Echo reads as a giant crystal" bug, part 2): even
	# with the wireframe fixed, the LIT fill still caught a real specular
	# highlight climbing the sloped facets toward the top plateau -- a
	# bright gradient the eye reads as "this tapers to a point up there,"
	# reintroducing the pyramid impression the wireframe fix removed.
	# Unshaded removes that gradient entirely: a flat, even pale tone
	# regardless of facet angle -- "barely-there pale outline" (this
	# function's own header), not a lit glass surface with a highlight
	# plane.
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m

## Player customization pass (section 23): Echo uses the equipped SHAPE
## always, but must stay recognizably "temporal," not become a full
## opaque copy of the equipped Player color. A SUBTLE tint (18% blend)
## toward the color's base tone keeps the same near-transparent unshaded
## ghost material while still hinting at which color is equipped —
## nowhere near solid enough to be confused with the live Player.
static var _echo_pale_cache: Dictionary = {}

static func echo_pale_for(color: PlayerColorDef) -> StandardMaterial3D:
	if _echo_pale_cache.has(color.id):
		return _echo_pale_cache[color.id]
	var base := echo_pale()
	base.albedo_color = Color(0.66, 0.685, 0.735).lerp(color.base_color, 0.18)
	base.albedo_color.a = 0.42
	_echo_pale_cache[color.id] = base
	return base

## The Echo's own diamond inset — the target's Echo still carries this
## detail, just far paler than the Player's. Unshaded so it stays a
## consistent pale mark rather than picking up the key light and popping
## solid against the near-transparent body.
static func echo_diamond() -> StandardMaterial3D:
	var m := _mat(Color(0.80, 0.81, 0.84), 1.0)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color.a = 0.45
	return m

## Bright wireframe stroke along the Echo's major mesh edges — this is
## what makes the target's Echo read as a faceted sculptural form rather
## than a formless haze: a near-transparent fill ALONE gave almost no
## edge information at all. Unshaded so the strokes stay crisp and
## consistent regardless of the key light's angle on any given facet.
static func echo_edge() -> StandardMaterial3D:
	var m := _mat(Color(0.97, 0.97, 0.98), 1.0)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# Visual overhaul (white-wedge root cause): eased from 0.55 alongside
	# echo_pale()'s fill increase — paired so the edges still read as a
	# crisp faceted outline but no longer stand out as bright disconnected
	# strokes against the (now more present) fill.
	# Visual lock pass: eased alongside the wireframe topology fix -- the
	# OLD single-apex pyramid drawn at this brightness was the dominant
	# "large crystal" signal; now that the wireframe traces the real
	# broad/flat-top body, a slightly quieter stroke reads as restrained
	# ghost-edge detail rather than a glass sculpture.
	m.albedo_color.a = 0.38
	return m

# --- Mechanisms ---------------------------------------------------------

## Champagne bronze — Plate actuator. Target sample ~#DDBC8C: warm and
## light, but muted rather than saturated gold.
static func bronze() -> StandardMaterial3D:
	# Rendered coin measured at (242,219,178) against the target's
	# (207,173,128) — pulled down until the metal reads as machined
	# champagne bronze rather than pale gold.
	return _mat(Color(0.700, 0.545, 0.330), 0.34, 0.55)

## Visual overhaul (Plate engagement state): the Plate actuator's press
## depth alone (LevelBridge3D._sync_plates' 0.05-unit sink) is too subtle
## a cue from a near-top-down camera — barely a couple of screen pixels.
## A darker, less reflective bronze while held gives "engaged" a real
## value/saturation change to read by, not just a perspective shift.
static func bronze_engaged() -> StandardMaterial3D:
	return _mat(Color(0.560, 0.420, 0.240), 0.30, 0.20)

## The Plate coin's inset mark. Engraved, so it is DARKER than the metal
## around it — a pale raised diamond read as a sticker on the coin.
static func plate_engraving() -> StandardMaterial3D:
	return _mat(Color(0.420, 0.330, 0.190), 0.45, 0.55)

## Darker turned edge below the Plate coin's face.
static func bronze_rim() -> StandardMaterial3D:
	return _mat(Color(0.475, 0.355, 0.195), 0.42, 0.60)

## Pale stone — Plate backing panel / Exit outer frame. Target samples
## ~#E7E0D8, i.e. barely distinguishable from the floor; it reads as a
## separate part through height and shadow, not through color contrast.
static func stone_pale() -> StandardMaterial3D:
	return _mat(Color(0.742, 0.720, 0.686), 0.9, 0.0)

## One step down from stone_pale for recessed rims/sockets.
static func stone_shadow() -> StandardMaterial3D:
	return _mat(Color(0.665, 0.642, 0.610), 0.9, 0.0)

## Recessed square socket the Plate coin sits in — a clear step down from
## the pale panel around it.
static func plate_socket() -> StandardMaterial3D:
	return _mat(Color(0.700, 0.678, 0.645), 0.92, 0.0)

## Soft mint — Exit inner chamber. Target sample ~#A0C3A8.
static func exit_mint() -> StandardMaterial3D:
	# Visual overhaul (Exit prominence, Round 4B): saturation/emission
	# both nudged up slightly — the core was reading pale enough to nearly
	# vanish into the ivory floor on sparse boards. Still restrained (no
	# bloom-chasing), same "calm but unmistakable" target the brief asks
	# for, not a neon marker.
	var m := _mat(Color(0.560, 0.730, 0.630), 0.75)
	m.emission_enabled = true
	m.emission = Color(0.62, 0.78, 0.68)
	m.emission_energy_multiplier = 0.16
	return m

## Exit motif petals — pale mint-white, slightly translucent so the
## overlapping petals read as layered temporal traces.
static func exit_glyph() -> StandardMaterial3D:
	var m := _mat(Color(0.435, 0.605, 0.490), 0.7)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# 0.75 let the mint chamber bleed through enough that the lotus and
	# its background nearly merged ("washed/foggy" against the target's
	# clean value separation, confirmed on a real render).
	m.albedo_color.a = 0.92
	m.render_priority = 2
	return m

## The blossom's rearmost petals — barely there, so the motif reads as
## layered temporal traces rather than one flat shape.
static func exit_glyph_faint() -> StandardMaterial3D:
	var m := _mat(Color(0.500, 0.660, 0.545), 0.7)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color.a = 0.42
	m.render_priority = 1
	return m

static func exit_glyph_pale() -> StandardMaterial3D:
	var m := _mat(Color(0.505, 0.680, 0.560), 0.7)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color.a = 0.94
	m.render_priority = 3
	return m

## Door shutter — warm pale metal, brighter than the graphite sockets it
## sits between so the mechanism reads as a precision insert.
static func door_shutter() -> StandardMaterial3D:
	return _mat(Color(0.335, 0.310, 0.285), 0.55, 0.12)

## Pale top edge of the Door bridge.
static func door_shutter_cap() -> StandardMaterial3D:
	return _mat(Color(0.640, 0.615, 0.580), 0.55, 0.10)

## Door collars — brighter than the Plate coin: the target's collars are
## the most saturated gold in the whole image.
static func door_terminal() -> StandardMaterial3D:
	return _mat(Color(0.760, 0.585, 0.255), 0.32, 0.65)

## The hairline bronze spine running along the Door bridge — a step
## darker than the collars so it registers as a recessed trace rather
## than more of the same metal.
static func door_trace() -> StandardMaterial3D:
	return _mat(Color(0.560, 0.420, 0.230), 0.55, 0.35)

## Soft contact darkening where floor meets wall — a stand-in for the
## ambient occlusion the mobile renderer cannot provide. Transparent so
## it multiplies over whatever the floor is doing underneath, and
## unshaded so it never picks up its own lighting seam.
static func floor_contact_ao() -> StandardMaterial3D:
	var m := _mat(Color(1, 1, 1), 1.0, 0.0)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color.a = 0.34
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	return m

## Floor engraving — the light-catching edge of a machined channel.
static func groove_light() -> StandardMaterial3D:
	return _mat(Color(0.812, 0.793, 0.757), 0.95, 0.0)

## Floor engraving — the recessed shadow edge of a machined channel.
static func groove_dark() -> StandardMaterial3D:
	return _mat(Color(0.694, 0.673, 0.640), 0.95, 0.0)

# --- Hazards --------------------------------------------------------
# The 2D layer's hazard ink is #D1524A (Color(0.82,0.322,0.29)) — kept as
# the same hue family here so a hazard reads identically whether the
# player is looking at 2D or 3D, but pulled toward the same restrained,
# low-saturation studio language every other mechanism uses rather than a
# flat neon fill. Per the art direction: form/motion/controlled contrast
# carry the read; glow/emission stays a light touch, not the whole effect.

## Lethal window — the one moment a hazard is genuinely dangerous. Bumped
## from an earlier 0.22 emission after mechanic-family QA found ACTIVE
## hazards reading as barely-there debug lines at phone/thumbnail scale —
## still restrained (no bloom-chasing neon), but unmistakably "on."
static func hazard_active() -> StandardMaterial3D:
	var m := _mat(Color(0.78, 0.280, 0.250), 0.38, 0.0)
	m.emission_enabled = true
	m.emission = Color(0.82, 0.32, 0.27)
	m.emission_energy_multiplier = 0.55
	return m

## Buildup before ACTIVE. Screen-space convergence pass: the alpha=0.45
## version was correct in DIRECTION (distinct from ACTIVE) but at true
## phone scale a thin 0.4-width beam at 0.45 alpha nearly vanished --
## confirmed via GRAYSCALE_STATE_DIAGNOSTIC and 390-wide renders. Raised
## alpha to 0.72 (obvious anticipation, not "barely there") and added a
## LOW warm emission so it still reads as an active mechanism waking up,
## not a flat unlit smear -- while staying clearly weaker than ACTIVE's
## full emission. The beam geometry itself stays thinner than ACTIVE (see
## LevelBridge3D._sync_lasers' beam.scale.z), so the two phases still
## differ in geometry AND value, not opacity alone.
static func hazard_warning() -> StandardMaterial3D:
	var m := _mat(Color(0.76, 0.320, 0.280), 0.5, 0.0)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color.a = 0.72
	m.emission_enabled = true
	m.emission = Color(0.80, 0.34, 0.28)
	m.emission_energy_multiplier = 0.22
	return m

## Dormant/SAFE — almost absent, the same hairline-reference language
## TimedLaser's 2D SAFE phase uses.
static func hazard_dormant() -> StandardMaterial3D:
	var m := _mat(Color(0.70, 0.320, 0.290), 0.6, 0.0)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color.a = 0.16
	return m

## Dormant pad/sensor accent (TimedWindowGate/TimedSensorGate before
## triggering) — stone_shadow() alone reads almost identically to
## floor_ivory() under studio lighting and the marker disappears at
## thumbnail scale; this is deliberately a step more saturated/muted,
## matching the 2D layer's own PAD_INACTIVE_COLOR family.
static func pad_dormant() -> StandardMaterial3D:
	return _mat(Color(0.560, 0.530, 0.478), 0.85, 0.0)

## Faint always-visible travel path / sweep hint — a reference line, not
## a hazard itself.
static func hazard_trail() -> StandardMaterial3D:
	var m := _mat(Color(0.74, 0.300, 0.275), 0.6, 0.0)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color.a = 0.16
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m
