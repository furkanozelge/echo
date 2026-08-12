# ECHO LOOP — Visual / UI / Feel Rules

Goal: **minimal geometry + premium motion + instant readability**.

## V6 Visual Rebuild (current — art direction lockdown, HUMAN-APPROVAL-GATED)

Explicit human feedback treated the entire prior visual direction as
REJECTED, not partially approved: "amateurish," "programmer-made circles,
rectangles and lines," "feels like a prototype," not App Store quality.
This pass is presentation-only (gameplay/levels/campaign explicitly
frozen — see STATUS.md) and is a candidate for human visual judgment, not
an approved final direction. **Do not treat this section as settled** the
way earlier "candidate" sections above eventually were — until a human
actually reviews it, it stays open.

### What changed and why (real audit, not assumption)
Captured a real 15-screenshot BEFORE contact sheet
(`dev_tools/design_before/`, gitignored) and reviewed it at thumbnail
scale before touching any code — the audit found the harsh feedback was
accurate: Player/Echo/Plate shared one indistinguishable diamond
silhouette family; Door's closed-panel color was the single brightest
mass on almost every board, outranking the Player; Exit was nearly
invisible at 46px/3px-stroke; TimedLaser was literally "a red line";
CausalLink's always-on faint connector line read as an engineering
schematic; Level Select was a numbered-button grid with colored borders —
a settings screen, not a game screen.

### Chosen direction: refined Graphic Ink
Kept the existing warm-canvas-plus-ink-architecture foundation (it was
never the actual problem — the shape language and hierarchy were) and
pushed it toward real intentionality: every silhouette in the
Player/Echo/Exit/Level-token family now shares ONE deliberately designed,
deliberately asymmetric shape instead of each object improvising its own
near-diamond. No new hues were added; existing ones were reweighted so
the Player, not the Door or a connector line, is unambiguously the
brightest/most central mass on a board.

### The Player/Echo/Exit silhouette (the core visual identity)
One faceted, blunt-nosed, top/bottom-ASYMMETRIC hexagon — not a diamond,
not a rounded rect, not a teardrop. Worth recording the actual mistake
made and caught mid-pass: the first revision (sharp symmetric nose, flat
back, single centered notch) looked fine in code and in a full-board
screenshot, but a real ZOOMED crop revealed it read exactly as a "play"/
media chevron icon — one of a small number of silhouettes explicitly
prohibited by name. Fixed by blunting the nose into a two-point facet
(play icons are always a clean single point) and deliberately breaking
top/bottom symmetry (a play icon can never do this). See
`player/player_visual.gd`'s own comment for the full point set — this is
the single most load-bearing shape in the game and any future change to
it must re-clear the same "zoom in, does it read as a real icon" check,
not just a code read.
- **Echo**: same silhouette, drawn as a REGISTRATION-OFFSET trace (the
  second contour is nudged along the facing direction, not scaled down)
  — reads as "this shape a moment out of register with itself," not a
  shrunk ghost copy.
- **Exit**: the same silhouette resolves into the aperture's center on
  arrival — literally "the destination takes the Player's own shape."
  Enlarged from 46px/3px-stroke to 58px/4px-stroke with a faint idle fill
  after the BEFORE audit found it nearly invisible in every screenshot.
- **Level tokens** (Level Select): hollow outline = locked, filled Player
  hue = available, filled Exit/success hue = completed — the SAME
  silhouette family used for in-game state now used for meta-progression
  state, so the menu already looks like it belongs to this game.

### World / interaction language
- **Plate**: deliberately broke from the Player/Echo/token family —
  changed from a rotated diamond (same shape family, read as "a smaller
  fainter Echo" in the audit) to an axis-aligned recessed square slab.
  World fixtures should never share a silhouette family with actors.
- **Door**: closed-panel color pulled from a mid-value warm brown toward
  wall ink — a closed Door now reads as "architecture, temporarily
  interrupted," not as the brightest object in the room. The interactive
  amber accent lives only on the thin leading edge now, never the fill.
- **TimedLaser**: gained two solid ink emitter posts the beam visibly
  runs between (a barrier mounted to the architecture, not a floating
  line), and its SAFE phase dropped to near-invisible ("dormant, almost
  absent" rather than merely dimmed).
- **CausalLink**: the always-visible faint connector line was REMOVED
  entirely (not just dimmed further) — pulse-only now. Causality is
  communicated by sequence (input motion -> transfer -> output motion),
  not a permanent wire. This is a deliberate use of the explicit
  permission to cut presentation aids that hurt the design rather than
  help it.

### UI
- **Home**: wordmark scaled up (64px -> 88px) with a stronger ghosted-
  echo offset/alpha so the Present-vs-Trace idea in the logotype actually
  reads, plus a small brand mark above it — the Player's own silhouette,
  reused rather than inventing a separate logo.
- **Level Select**: full rebuild, see above — this was the single worst
  offender found in the audit ("looks like a settings dashboard").
- **Pause**: the opaque white dialog card was removed entirely. Pause is
  now a small typographic column floating directly over the (still
  faintly visible, dimmed) level — "a quiet interruption," not a modal
  dialog. Resume keeps its solid Player-hue pill as the one clearly
  dominant action; everything else is quiet text.

### Explicitly NOT done this pass (real scope boundary, not an oversight)
Toggle/Sensor/OneWay/Window/hazard-family (Rotating/Cycling/Moving) full
bespoke geometry, Echo Anchor/Signal Inverter/Sync Node/Temporal Router
bespoke visual concepts beyond their existing ActorMark-based treatment,
Settings' default-Godot CheckButton controls, HUD icon chrome, and a
second/third full critique-and-refine iteration across every mechanic
family were all left for a follow-up pass. This was a real breadth-vs-
depth tradeoff: fixing the handful of objects that appear on literally
every screen (Player/Echo/Exit/Door/CausalLink) plus the single worst UI
offender (Level Select) was judged higher-value than a shallower pass
across all 40+ objects the brief's own coverage checklist lists. See
STATUS.md for the explicit list of what a follow-up design pass should
tackle next.

### Real screenshots, not mockups
Every image referenced in this section came from the actual running
Godot UI/gameplay via `dev_tools/screenshot_capture.gd` /
`screenshot_ui_capture.gd` (real framebuffer capture, no external
renderer, no invented concept art) — `dev_tools/design_before/` and
`dev_tools/design_after_01/` (both gitignored, dev-only). 241/241 tests
clean throughout; zero gameplay, timing, or level-solution changes.

## V5 Main Implementation Pass (candidate, substantial body of work)

**Also a candidate, not approved.** Directly continues the First Slice below
(same working tree, same commits preserved) — this pass was explicitly told
NOT to re-triage into another narrow slice, and covers real ground across
Player, Echo, Door, Plate, Toggle, TimedWindow, Exit, two new fully-working
mechanics, and a 5-level candidate batch, verified with real screenshots and
targeted gameplay tests throughout, not just code review.

**Player/Echo**: replaced the smooth rounded teardrop silhouette (read as a
soft blob once actually compared against real geometry) with a faceted
cut-token — sharp nose, straight shoulders, one concave notch at the back,
all straight edges, no arcs. Same point set on both Player and Echo ("same
DNA"). Echo additionally gained a double-contour treatment for the newest
Echo (a smaller inset copy of its own outline, the "temporal offset" motif)
that drops to a single line for older Echoes — age communicated through
stroke structure, not opacity alone.

**Door**: gained faint ink socket-notches at rest (a panel retracts INTO
something, architecture rather than fading to nothing) and, for
multi-input Doors, small requirement-slot marks above the frame — hollow
pips filling in per AND input, or one shared diamond acceptance mark for
OR (Phase 18: "converge into one acceptance point," not N slots). Found
and fixed a real bug via screenshot: `_update_door()` only ran reactively,
so every multi-condition Door showed zero required slots until first
touched — now forced once per Door at build time.

**Plate**: circle → rounded-diamond tile, giving it a distinct family
identity from Toggle/Sensor (which previously all shared the same base
circle). **Toggle**: the order-lock "diagonal slash" replaced with a
physical stopper rod that retracts (not fades) when the prerequisite
clears — found and fixed a real bug where `requires_before` wiring set
`.locked` directly, bypassing the retract-animation setup entirely.

**TimedWindow**: added a second countdown cue directly on the gate itself
(four segments collapsing left-to-right) — the existing pad-side arc was
the only cue before, meaning the passage the Player actually crosses had
no state indicator at the point that mattered.

**Exit**: the resolving core changed from a generic filled circle to the
Player's own faceted contour, scaled down — "the Player settles into the
destination" literally, reusing the exact silhouette language established
for Player/Echo rather than an abstract shape.

**Two new mechanics implemented in full** (not paper-evaluated again —
built, wired, tested, screenshotted):
- **Echo Anchor** (`interactions/echo_anchor.gd`): activates when a
  committed Echo's recording ends inside its radius — recomputed from
  `GameSession.committed_recordings` on every commit/undo/restart, never a
  live collision check. Visual reuses the existing final-position-marker
  "footprint bracket" motif at anchor scale, resolving into the Player's
  faceted contour when satisfied.
- **Signal Inverter** (`interactions/signal_inverter.gd`): a thin
  pass-through re-emitting a source Plate's activated/deactivated SWAPPED.
  Deliberately never touches Door/`_update_door()`'s AND/OR logic — it
  just presents the same activated/deactivated/is_active contract as any
  other trigger, so wiring it cost zero changes to existing gate logic.
  New visual language on purpose: a slashed-ring "NOT" glyph, the one
  motif this pass that isn't derived from Player/Echo silhouette, because
  inversion is a logic relationship, not an actor or a place.

**5-level candidate batch** (`levels/data_v5/`, `levels/scenes_v5/`,
reachable via the existing dev Prototype Select/F7 — reused rather than
building new UI): 3 Echo Anchor levels (intro via natural loop-end,
forced manual-commit placement, AND-combo with a Plate) + 2 Signal
Inverter levels (intro single-loop "step off," and a real committed-Echo
timing scenario). **Falls short of the suggested 10-16 range — 5
delivered, an honest tradeoff**, not a silent reduction: this session's
budget went first into the mechanics themselves and the broader visual
pass, both mandatory items, before level content.

**Difficulty metadata**: `LevelDefinition` gained
`reasoning_difficulty`/`execution_difficulty`/`temporal_depth` (1-5,
-1 = unrated, dev-only, never read by gameplay/progression). Populated
for the 5 new V5 levels only; the existing 26-level campaign and v3
prototype pool remain unrated — a real gap for a future pass, not silently
implied as complete.

**Sync Node was not implemented this pass** — the third accepted paper
candidate from the First Slice, deferred given the two-mechanic minimum
was already met by Echo Anchor + Signal Inverter and remaining time went
to level content and the visual pass instead. Still accepted in
BACKLOG.md, not rejected.

**Hazard family (TimedLaser/MovingLaser/RotatingHazard), CyclingWall,
MovingObstacle, and Sensor were reviewed this pass but not re-touched** —
judged already adequate from V4.3's work (see that section below) after
reading each script directly; no new screenshot comparison was done for
this specific group this pass, a real gap in verification rigor compared
to Door/Plate/Toggle/Window/Exit, which were all screenshot-confirmed.

**CausalLink was not further generalized** beyond Plate/Toggle/EchoAnchor/
SignalInverter → Door (already covers 4 of the 6 trigger types) — Sensor
and TimedWindow remain self-contained gates with no separate Door to link
to, so the existing generalization was judged sufficient rather than
forced onto mechanics where it doesn't structurally apply.

## World Material Language (V5.1 — formalized, not new design)

This is a naming pass over color choices that already exist consistently
across the codebase — grepped from the actual `_COLOR` consts in every
world-object script, not invented. Nothing here changes a visual; it's
the vocabulary for judging whether a *future* object's color choice
belongs to an existing family or is drifting into "random per-mechanic
styling" (the thing V5.1's brief explicitly asked to avoid).

**STATIC WORLD** — ink `#282419` (`Palette.WALL`). Room walls, and
MovingObstacle's solid body/trail. Never interactive, never changes
state. If a Player can't ever pass through it and it isn't lethal, it's
this color.

**CONDITION/TIME-CONTROLLED WORLD** — wood-brown `#9C7E53` (closed) +
amber `#D98E4C` (edge/open-adjacent), the exact pair `Door`,
`CyclingWall`, and the physical gates on `TimedSensorGate`/
`TimedWindowGate` all use. One shared visual family for "a barrier that
opens because *something* — occupancy, a toggle, a timer, a delayed
crossing — currently says so," regardless of what that something is.
The gate itself never encodes *why* it's open; that's the trigger's job
(see INPUT below) and CausalLink's job (the line between them).

**INPUT — occupancy family** — amber `#D98E4C` (`Palette.INTERACTIVE`).
PressurePlate. A trigger whose state is simple physical presence: on
while occupied by an allowed actor, off the instant it isn't. No memory,
no timer.

**INPUT — state/event family** — cobalt `#32699F` (`Palette.STATE_ACCENT`).
ToggleSwitch, TimedWindowGate's pad, TimedSensorGate's threshold. A
trigger whose state is NOT simple occupancy — it flips and holds
(Toggle), or it's a time-bounded window (Window), or it fires on a
crossing EVENT with a delayed consequence (Sensor). The shared hue is
deliberate: all three ask the player to reason about *when*, not just
*where*, in a way Plate doesn't.

Every trigger, in both families, uses the same muted tan `#8A8171`
(`Palette.TEXT_MUTED`) for its own "currently inactive/empty" state —
one universal "nothing here yet" color across the whole game, never
reused for anything else.

**TEMPORAL — actor family**. Deep indigo `#232942` (`Palette.PLAYER`)
for the live Player; the same hue at reduced opacity with a
double-contour outline for Echoes (age communicated by dropping to a
single contour). `ActorMark` (`presentation/actor_mark.gd`) is the
one shared component for "this object only accepts Player" /
"...only accepts Echo" / "...accepts either" — every actor-filtered
trigger (Plate, Sensor, Sync, Router) draws its filter through it
rather than inventing its own mark.

**HAZARD** — coral `#D1524A` (`Palette.HAZARD`). TimedLaser, MovingLaser,
RotatingHazard. Always paired with a faint version of itself as the
"reference/danger-zone" element (SAFE line, travel trail, sweep-hint
ring) when not immediately lethal — a hazard is never just suddenly
solid coral with no warning shape.

**DESTINATION / RESOLUTION** — green `#3F7A5C` (`Palette.SUCCESS`). Exit,
and the "something resolved" pulse/flash family (EchoAnchor's settle,
SyncNode's resolve ring, mastery/completion text). Never used for an
in-progress or reversible state — only for "this is now settled."

**CausalLink** (`presentation/causal_link.gd`) is not itself a material
family — it's a faint always-visible ink line (`LINE_COLOR`, same hue as
walls at low alpha) between any trigger and the target it gates, with a
short bright pulse that travels the line on activation. The pulse itself
is a fixed amber (`PULSE_COLOR`, matching the INTERACTIVE/edge color
above) regardless of which family the source belongs to — it marks
"a causal signal is moving," not "which family caused it." What tells
the player *why* is the trigger's own color at the line's start, not the
pulse.

## V5 — Causal Language + Actor Feedback (candidate, first slice)

**Also a candidate, not approved.** This is the first slice of a much
larger V5 ask (a full visual-language redesign across every mechanic,
new gameplay features, difficulty progression, and new campaign content
— see the session transcript for the full 100-phase brief). Given the
effort available in one pass, this slice targeted the two complaints
stated most directly in the human feedback rather than attempting the
whole redesign shallowly:

> "Sometimes I walk onto a control and nothing happens... this can feel
> arbitrary or broken." / "Relationships between a button and the thing
> it controls are often not visually obvious."

**Wrong-actor rejection feedback**: `PressurePlate` and `TimedSensorGate`
now respond visibly to a wrong-actor touch instead of doing nothing. A
brief weaker/quicker squeeze (never a full activation), the actor-mark
motif (the small filled circle for PLAYER_ONLY, the outline arc for
ECHO_ONLY) briefly reads stronger, and a new soft `blocked` GameAudio
event plays — low pitch, short, quiet, deliberately reading as "not yet"
rather than an error buzzer. Sensor's rejection cue is the visual
*opposite* of its accepted-crossing pulse (contracts inward instead of
expanding outward) so the two states can never be confused. No haptic on
rejection anywhere — a device buzz on failure reads as punishment, not
information.

**CausalLink** (`presentation/causal_link.gd`): the minimal version of a
trigger→target connector. A faint always-visible line between a Plate/
Toggle and the Door it controls, with a short pulse traveling from
trigger to target on activation. Derived entirely from data
`DataLevelRunner` already has (`controls_door_indices`); never duplicates
or influences the AND/OR gate logic it visualizes. Policy: faint always
(a player can notice a relationship exists) + bright pulse on activation
(reinforces cause→effect at the moment it matters) — chosen over "always
bright" (clutter, and directly contradicts the minimalist direction) or
"hidden until activation" (a player would never discover the relationship
exists at all).

**Player arrival settle**: a small squash/spring-back when the Player
reaches Exit (skipped under Reduced Motion) — the smallest possible
answer to "the world feels static," bounded to one clearly-motivated moment
rather than adding idle animation everywhere.

**New-mechanic evaluation**: the V5 brief's suggested advanced mechanics
(Echo Anchor, Sync Node, Signal Inverter, Temporal Router, and five others)
were evaluated on paper — see `docs/BACKLOG.md`'s new "V5 New Mechanic
Candidates" section for the full reasoning. Three accepted for future
prototyping (Echo Anchor, Signal Inverter, Sync Node cautiously), six
rejected with stated reasoning. **None were implemented this pass** —
paper evaluation only, given the effort budget.

**Deliberately NOT done in this V5 slice** (the large majority of the
100-phase brief — real gaps, stated plainly rather than claimed done):
Player/Echo silhouette redesign beyond the settle animation; Door/Plate/
Toggle/Sensor/Window/OneWay full visual-language overhaul (V5 Phases
15-30); hazard family unification beyond V4.3's work; world material
language system; UI redesign to match the new causal grammar (Home/
LevelSelect/Pause/Settings/HUD); multi-condition Door requirement slots
(Phase 17); OR-logic distinct connector language (Phase 18); any new
mechanic implementation; any new campaign levels; difficulty metadata/
dimensions system; Mechanic Lab reorganization; connector routing beyond
one straight line per pair (no orthogonal bends, no multi-input
convergence handling); before/during/after animation-sequence screenshot
capture (only static frames were captured this pass). This is not a
small residual list — it is most of the V5 brief, and is recorded here so
the next session inherits an accurate picture, not an implied "V5 done."

## Stabilization + Mechanic Coherence V4.3 (candidate)

**Also a candidate, not approved.** This pass is different in kind from
V4/V4.1/V4.2: instead of adding systems, it stabilized what exists and
verified it against real rendered output for the first time this session
series, via a new dev-only internal screenshot tool (`dev_tools/
screenshot_capture.gd`) that reads the actual framebuffer from inside the
engine (`get_viewport().get_texture().get_image()`) — no OS Accessibility
permission needed, unlike `screencapture`, which this sandbox has never
been able to use against the Godot window. It immediately found and fixed
a real bug (Home's wordmark ghost-text rendering disconnected, not subtly
offset) and confirmed OneWay's known risk in an actual rendered frame
rather than by description.

**OneWay** was redesigned from an arrow-glyph-on-a-wall (confirmed via a
real screenshot as exactly the rejected "wall with an arrow" pattern) to
diagonal louvers — a row of same-direction tilted fins, the same visual
grammar as a real one-way vent or turnstile grate. Direction is now
intrinsic to the silhouette.

**RotatingHazard** kept its existing pivot+arm structure (judged already
adequate) and gained a faint full-circle sweep-path hint at the arm's
radius. **CyclingWall** changed from an instant color/fill snap at the
tick boundary to sliding panels (same motion language as Door,
`SLIDE_DURATION` = 0.2s) — collision remains an exact function of tick;
only the retract/extend motion is new. **MovingObstacle** was reviewed
and left unchanged — it already uses wall-ink color (not hazard red) and
a faint travel-trail, correctly reading as neutral solid world geometry,
not a hazard. **Product verdict: RETAIN in the campaign.** The
"Echo passes through solid MovingObstacle" question raised by the brief
is not a MovingObstacle-specific problem — EchoPlayback has no solid
collision at all, universally, a project-wide invariant already
documented in TECH.md and never flagged as confusing for Door/CyclingWall
either. No demotion.

**Multi-Echo age hierarchy** (Phase 16): the newest committed Echo now
renders at full opacity; older Echoes fade toward a floor
(`EchoVisual.AGE_ALPHA_FLOOR`), never to invisible — recomputed by
`LevelRunner._refresh_echo_age_hierarchy()` on every commit/undo since
ranks shift. Still one visual family, never per-Echo colors.

**Player/Echo overlap** (Phase 17): a real ordering bug — Echo nodes are
added to the tree strictly after the Player, so by default CanvasItem
sibling draw order they rendered ON TOP of the Player on exact overlap,
backwards from DESIGN.md's own hierarchy. Fixed with an explicit
`z_index` on Player (the project's only `z_index` usage), guaranteeing
Player draws above Echo/hazards/world regardless of add order.

**Final-position marker** (Phase 18): now shown only for
manually-shortened recordings, not every committed Echo — the cleanest
semantic rule the architecture already supports. A full-duration
recording's "final position" is just wherever the Player happened to be
when the clock ran out, not a planned hold point.

**UI audio/haptics**: `ui_primary`/`ui_back` events (defined but unwired
since V4.2) are now wired across Home, Pause, Settings, Campaign
Complete, and Level Select's Home link. Primary actions (Start/Resume,
a setting turning ON) get sound + a very-light haptic; back/secondary
navigation gets sound only — a menu should not buzz on every tap.

**Responsive matrix**: a new headless test resizes the real display
window across 4 portrait categories and checks every player-facing
screen's `SafeAreaRoot` resolves a nonzero layout. Found two real bugs on
first run: `ChapterCard` had no `SafeAreaRoot` at all, and its label used
a fixed 600px band that clipped on the narrowest (360px) test category —
both fixed.

**ObjectDB leak investigated, not silently accepted**: root cause is
confirmed (not guessed) to be the headless CLI's dummy audio driver never
running a mix-thread cycle to release a mid-playback `AudioStreamPlaybackWAV`
before the exit snapshot — proven by a clean minimal boot→quit (0 leaked)
vs. an audio-heavy headless test run (consistently leaks), and by explicit
`stop()` calls not clearing it under `--headless` even after being added.
See STATUS.md and TECH.md for the full bisection.

**Deliberately NOT done in V4.3**: the mechanic lab's lower chambers were
never visually reviewed (no scrolling camera reachable within this pass's
budget — only the first screen's worth of mechanics was screenshotted);
Exit/Window/Sensor silhouette comparison (Phase 14) was not re-examined
this pass; Static/Moving/Rotating hazard family coherence (Phase 12) was
reasoned about via code, not a side-by-side screenshot; mastery
presentation, Level Select auto-scroll, and typography/spacing
consistency (Phases 31-55) were not touched.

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
