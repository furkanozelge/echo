class_name StudioLighting3D
extends RefCounted

## Shared production lighting/environment rig — the exact tuned values
## from the art-direction prototype (dev_tools/target_3d_prototype.gd)
## that got the render out of "overexposed white" and "no visible
## shadow": ACES tonemap (LINEAR clipped the ivory floor to pure white),
## low ambient (a bright ambient washed out cast shadows entirely), and a
## single hard-shadow key light (nonzero light_angular_distance dithers
## into visible noise with no TAA accumulation to smooth it across a
## static single-frame capture — soften once running through the real,
## TAA-enabled runtime, not before). Centralized here so the prototype and
## production harness never drift apart on lighting.

## Calibration knobs (mutable, not const) — see the depth/light matrix in
## dev_tools/depth_calibration_capture.gd. KEY_ENERGY/AMBIENT_ENERGY
## control top-vs-side-face contrast: a near-overhead key light plus low
## ambient is what makes a wall's TOP face read bright and its (mostly
## edge-on, low-area) inner SIDE face read dark — that value split is
## doing more to sell "this has height" than the tilt angle itself.
## Round 2's 1.3/0.045 pair proved a top/side value split COULD read at
## all, but against the target it looked like raw game-engine lighting —
## bright white wall-top ledges and hard-edged shadow banding, not soft
## studio photography. Pulled key down and ambient up for a gentler
## gradient; the tighter shadow max-distance below (was letting the
## default PSSM cascades cover a huge area relative to this tiny board,
## which is what caused the visible hatching/banding on flat surfaces)
## does more of the remaining depth-selling work.
static var KEY_ENERGY := 1.0
static var AMBIENT_ENERGY := 0.17

static func build(parent: Node3D) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Palette.BACKGROUND
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Palette.BACKGROUND
	env.ambient_light_energy = AMBIENT_ENERGY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES

	var world_env := WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	world_env.environment = env
	parent.add_child(world_env)

	var key := DirectionalLight3D.new()
	key.name = "KeyLight"
	key.light_energy = KEY_ENERGY
	key.light_angular_distance = 0.0
	key.shadow_enabled = true
	key.shadow_bias = 0.045
	# 4 PSSM splits spread the atlas across cascades sized for a scene far
	# larger than this board, leaving the near cascade too coarse and
	# striping large flat surfaces. 2 splits concentrate the same atlas on
	# the range that actually contains geometry. (SHADOW_ORTHOGONAL, the
	# obvious "one cascade" choice, silently disables shadow casting
	# altogether here — verified on an isolated test scene.)
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	# shadow_normal_bias offsets the shadow lookup ALONG THE RECEIVER'S
	# NORMAL. Its default is large enough that on a floor (normal +Y) it
	# pushed the sample far enough up to swallow almost the entire cast
	# shadow: the Player's ~100px shadow was rendering as a ~15px smudge
	# hugging its own base. Small values keep contact shadows intact; the
	# acne it exists to prevent is already handled by shadow_bias plus the
	# floor's own vertical offset.
	key.shadow_normal_bias = 0.06
	# Default PSSM cascades size their shadow map for a huge outdoor-scene
	# max_distance; against a board only ~15 units across that spreads the
	# shadow atlas's resolution far too thin, producing a visible diagonal
	# hatching/banding artifact across flat surfaces (confirmed: this
	# artifact is present even on the perfectly flat floor, which cannot
	# self-shadow — it is a shadow-map resolution artifact, not geometry).
	# NOTE: switching directional_shadow_mode to SHADOW_ORTHOGONAL looked
	# like the "correct" fix but silently breaks shadow casting entirely
	# (confirmed via an isolated CSGBox3D+MeshInstance3D test) — stay on
	# the default PSSM mode and only tighten max_distance.
	# Godot FADES directional shadows out as they approach
	# max_distance. At 22 with the camera 9 units out, the far half of the
	# board sat inside that fade and every interior cast shadow — the
	# Player's included — washed out to a ~10% tint. Push the limit well
	# past the board so nothing is inside the fade band; the hatching this
	# was originally tightened to fix is handled by the floor's own
	# vertical offset and shadow_bias instead.
	key.directional_shadow_max_distance = 60.0
	# 42 degrees of elevation rather than the earlier 52: the target's
	# Player shadow is a distinct elongated shape, and shadow length is
	# height/tan(elevation), so a steeper key produced a stub hugging the
	# base no matter how the biases were tuned.
	# Azimuth chosen so the cast shadow falls left and slightly down-screen,
	# matching where the target throws the Player's — and still leaving the
	# top wall's inner face turned away from the key so the board keeps its
	# dark upper band.
	# Visual overhaul (Player-shadow-dominance pass): raised from -46 —
	# shadow length is height/tan(elevation), and at 46 degrees the
	# Player's own contact shadow became one of the strongest shapes on
	# the whole board (mechanic-family QA: competing with hazards/Exit for
	## visual attention). Steeper elevation shortens every cast shadow
	# board-wide (Player, walls, hazard housings) without flattening the
	# light or losing the directional read entirely.
	key.rotation_degrees = Vector3(-56, 122, 0)
	parent.add_child(key)

	var fill := DirectionalLight3D.new()
	fill.name = "FillLight"
	# A tall narrow object (Player) viewed near-top-down presents its
	# facets almost edge-on to a steep overhead key light — they were
	# rendering near-black even with a lightened navy material, because
	# under ACES tonemap a low-ambient-only value crushes toward black.
	# This fill's job is specifically to rake across THOSE near-vertical
	# facets, so it's angled shallower (more horizontal) than the key.
	fill.light_energy = 0.55
	fill.shadow_enabled = false
	fill.rotation_degrees = Vector3(-30, -20, 0)
	parent.add_child(fill)
