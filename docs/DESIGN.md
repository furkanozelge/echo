# ECHO LOOP — Visual / UI / Feel Rules

Goal: **minimal geometry + premium motion + instant readability**.

## Global Experience V4.2 (candidate — audio/haptics/contextual controls/chapter+campaign states)

**Also a candidate, not approved.** Continues V4.1's shell with the systems its
own report left unbuilt: an audio architecture (not just three inline tones), a
haptic architecture, contextual End Loop, a chapter-boundary moment, and an
intentional campaign-complete state.

**Audio architecture** (`core/game_audio.gd`, autoload): gameplay nodes never
own `AudioStreamPlayer` lifecycle — they call `GameAudio.play(event, source)`.
A small event→(frequency, duration, volume) table covers the TEMPORAL/
MECHANICAL/EVENT/DANGER/SUCCESS/UI families from the brief; not every event has
a sound (Plate *release* is deliberately silent). A 4-player round-robin pool
avoids one long tone cutting off another. `source` is `&"player"` or `&"echo"`
— Echo-triggered events play at 55% volume, reinforcing current-self vs
past-self without color. A per-event ~80ms dedup window collapses the
multi-Echo cacophony case (three Echoes hitting one Plate in the same tick)
down to one audible cue. Respects `AppSettings.settings.sound_enabled` live.
Migrated the three tones that already existed inline in `LevelRunner` (Echo
materialize/death/completion) onto this architecture rather than leaving them
as a separate legacy path.

**Haptic architecture** (`core/game_haptics.gd`, autoload): `GameHaptics.pulse
(event, source)`, four restrained intensity tiers (very light/light/medium/
strong) mapped from a small event table — not every event haptics (Sensor/
Window have none). **Echo-sourced events never haptic, unconditionally** —
`pulse()` early-returns before even checking the event table — because haptics
represent what the device holder feels *right now*; a replaying Echo
re-triggering something it already triggered once is historical, and vibrating
for it would mean a buzz every single loop for the same original action.
Respects `AppSettings.settings.haptics_enabled` live; `Input.vibrate_handheld()`
already no-ops safely on unsupported platforms, so no extra branching needed.

**Contextual End Loop** (Phase 14): `LevelDefinition.loop_control_relevant`
(default `true`) → `LevelRunner.loop_control_relevant` → `HUD.
set_loop_control_relevant()`, which hides the End Loop control entirely
(not disabled — a dead-looking-but-present button invites exactly the
"press it to learn nothing happens" experience already avoided for Undo).
Only `l1` (the movement tutorial, no cooperation) sets this `false`; every
other level is unaffected by default.

**Chapter transitions** (`ui/chapter_card.tscn`): a ~1s title card shown by
`main.gd` only when `CampaignRegistryFinal.chapter_for()` actually changes
between two consecutive levels — not on every transition. Reduced Motion
drops the fade tweening but still shows the title at a flat, shorter duration;
a chapter boundary is a real state the player should register, not purely
decorative motion to cut.

**Campaign complete** (`ui/campaign_complete.tscn`): reaching the end of
`CampaignRegistryFinal.ORDER` now shows a restrained "ECHO LOOP / Complete"
screen (Levels/Home) instead of silently dropping back to Level Select with
zero acknowledgement. No stats dashboard, no story, no monetization prompt.
`CampaignProgress.mark_completed()` already leaves `current` pointed at the
final level when there's no "next" — so Home's Continue after finishing the
campaign naturally routes back into the final level (replayable), not a crash
or a load of a nonexistent level.

**Final-position marker** (Phase 13): the full closed ring read too much like
a debug gizmo/waypoint marker once actually compared against real UI
language. Now two short opposing arcs — a "footprint bracket" — at the same
faint weight/color; reads as an imprint rather than an editor tool.

**Mechanic visual-state spot-check** (Phase 9/17-27): reviewed Plate/Toggle/
Sensor/Door/Window/Laser against the "no color-only distinction" rule.
Found already adequate from prior sessions, not touched this pass: TimedLaser
SAFE/WARNING/ACTIVE differ by line thickness (thin line → half-width pulsing
rect → full rect), not just opacity; ToggleSwitch state is a bar rotation
(off/on) with a diagonal slash for locked, not a color swap; Sensor uses an
X-mark + one-shot pulse (event, not occupancy) distinct from Plate's circle;
Door/Window/Sensor-gate all physically slide open. RotatingHazard/CyclingWall/
MovingObstacle/OneWay-specific redesigns were **not** attempted this pass —
real gap, not a judgment call — the effort budget went to audio/haptics/
contextual-controls/campaign-states instead. See STATUS.md for the full
deliberately-not-done list.

## Product Shell V4.1 (candidate — Home/Pause/Settings/HUD hierarchy/Reduced Motion)

**Also a candidate for human review, not approved** — same open gates as V4 below
(visual approval, real-device feel). This pass adds the game-shell pieces V4's own
report flagged as real gaps: a Home screen, a manual Pause system, a Settings
overlay, Reduced Motion, and a HUD hierarchy cleanup (Restart/Levels moved off the
permanent HUD, End Loop/Undo/Pause redesigned as small circular icon controls
instead of text buttons).

**Home** (`ui/home.tscn`/`.gd`): the smallest worthwhile front door — a wordmark
(duplicated/offset "ECHO" behind the solid one, a lightweight "temporal echo"
treatment built from two Labels, no external asset) plus one dominant primary
action (Continue, or Start on a fresh save with zero completed levels) and two
quiet secondary text links (Levels, Settings). No accounts/news/store/social —
nothing that doesn't already exist. Now the app's actual root screen;
Level Select gained a small "‹ Home" link back to it since it's no longer the root.

**Pause** (`ui/pause_overlay.tscn`/`.gd`): a compact centered sheet (not a
full-bleed modal), reachable only from the HUD's Pause icon during gameplay.
Resume is the one primary (filled) action; Restart Level/Levels/Settings are
quiet secondary links — this is also where Restart and Levels moved to from the
permanent HUD (see HUD hierarchy below). Owns no pause state itself; see
`docs/TECH.md`'s "Pause ownership split" for how `main.gd` combines manual pause
with OS-lifecycle background pause without either state getting stuck.

**Settings** (`ui/settings_overlay.tscn`/`.gd`): three toggles — Sound, Haptics,
Reduced Motion — because nothing else exists yet (no music system, no other
accessibility options). Persisted via `core/settings.gd` (own save file,
`user://settings.json`, deliberately separate from `CampaignProgress` — a
corrupt/reset settings file must never touch campaign unlock/completion state).
Exposed at runtime via the `AppSettings` autoload (documented exception to
"avoid autoloads" — `reduced_motion` is read by deeply nested leaf presentation
nodes like `PlayerVisual`/`EchoVisual`/`Exit` with no natural constructor
argument path back to `main.gd`).

**Reduced Motion**: cuts only decorative motion that never carries gameplay
state — Player trail + squash/stretch, Echo's materialize scale-pop, Exit's
idle breathing offset. Never touches `LoopClock`, hazard phase, collision, or
any timing a player must read to solve a puzzle. The completion label's
fade-in is kept even under Reduced Motion (only the scale-pop is skipped) —
the fade is the actual "you completed this" state signal, not decoration.

**HUD hierarchy (V4.1)**: Restart and Levels — previously two of five
permanent-HUD text buttons — now live only inside Pause. What remains on the
gameplay HUD: loop progress (the top edge line), a small Pause icon, and the
two temporal controls (End Loop primary/filled, Undo secondary/outlined),
redesigned as circular icon-buttons (`ui/glyph_icon.gd`, a small shared vector
glyph drawer) instead of plain text — "End Loop" as literal text read as a
developer control; a filled circular icon in the Player color reads as a real
mobile control.

**Deliberately NOT done in V4.1** (real gaps, not oversights): audio
architecture/event families (Phase 8-10 of the brief), haptic hierarchy wiring
(Phase 11 — `haptics_enabled` is persisted and available but nothing calls
`Input.vibrate_handheld()` yet), formal accessibility/contrast audit beyond the
existing shape+color rule, per-mechanic V4.1 visual-verb redesign (Plate/Toggle/
Sensor/Window/One-Way/hazard families — judged out of scope for this pass),
chapter-transition presentation, campaign-completion end state, mastery UI
placement beyond the existing completion-label lines, multi-device responsive
matrix testing, real-device screenshot verification (this pass's screenshot
attempt was blocked by the sandbox lacking window-capture/Accessibility
permission — see STATUS.md), contextual End Loop visibility tied to mechanic
metadata (Phase 12's "hidden before loop mechanic is introduced" idea).

## Art Direction V4 (candidate — supersedes V3's Player/HUD/Exit specifics)

**This is a candidate for human visual review, not an approved direction.**
Human gates (visual approval, real-device feel, "does this look desirable
to play") remain explicitly open — see STATUS.md.

V4 keeps V3's core principles (editorial minimalism + kinetic geometry,
bold ink walls, motion over light) and fixes three concrete problems
found by actually comparing elements side by side in the real runtime,
not just reading hex values in isolation:

1. **Player/wall hierarchy bug**: Player (`#2B2622`) and the wall boundary
   (`#282419`) were nearly the same warm-near-black hue and value —
   genuinely hard to tell apart at a glance despite being documented as
   "Player must be the unambiguous visual hero." Player is now a distinct
   **cool ink-indigo** (`#232942`, see `presentation/palette.gd`), same
   "confident near-black" weight, but a different hue family from the
   warm-brown wall ink — hierarchy through hue, not just darkness.
2. **Leftover neon HUD colors**: `LOOP_COMMIT_COLOR`/`DEATH_COLOR` in
   `ui/hud.gd` were still literal cyan (`#62F6FF`) and neon magenta-red
   (`#FF4D6D`) — remnants of the V1 direction explicitly rejected as
   "childish sci-fi," never updated across V2/V3. Now derived from
   `Palette.PLAYER`/`Palette.HAZARD`.
3. **Generic destination icon**: Exit was a plain concentric-circle
   "target/bullseye," explicitly the kind of generic-technical imagery
   the product target rejects. Replaced with an APERTURE — two square
   frames offset in rotation at idle, aligning into one resolved shape
   the instant the Player arrives (see Exit section below).

V4 also introduces `presentation/palette.gd` — a small centralized token
file (not a framework) new/edited presentation code references, so colors
stop drifting per-file. Existing untouched scripts keep matching local
consts rather than being churned wholesale this pass.

**Deliberately NOT done in V4** (see STATUS.md for full list): mechanic
visual-verb redesigns (Plate/Door/Toggle/Sensor/Window/One-way/hazards
were spot-checked and judged already adequate from prior sessions — no
changes), background texture/depth treatment, chapter accent colors, a
title/home screen (Level Select's own header already serves this role —
see Phase 19 reasoning in STATUS.md), pause/settings overlay, audio/
haptic pass, formal accessibility audit, safe-area multi-device testing.
These are real gaps, not accidentally skipped — flagged for a future pass.

## Art Direction V3 (revised again — supersedes the beige/muted minimalist pass)
V1 (neon/cyan-on-black) was rejected as childish sci-fi. V2 (beige/muted
minimalism) fixed that but was judged "cleaner, but still not compelling" —
low contrast, timid line weight, prototype-flat. V3's correction:

> "Editorial minimalism + kinetic geometry" — bold graphic contrast, not low-contrast beige.

Principles carried over from V2 (still correct): flat geometry, clean
silhouettes, deliberate negative space, little to no bloom/glow, motion
over light for personality.

What V3 changes: walls/boundaries are now a bold ink line (not a muted
low-contrast stone tone) against a warmer near-white surface — real
graphic weight, not a wash of similar-value beige-on-beige. The Player
gained a small kinetic squash/stretch response tied to movement speed
(presentation-only, never delays gameplay truth). New mechanic accents
(Toggle/Timed Window) use a restrained cobalt, distinct from the
Plate/Door amber family.

Avoid: neon, glowing energy rings/halos, "portal technology," futuristic
HUD panels, beveled spaceship walls, glowing emitter caps, particle
decoration, cyberpunk language, rainbow Echoes, starfield/space
association — and also avoid drifting back into low-contrast sameness;
bold silhouettes and real value contrast are load-bearing now, not optional.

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

- Background `#F6F2E6` (warm near-white, brighter than V2's beige)
- Surface (room/board fill) `#FCFAF6` (near-white, high contrast against ink boundary)
- Boundary/wall `#282419` (bold ink — the V3 change; was a muted low-contrast stone line in V2)
- Player `#232942` (V4: cool ink-indigo — was `#2B2622`, nearly identical to the wall color; see Art Direction V4 above)
- Echo: Player color at ~35% opacity, outline-first (not full fill)
- Interactive accent (Pressure Plate / Door) `#D98E4C` (muted warm amber/terracotta)
- Toggle/Timed Window accent `#32699F` (restrained cobalt — the "flip/pulse" family, distinct from Plate/Door's amber)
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

### Exit (V4: aperture, not a target ring)
The old concentric-circle "target/bullseye" read as generic technical
imagery. V4 replaces it with an APERTURE — two square frames offset in
rotation, idle motion is a slow breathing of that offset (not a spin),
and reaching the Exit tweens the offset to zero: the two frames visibly
become one aligned shape, with a small filled core resolving at the
center. No glow, no burst — "Player + destination = resolved
composition," not an energy effect. See `interactions/exit.gd`.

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
