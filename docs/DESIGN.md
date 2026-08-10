# ECHO LOOP — Visual / UI / Feel Rules

Goal: **minimal geometry + premium motion + instant readability**.

## Art Direction (revised — supersedes the earlier neon/cyan-on-black direction)
Human visual feedback rejected the original direction: it read as a children's
space game / neon sci-fi / glowing arcade aesthetic. The corrected direction:

> "A beautifully designed minimalist puzzle game" — not "a neon space/laser game."

Principles:
- flat or very lightly dimensional geometry, clean silhouettes, excellent proportions
- deliberate negative space; minimalism comes from proportion/hierarchy/motion, not object count
- soft neutral surfaces, restrained shadows/highlights, one or two controlled accents
- little to no bloom/glow; motion carries personality instead
- modern, quiet mobile UI

Avoid: neon, cyan-on-black as an identity, glowing energy rings/halos, "portal
technology," futuristic HUD panels, beveled spaceship walls, glowing emitter
caps, particle decoration, cyberpunk language, rainbow Echoes, starfield/space
association.

## Hierarchy
Highest to lowest:
1. Player
2. immediate lethal/timing threat
3. Exit/current objective
4. active interaction
5. Echoes
6. walls
7. decoration

If an Echo can be mistaken for Player, fix hierarchy before adding polish.

## Palette
Calm neutral foundation, sparing accents. Centralize colors; do not hard-code
random values per scene.

- Background `#EDE7DC` (warm off-white / soft stone)
- Surface (room/board fill) `#F7F3EA` (slightly lighter than background — the board sits above the void)
- Boundary/wall `#C9C0AE` (muted neutral line, not a heavy dark bevel)
- Player `#2B2622` (near-black warm charcoal — reads instantly as "the token")
- Echo: Player color at ~30% opacity, outline-first (not full fill)
- Interactive accent (Pressure Plate / Door) `#D98E4C` (muted warm amber/terracotta)
- Hazard `#D1524A` (restrained coral-red, unmistakable but not neon)
- Exit / success `#3F7A5C` (quiet, confident green — a destination, not a portal)
- Primary text `#2B2622`
- Muted text `#8A8171`

Never communicate object type with color alone; silhouette/motion/state must help.

## Player
- a small, simple directional token (rounded chevron/arrow-teardrop hybrid) — identifiable by silhouette alone before any color/motion is read
- solid flat fill, no rings, no halo
- a tiny understated soft shadow beneath it for grounding, nothing more
- optional very short low-opacity trail only while moving above a speed threshold
- orientation may follow movement direction since it reinforces "a token that goes somewhere," but never decoratively spins

## Echo
- same silhouette/family as Player, always
- outline treatment (not full fill) at reduced opacity, OR full silhouette at ~25-35% opacity — pick one and apply uniformly
- no glow, no pulse rings; a very slight, slow opacity breathing is the only permitted temporal cue
- multiple Echoes remain one visual family, never rainbow, never individually colored

## World
### Walls / Rooms
The room is a clean puzzle board, not a beveled space-station interior:
- board fill is a single flat `Surface` color, thin `Boundary` line, gently rounded corners
- no heavy dark bevel, no inset highlight layering
- keep walls visually secondary to every gameplay object

### Pressure Plate
Inactive: a simple outlined pad (thin ring/inset circle), quiet.
Active: clean fill + small one-shot scale/depress response, no "energy" ring.
Standing area must remain visible under actor.

### Door
Closed: an obvious flat barrier — no sci-fi treatment.
Open: obviously retracts/moves away; logical collision and presentation agree.
The Plate→Door causal link should be legible without effects "shouting."

### Exit
A clear, simple destination symbol — e.g. a concentric target/goal ring
rendered flat, no glow, no idle bloom. Extremely subtle idle motion (a slow,
small scale breathing) is enough. Completion reads through scale/fade/shape
response, not an energy burst.

### Hazards (TimedLaser / timed barrier)
Visually reinterpreted as a clean timing barrier, not a sci-fi weapon:
- SAFE: faint thin reference line
- WARNING: increased weight or a restrained pulse (no glow)
- ACTIVE: solid coral-red barrier, flat, exact lethal region
No large glow, no decorative emitter caps.

## Temporal Feedback
### Loop reset
Aim roughly 0.15–0.25 s:
- brief pulse;
- tiny temporal streak/distortion;
- Echo materialization;
- play resumes immediately.

Never make rewind a long cinematic.

### Death
Compact break/fade + micro shake/haptic/audio; retry immediately.

### Completion
Short satisfying resolve; do not slow level-to-level flow.

## Motion
- input response immediate;
- causal feedback almost immediate;
- use easing for presentation, never to delay gameplay truth;
- no bounce on everything;
- no constant camera shake;
- no constant glow/pulse animation — motion, not light, carries personality.

## Trails
Player: short, readable, quick fade.
Echo: weaker/shorter, or omitted if it competes with Player's trail.
Do not permanently draw full historical paths in normal play.

## Mobile UI
Portrait-first, safe-area aware. The HUD should visually disappear until needed.

MVP HUD only:
- loop time/progress;
- Echo/loop count only if useful;
- restart (small, secondary, never competing with gameplay);
- pause when needed.

No container chrome beyond what legibility requires — avoid decorating every
label with a rounded panel. No futuristic panel outlines. No currencies,
missions, store banners or meta clutter during core prototype.

UI must scale across phone aspect ratios. Avoid tiny text and edge-hugging controls.

## Audio/Haptics
Small causal families:
- loop pulse;
- Echo phase/whoom;
- plate click;
- door slide/chime;
- hazard warning;
- death crack/pop;
- completion resolve.

Haptics: sparse, short, optional later.

Audio is reinforcement, never the only puzzle cue.

## Accessibility Baseline
- no color-only rule;
- no rapid full-screen flashing;
- restrained shake;
- readable contrast;
- puzzle timing visible without sound.

## Asset Strategy
MVP should use mostly Godot-native/procedural/simple geometry and effects.

Do not wait for custom illustration assets.

Custom art becomes valuable later for:
- app icon;
- logo/branding;
- store key art/screenshots;
- premium cosmetics.

## Screenshot Test
In ~0.5 s, can someone identify:
- Player;
- Echoes;
- danger;
- interactives;
- Exit?

And a second test specific to this direction: does the screen read as a
calm, minimal abstract puzzle board, or does it still read as sci-fi/space/
neon/arcade? If the latter, reduce further before adding anything else.

## Feel Fix Order
When the game feels cheap, inspect:
1. movement;
2. collision consistency;
3. retry speed;
4. causal feedback;
5. hierarchy/readability;
6. motion/easing;
7. sound;
8. haptics;
9. particles/glow;
10. decoration.

Never use more VFX to hide weak controls.
